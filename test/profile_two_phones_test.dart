import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wellness_saheli/models/health_profile.dart';
import 'package:wellness_saheli/services/auth_session.dart';
import 'package:wellness_saheli/services/health_profile_service.dart';

/// Stands in for `/profile` in health_profile_api.py.
class _Server {
  /// False: a server from before `base_version`, which just overwrites.
  final bool versions;
  Map<String, dynamic>? stored;
  int version = 0;
  int puts = 0, gets = 0;
  bool offline = false;

  /// Runs once, just before the next upload is handled.
  void Function()? beforeNextPut;

  _Server({this.versions = true});

  void save(Map<String, dynamic> profile) {
    stored = jsonDecode(jsonEncode(profile)) as Map<String, dynamic>;
    version++;
  }

  Map<String, dynamic> get _versionField =>
      versions ? {'server_version': stored == null ? '' : 'v$version'} : {};

  late final client = MockClient((request) async {
    if (offline) throw http.ClientException('offline');
    if (request.method == 'GET') {
      gets++;
      final profile = stored;
      if (profile == null) return http.Response('{}', 404);
      return _json({...profile, ..._versionField}, 200);
    }
    final hook = beforeNextPut;
    beforeNextPut = null;
    hook?.call();
    puts++;
    final body = jsonDecode(request.body) as Map<String, dynamic>;
    final base = body.remove('base_version');
    final current = stored == null ? '' : 'v$version';
    if (versions && base != null && base != current) {
      return _json({'profile': stored, ..._versionField}, 409);
    }
    save(body);
    return _json({'status': 'ok', ..._versionField}, 200);
  });

  static http.Response _json(Object json, int status) => http.Response.bytes(
    utf8.encode(jsonEncode(json)),
    status,
    headers: {'content-type': 'application/json'},
  );

