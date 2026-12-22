import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wellness_saheli/config/disclosures.dart';
import 'package:wellness_saheli/models/health_profile.dart';
import 'package:wellness_saheli/providers/cycle_provider.dart';
import 'package:wellness_saheli/services/auth_session.dart';
import 'package:wellness_saheli/services/cycle_sync.dart';
import 'package:wellness_saheli/services/health_profile_service.dart';

/// Stands in for the server's /cycle route: the newest change to each
/// date or setting wins, separately for every account.
class _Server {
  final Map<String, Map<String, dynamic>> stored = {};
  final List<String> calls = [];
  bool offline = false;
  bool oldVersion = false;
  Completer<void>? hold;

  http.Client get client => MockClient((request) async {
    calls.add(request.method);
    final body = request.method == 'PUT'
        ? jsonDecode(request.body) as Map<String, dynamic>
        : null;
    if (hold != null) await hold!.future;
    if (offline) throw http.ClientException('no internet');
    if (oldVersion) return http.Response('not here', 404);
    final user = request.headers['Authorization']!.replaceFirst(
      'Bearer tok-',
      '',
    );
    if (body != null) {
      final have = stored.putIfAbsent(
        user,
        () => {'starts': <String, dynamic>{}},
      );
      Object? newer(dynamic a, dynamic b) =>
          a == null || (b != null && b['at'] > a['at']) ? b : a;
      (body['starts'] as Map).forEach((day, mark) {
        have['starts'][day] = newer(have['starts'][day], mark);
      });
      for (final k in ['cycle_length', 'period_length']) {
        have[k] = newer(have[k], body[k]);
      }
    }
    final mine = stored[user];
    return mine == null
        ? http.Response('{}', 404)
        : http.Response(jsonEncode(mine), 200);
  });

  Set<String> marked(String user) => {
    for (final e in ((stored[user]?['starts'] ?? {}) as Map).entries)
      if (e.value['on'] == true) e.key as String,
  };
}

final _today = DateTime(
  DateTime.now().year,
  DateTime.now().month,
  DateTime.now().day,
);
DateTime _ago(int days) =>
    DateTime(_today.year, _today.month, _today.day - days);
String _key(DateTime d) => d.toIso8601String().substring(0, 10);

late _Server _server;

/// The profile (with her answer to the data notice) on the server.
final Map<String, HealthProfile> _profiles = {};

HealthProfile _profile(String user, {bool consent = true}) {
  final p = HealthProfile.empty(user);
  return consent
      ? p.copyWith(
          privacySettings: p.privacySettings.withConsent(DateTime.now()),
        )
      : p;
}

Future<void> _settle() async {
  for (var i = 0; i < 20; i++) {
    await Future<void>.delayed(const Duration(milliseconds: 2));
  }
}

/// A phone with nothing on it (or [saved]), the app open, signed out.
Future<CycleProvider> _phone([Map<String, Object> saved = const {}]) async {
  SharedPreferences.setMockInitialValues(saved);
  await AuthSession.clear();
  HealthProfileService().discardCachedProfile();
  final provider = CycleProvider();
  addTearDown(provider.dispose);
  await _settle();
  expect(provider.isLoaded, isTrue);
  return provider;
}

Future<void> _signIn(CycleProvider p, String user) async {
  await p.login(
    user,
    userId: user,
    token: 'tok-$user',
    tokenExpiresAt: DateTime.now().add(const Duration(hours: 1)),
  );
  await _settle();
}

