import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage_platform_interface/flutter_secure_storage_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wellness_saheli/providers/cycle_provider.dart';
import 'package:wellness_saheli/services/auth_session.dart';
import 'package:wellness_saheli/services/health_store.dart';

const _channel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');

/// The phone's keystore. Survives "restarts" within a test.
final Map<String, String> _keystore = {};
bool _keystoreBroken = false;

/// Everything on disk, as the next start of the app would find it.
Future<Map<String, Object>> _disk() async {
  final prefs = await SharedPreferences.getInstance();
  return {for (final k in prefs.getKeys()) k: prefs.get(k)!};
}

/// Starts the app again with [disk] (by default, what is there now).
Future<HealthStore> _restart([Map<String, Object>? disk]) async {
  SharedPreferences.setMockInitialValues(disk ?? await _disk());
  return HealthStore.getInstance();
}

const _logs =
    '{"2026-12-01":{"isPeriodDay":true,"mood":"Tired","symptoms":["Cramps"]}}';

/// What a version without encryption left behind.
const Map<String, Object> _plain = {
  'lastPeriodStart:amna': 1796083200000,
  'cycleLength:amna': 30,
  'remindersEnabled:amna': false,
  'dailyLogs:amna': _logs,
  'dailyLogs:sana': '{}',
  'cycleSync:amna': '{"starts":{}}',
  'health_profile_cache_amna': '{"user_id":"amna"}',
  'weekly_insights_amna': '{"headline":"x"}',
  'reminderSettings': '{"pill":true}',
  'pcosDoctorNotes': 'my private note',
  'pcosDoctorQuestions': <String>['one', 'two'],
  'isLoggedIn': true,
  'language': 'ur',
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    // Talk to the fake keystore below, not the one every other test uses.
    FlutterSecureStoragePlatform.instance = MethodChannelFlutterSecureStorage();
    _keystore.clear();
    _keystoreBroken = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, (call) async {
          if (_keystoreBroken) throw PlatformException(code: 'keystore');
          final args = call.arguments as Map;
          final key = args['key'] as String?;
          switch (call.method) {
            case 'read':
              return _keystore[key];
            case 'write':
              _keystore[key!] = args['value'] as String;
            case 'delete':
              _keystore.remove(key);
          }
          return null;
        });
  });

  test('old plain data is encrypted once and still reads the same', () async {
    final store = await _restart(_plain);
    final disk = await _disk();

    expect(disk.keys.toSet(), _plain.keys.toSet());
    for (final key in _plain.keys) {
      final encrypted = '${disk[key]}'.startsWith('enc1:');
      expect(encrypted, !{'isLoggedIn', 'language'}.contains(key), reason: key);
    }
    expect('$disk', isNot(contains('Cramps')));
    expect('$disk', isNot(contains('private note')));

    void readsBack(HealthStore s) {
      expect(s.getInt('lastPeriodStart:amna'), 1796083200000);
      expect(s.getInt('cycleLength:amna'), 30);
      expect(s.getBool('remindersEnabled:amna'), isFalse);
      expect(s.getString('dailyLogs:amna'), _logs);
      expect(s.getString('pcosDoctorNotes'), 'my private note');
      expect(s.getStringList('pcosDoctorQuestions'), ['one', 'two']);
      expect(s.getBool('isLoggedIn'), isTrue);
      expect(s.getString('language'), 'ur');
    }

    readsBack(store);
    readsBack(await _restart());
    expect(await _disk(), disk, reason: 'the second start changes nothing');
  });

  test('the key is not kept with the data', () async {
    await _restart(_plain);
    final key = _keystore.values.single;
    expect(base64Decode(key), hasLength(32));
    expect('${await _disk()}', isNot(contains(key)));
  });

  test('the app itself reads and writes encrypted data', () async {
    Future<CycleProvider> openApp() async {
      final p = CycleProvider();
      addTearDown(p.dispose);
      while (!p.isLoaded) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      return p;
    }

    SharedPreferences.setMockInitialValues({
      'lastPeriodStart': DateTime(2026, 12, 1).millisecondsSinceEpoch,
      'cycleLength': 31,
      'dailyLogs': _logs,
    });
    await AuthSession.clear();
    final app = await openApp();
    expect(app.cycleLength, 31);
    expect(app.getLogFor(DateTime(2026, 12, 1)).mood, 'Tired');
    app.logMood(DateTime(2026, 12, 2), 'Happy');
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect('${await _disk()}', isNot(contains('Happy')));

    SharedPreferences.setMockInitialValues(await _disk());
    final again = await openApp();
    expect(again.cycleLength, 31);
    expect(again.getLogFor(DateTime(2026, 12, 1)).mood, 'Tired');
    expect(again.getLogFor(DateTime(2026, 12, 2)).mood, 'Happy');
  });

  test('without secure storage the app works and data stays plain', () async {
    _keystoreBroken = true;
    final store = await _restart(_plain);
    expect(await _disk(), _plain);
    expect(store.getInt('cycleLength:amna'), 30);
    await store.setInt('cycleLength:amna', 27);
    expect(store.getInt('cycleLength:amna'), 27);

    _keystoreBroken = false;
    final later = await _restart();
    expect((await _disk())['cycleLength:amna'], startsWith('enc1:'));
    expect(later.getInt('cycleLength:amna'), 27);
  });

  test('data is not lost when the keystore fails for one start', () async {
    await _restart(_plain);
    _keystoreBroken = true;
    final locked = await _restart();
    expect(locked.getString('dailyLogs:amna'), isNull);
    await locked.setString('dailyLogs:amna', '{"2026-12-03":{"mood":"Calm"}}');
    await locked.setString('dailyLogs:amna', '{"2026-12-04":{"mood":"Sad"}}');
    await locked.setInt('cycleLength:amna', 29);

    _keystoreBroken = false;
    final store = await _restart();
    expect(jsonDecode(store.getString('dailyLogs:amna')!).keys, [
      '2026-12-01',
      '2026-12-04',
    ]);
    expect(store.getInt('cycleLength:amna'), 29);
    expect(store.getString('pcosDoctorNotes'), 'my private note');
    expect((await _disk()).keys.where((k) => k.startsWith('locked:')), isEmpty);
  });

  test('a lost key leaves the old value set aside and a usable app', () async {
    await _restart(_plain);
    final before = (await _disk())['dailyLogs:amna'];
    _keystore.clear();
    final store = await _restart();
    expect(store.getString('dailyLogs:amna'), isNull);
    await store.setString('dailyLogs:amna', _logs);
    expect((await _disk())['locked:dailyLogs:amna'], before);
    expect((await _restart()).getString('dailyLogs:amna'), _logs);
  });

  test('a value copied to another account does not open', () async {
    final store = await _restart(_plain);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('dailyLogs:sana', prefs.getString('dailyLogs:amna')!);
    expect(store.getString('dailyLogs:sana'), isNull);
  });

  test('remove also removes the copy set aside', () async {
    await _restart(_plain);
    _keystore.clear();
    final store = await _restart();
    await store.setString('dailyLogs:amna', '{}');
    await store.remove('dailyLogs:amna');
    expect('${(await _disk()).keys}', isNot(contains('dailyLogs:amna')));
  });

  test('screens opening at the same moment share one key', () async {
    SharedPreferences.setMockInitialValues(_plain);
    final stores = await Future.wait([
      for (var i = 0; i < 5; i++) HealthStore.getInstance(),
    ]);
    expect(stores.toSet(), hasLength(1));
    expect(stores.first.getString('dailyLogs:amna'), _logs);
  });
}