  List<String> get diary => [
    for (final e in (stored?['diary_entries'] as List? ?? const []))
      (e as Map)['text'] as String,
  ];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final service = HealthProfileService();
  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 20));

  // The service is one per app, so "phones" take turns: each has its own
  // storage, and picking one up starts the app on it.
  late Map<String, Map<String, Object>> storage;
  String? inHand;

  Future<void> pickUp(String phone) async {
    await settle();
    if (inHand != null) {
      final prefs = await SharedPreferences.getInstance();
      storage[inHand!] = {for (final k in prefs.getKeys()) k: prefs.get(k)!};
    }
    inHand = phone;
    SharedPreferences.setMockInitialValues(storage[phone] ?? {});
    service.discardCachedProfile();
    await AuthSession.clear();
    await AuthSession.update(userId: 'her', token: 'token');
  }

  Future<void> write(String text) => service.updateProfile(
    (p) => p.copyWith(
      diaryEntries: [
        ...p.diaryEntries,
        DiaryEntry(date: DateTime.now(), text: text),
      ],
    ),
  );

  /// Opens the app and waits for the server.
  Future<List<String>> openDiary() async {
    await service.loadProfile();
    await settle();
    final profile = await service.loadProfile();
    await settle();
    return [for (final e in profile.diaryEntries) e.text];
  }

  _Server use(_Server server) {
    HealthProfileService.overrideHttpClient(server.client);
    return server;
  }

  setUp(() {
    storage = {};
    inHand = null;
  });
  tearDown(() {
    HealthProfileService.overrideHttpClient(null);
    service.resetQueueForTest();
  });

  for (final versions in [true, false]) {
    group(versions ? 'current server' : 'server not updated yet', () {
      late _Server server;
      setUp(() => server = use(_Server(versions: versions)));

      test('entries written offline on both phones are all kept', () async {
        await pickUp('A');
        await write('first');
        await pickUp('B');
        expect(await openDiary(), ['first']);

        server.offline = true;
        await write('from B');
        await pickUp('A');
        await write('from A');
        await settle();
        expect(service.syncState.value, ProfileSyncState.failed);

        server.offline = false;
        await openDiary();
        expect(service.syncState.value, ProfileSyncState.synced);
        await pickUp('B');
        expect(await openDiary(), ['first', 'from B', 'from A']);
        await pickUp('A');
        expect(await openDiary(), ['first', 'from B', 'from A']);
        expect(server.diary, ['first', 'from B', 'from A']);
      });

      test('a new phone adds to the account instead of replacing it', () async {
        await pickUp('A');
        await write('years of diary');
        await settle();

        // The first thing the new phone does is save, while still offline.
        await pickUp('new');
        server.offline = true;
        await write('hello from my new phone');
        await settle();
        server.offline = false;
        expect(await openDiary(), [
          'years of diary',
          'hello from my new phone',
        ]);
        expect(server.diary, hasLength(2));
      });

      test('a deleted entry stays deleted on both', () async {
        await pickUp('A');
        await write('keep');
        await write('delete me');
        await pickUp('B');
        await openDiary();
        final shown = (await service.loadProfile()).diaryEntries;
        await service.removeDiaryEntry(shown.last);

        await pickUp('A'); // still has it, and saves something
        await write('later');
        expect(await openDiary(), ['keep', 'later']);
        await pickUp('B');
        expect(await openDiary(), ['keep', 'later']);
        expect(jsonEncode(server.stored), isNot(contains('delete me')));
      });

      test('opening the app with nothing new uploads nothing', () async {
        await pickUp('A');
        await write('one');
        await pickUp('B');
        await openDiary();
        await pickUp('A');
        await openDiary();
        expect(server.puts, 1);
      });
    });
  }

  test('another phone saving during the upload is not overwritten', () async {
    final server = use(_Server());
    await pickUp('A');
    await write('one');
    await settle();
    server.gets = server.puts = 0;

    server.beforeNextPut = () => server.save({
      ...server.stored!,
      'diary_entries': [
        ...server.stored!['diary_entries'] as List,
        DiaryEntry(date: DateTime(2026), text: 'other phone').toJson(),
      ],
    });
    await write('two');
    await settle();
    expect(server.diary, ['other phone', 'one', 'two']);
    // The refusal brought the other copy along: no extra download.
    expect((server.gets, server.puts), (0, 2));
    expect(service.profileUpdated.value!.diaryEntries, hasLength(3));
    expect(service.syncState.value, ProfileSyncState.synced);
  });

  test('a phone that keeps losing the race says so and keeps it all', () async {
    final server = use(_Server());
    await pickUp('A');
    await write('one');
    await settle();
    void busy() {
      server.version++;
      server.beforeNextPut = busy;
    }

    server.beforeNextPut = busy;
    await write('two');
    await settle();
    expect(service.syncState.value, ProfileSyncState.failed);
    expect(server.puts, lessThan(10));

    server.beforeNextPut = null;
    expect(await openDiary(), ['one', 'two']);
    expect(server.diary, ['one', 'two']);
  });

  test('an old backup put back on the server is filled up again', () async {
    final server = use(_Server());
    await pickUp('A');
    await write('monday');
    await settle();
    final backup = server.stored!;
    await write('tuesday');
    await settle();
    server.save(backup);
    await pickUp('A');
    expect(await openDiary(), ['monday', 'tuesday']);
    expect(server.diary, ['monday', 'tuesday']);
  });

  test('a history over the size limit still syncs, without the oldest '
      'chats', () async {
    final server = use(_Server());
    await pickUp('A');
    final start = DateTime(2026);
    await service.updateProfile(
      (p) => p.copyWith(
        conversationLog: [
          for (var i = 0; i < 400; i++)
            ConversationEntry(
              timestamp: start.add(Duration(minutes: i)),
              role: 'user',
              message: 'chat $i ${'x' * 1000}',
            ),
        ],
      ),
    );
    await write('still synced');
    await settle();
    expect(service.syncState.value, ProfileSyncState.synced);
    expect(server.diary, ['still synced']);
    final sent = server.stored!['conversation_log'] as List;
    expect(sent.length, inInclusiveRange(200, 260));
    expect((sent.last as Map)['message'], startsWith('chat 399 '));
    expect(
      utf8.encode(jsonEncode(server.stored)).length,
      lessThanOrEqualTo(HealthProfileService.maxSyncPayloadBytes),
    );
    // Nothing is lost on the phone, and nothing is sent twice.
    final puts = server.puts;
    await pickUp('A');
    await openDiary();
    expect((await service.loadProfile()).conversationLog, hasLength(400));
    expect(server.puts, puts);
  });

  test('deleting from the diary removes the entry she chose, even if another '
      "phone's entry arrives first", () async {
    final server = use(_Server());
    await pickUp('A');
    await write('chosen');
    await settle();
    final chosen = (await service.loadProfile()).diaryEntries.single;
    server.save({
      ...server.stored!,
      'diary_entries': [
        DiaryEntry(date: DateTime(2020), text: 'arrives').toJson(),
        ...server.stored!['diary_entries'] as List,
      ],
    });
    expect(await openDiary(), ['arrives', 'chosen']);
    await service.removeDiaryEntry(chosen);
    await settle();
    expect(server.diary, ['arrives']);
  });
}