/// Everything the app saved, to "reopen" the same phone later.
Future<Map<String, Object>> _storage() async {
  final prefs = await SharedPreferences.getInstance();
  return {for (final k in prefs.getKeys()) k: prefs.get(k)!};
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    _server = _Server();
    CycleSyncApi.overrideHttpClient(_server.client);
    _profiles
      ..clear()
      ..addAll({'amna': _profile('amna'), 'sana': _profile('sana')});
    HealthProfileService.overrideHttpClient(
      MockClient((request) async {
        final user = request.url.pathSegments.last;
        if (request.method == 'PUT') {
          _profiles[user] = HealthProfile.fromJson(jsonDecode(request.body));
          return http.Response('{}', 200);
        }
        if (request.method != 'GET') return http.Response('{}', 200);
        return http.Response(jsonEncode(_profiles[user]!.toJson()), 200);
      }),
    );
  });
  tearDown(() {
    CycleSyncApi.overrideHttpClient(null);
    HealthProfileService.overrideHttpClient(null);
  });

  test('BUG-A23: period dates and lengths follow her to a new phone', () async {
    final first = await _phone();
    await _signIn(first, 'amna');
    first.updateCycleLength(31);
    first.updatePeriodDuration(6);
    first.addPastPeriodStart(_ago(40));
    first.selectPeriodDate(_ago(9));
    await _settle();

    final second = await _phone();
    await _signIn(second, 'amna');
    expect(second.periodStarts, [_ago(40), _ago(9)]);
    expect(second.cycleData.lastPeriodStart, _ago(9));
    expect(second.cycleLength, 31);
    expect(second.periodDuration, 6);
  });

  test('dates already on the phone before this update are uploaded', () async {
    final phone = await _phone({
      'lastPeriodStart:amna': _ago(5).millisecondsSinceEpoch,
      'cycleLength:amna': 30,
      'periodDuration:amna': 5,
      'periodStarts:amna': jsonEncode([_key(_ago(35)), _key(_ago(5))]),
    });
    await _signIn(phone, 'amna');
    expect(_server.marked('amna'), {_key(_ago(35)), _key(_ago(5))});
    expect(_server.stored['amna']!['cycle_length']['value'], 30);
    // Never chosen, so not claimed to be her choice.
    expect(_server.stored['amna']!['period_length'], isNull);
  });

  test('nothing is uploaded until she accepts the new notice', () async {
    // Accepted the older notice, which said period dates stay on the phone.
    final old = _profile('amna').toJson();
    (old['privacy_settings'] as Map).remove('consent_version');
    _profiles['amna'] = HealthProfile.fromJson(old);

    final phone = await _phone();
    await _signIn(phone, 'amna');
    phone.selectPeriodDate(_ago(3));
    await phone.syncPeriodDates();
    expect(_server.calls, isEmpty);

    await HealthProfileService().updateProfile(
      (p) => p.copyWith(
        privacySettings: p.privacySettings.withConsent(DateTime.now()),
      ),
    );
    await _settle();
    expect(_server.marked('amna'), {_key(_ago(3))});
  });

  test('nothing is sent while signed out', () async {
    final phone = await _phone();
    phone.selectPeriodDate(_ago(3));
    await _settle();
    expect(_server.calls, isEmpty);
  });

  test('no internet: the date is kept and sent later', () async {
    final phone = await _phone();
    await _signIn(phone, 'amna');
    _server.offline = true;
    phone.selectPeriodDate(_ago(3));
    await _settle();
    expect(phone.periodStarts, [_ago(3)]);
    expect(_server.marked('amna'), isEmpty);

    // Closed and opened again with internet.
    final saved = await _storage();
    _server.offline = false;
    final reopened = await _phone(saved);
    await _signIn(reopened, 'amna');
    expect(reopened.periodStarts, [_ago(3)]);
    expect(_server.marked('amna'), {_key(_ago(3))});
  });

  test('a server without this feature changes nothing on the phone', () async {
    final phone = await _phone();
    await _signIn(phone, 'amna');
    _server.oldVersion = true;
    phone.selectPeriodDate(_ago(3));
    await _settle();
    expect(phone.periodStarts, [_ago(3)]);
    _server.oldVersion = false;
    await phone.syncPeriodDates();
    expect(_server.marked('amna'), {_key(_ago(3))});
  });

  test('a removed date stays removed on her other phone', () async {
    final first = await _phone();
    await _signIn(first, 'amna');
    first.addPastPeriodStart(_ago(40));
    first.selectPeriodDate(_ago(9));
    await _settle();
    final firstPhone = await _storage();

    final second = await _phone();
    await _signIn(second, 'amna');
    second.selectPeriodDate(_ago(9)); // a second tap un-marks it
    await _settle();
    expect(second.periodStarts, [_ago(40)]);

    final again = await _phone(firstPhone);
    await _signIn(again, 'amna');
    expect(again.periodStarts, [_ago(40)]);
    expect(again.cycleData.lastPeriodStart, _ago(40));
    expect(again.getLogFor(_ago(9)).isPeriodDay, isFalse);
    expect(_server.marked('amna'), {_key(_ago(40))});
  });

  test('dates logged on two phones without internet are combined', () async {
    final first = await _phone();
    await _signIn(first, 'amna');
    first.selectPeriodDate(_ago(60));
    await _settle();
    final second = await _phone();
    _server.offline = true;
    await _signIn(second, 'amna');
    second.selectPeriodDate(_ago(30));
    await _settle();
    _server.offline = false;
    await second.syncPeriodDates();
    expect(second.periodStarts, [_ago(60), _ago(30)]);
    expect(_server.marked('amna'), {_key(_ago(60)), _key(_ago(30))});
  });

  test('the same period logged a day apart on two phones counts once: the '
      'newest date is kept', () async {
    final first = await _phone();
    await _signIn(first, 'amna');
    first.selectPeriodDate(_ago(5));
    await _settle();
    final second = await _phone();
    _server.offline = true;
    await _signIn(second, 'amna');
    second.selectPeriodDate(_ago(4));
    await _settle();
    _server.offline = false;
    await second.syncPeriodDates();
    expect(second.periodStarts, [_ago(4)]);
    expect(_server.marked('amna'), {_key(_ago(4))});
  });

  test('a change made while an upload is running is not lost', () async {
    final phone = await _phone();
    await _signIn(phone, 'amna');
    _server.hold = Completer<void>();
    phone.selectPeriodDate(_ago(40));
    await _settle();
    phone.selectPeriodDate(_ago(9));
    phone.selectPeriodDate(_ago(40)); // removed again
    _server.hold!.complete();
    _server.hold = null;
    await _settle();
    expect(phone.periodStarts, [_ago(9)]);
    expect(_server.marked('amna'), {_key(_ago(9))});
  });

  test('two accounts on one phone never mix', () async {
    final phone = await _phone();
    await _signIn(phone, 'amna');
    phone.selectPeriodDate(_ago(9));
    await _settle();
    await phone.logout();
    await _signIn(phone, 'sana');
    expect(phone.periodStarts, isEmpty);
    expect(_server.marked('sana'), isEmpty);
    phone.selectPeriodDate(_ago(2));
    await _settle();
    expect(_server.marked('amna'), {_key(_ago(9))});
    expect(_server.marked('sana'), {_key(_ago(2))});
  });

  test('an answer that arrives after she signed out is ignored', () async {
    _server.stored['amna'] = {
      'starts': {
        _key(_ago(9)): {'on': true, 'at': 5},
      },
    };
    final phone = await _phone();
    _server.hold = Completer<void>();
    await _signIn(phone, 'amna');
    await phone.logout(removeData: true);
    _server.hold!.complete();
    await _settle();
    expect(phone.periodStarts, isEmpty);
    expect(await _storage(), isNot(contains('cycleSync:amna')));
  });

  test('delete my data: nothing is sent once the delete has begun', () async {
    final phone = await _phone();
    await _signIn(phone, 'amna');
    phone.selectPeriodDate(_ago(9));
    await _settle();
    await phone.pausePeriodSync();
    _server.stored.clear();
    phone.selectPeriodDate(_ago(40));
    await phone.syncPeriodDates();
    await _settle();
    expect(_server.stored, isEmpty);

    // The delete failed: syncing carries on.
    phone.resumePeriodSync();
    await _settle();
    expect(_server.marked('amna'), {_key(_ago(9)), _key(_ago(40))});
  });

  test('after her data was deleted elsewhere, just opening the app does not '
      'upload it again', () async {
    final phone = await _phone();
    await _signIn(phone, 'amna');
    phone.selectPeriodDate(_ago(9));
    await _settle();
    _server.stored.clear();
    await phone.syncPeriodDates();
    expect(_server.calls.last, 'GET');
    expect(_server.stored, isEmpty);
  });

  test('older saved consent asks again, current consent does not', () {
    final accepted = PrivacySettings.fromJson({
      'consent_accepted_at': '2026-12-01T10:00:00',
    });
    expect(accepted.hasCurrentConsent, isFalse);
    final now = accepted.withConsent(DateTime(2026, 12, 22));
    expect(now.consentVersion, kConsentVersion);
    expect(PrivacySettings.fromJson(now.toJson()).hasCurrentConsent, isTrue);
  });

  test('a damaged record on the phone is skipped, not fatal', () {
    expect(CycleRecord.decode('not json').starts, isEmpty);
    final r = CycleRecord.decode(
      '{"starts":{"2026-01-05":{"on":true,"at":3},"x":{"on":true,"at":1},'
      '"2026-01-06":7},"cycle_length":"28"}',
    );
    expect(r.starts.keys, ['2026-01-05']);
    expect(r.cycleLength, isNull);
  });
}
