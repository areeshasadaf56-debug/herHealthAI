import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wellness_saheli/models/cycle_data.dart';
import 'package:wellness_saheli/models/cycle_insights.dart';
import 'package:wellness_saheli/models/daily_log.dart';
import 'package:wellness_saheli/models/health_profile.dart';
import 'package:wellness_saheli/providers/cycle_provider.dart';
import 'package:wellness_saheli/services/ai_service.dart';
import 'package:wellness_saheli/services/auth_session.dart';
import 'package:wellness_saheli/services/chat_nav_hints.dart';
import 'package:wellness_saheli/services/chat_profile_updates.dart';
import 'package:wellness_saheli/services/cycle_report.dart';
import 'package:wellness_saheli/services/health_profile_service.dart';
import 'package:wellness_saheli/services/insights_service.dart';
import 'package:wellness_saheli/services/pattern_insights.dart';
import 'package:wellness_saheli/services/premium_service.dart';
import 'package:wellness_saheli/services/profile_merge.dart';
import 'package:wellness_saheli/services/reminder_service.dart';
import 'package:wellness_saheli/services/safety_filter.dart';

/// White box testing: faults found by reading the code path by path. The
/// WB ids match QA_Documentation/White_Box_Test_Report.md.

Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 40));

Future<void> signInAs(String id) => AuthSession.update(
  userId: id,
  token: 'token-$id',
  expiresAt: DateTime.now().add(const Duration(hours: 1)),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final service = HealthProfileService();

  /// What a restart leaves: the saved files, but nothing in memory.
  void restartApp() {
    service.discardCachedProfile();
    service.resetQueueForTest();
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AuthSession.clear();
    restartApp();
  });

  tearDown(() {
    HealthProfileService.overrideHttpClient(null);
    PremiumService.overrideHttpClient(null);
    InsightsService.overrideHttpClient(null);
  });

  group('WB-S01: the sign-up password goes with the code', () {
    Future<Map<String, dynamic>> confirm({String? password}) async {
      late Map<String, dynamic> sent;
      final client = MockClient((r) async {
        if (r.url.path.endsWith('/confirm')) sent = jsonDecode(r.body);
        return http.Response('{"detail": "stop here"}', 400);
      });
      await http.runWithClient(() async {
        final cycle = CycleProvider();
        await cycle.confirmVerificationCode(
          email: 'a@example.com',
          purpose: 'signup',
          code: '123456',
          password: password,
        );
      }, () => client);
      return sent;
    }

    test('sent when known, left out when not', () async {
      expect((await confirm(password: 'secret123'))['password'], 'secret123');
      expect((await confirm()).containsKey('password'), isFalse);
    });
  });

  group('WB-A01: reminders when no period was logged for over a year', () {
    for (final days in [300, 421, 600, 2000]) {
      test('$days days: every reminder is in the future', () {
        final now = DateTime(2026, 12, 11, 10);
        final start = DateTime(now.year, now.month, now.day - days);
        final plan = planReminders(
          const ReminderSettings(fertileHeadsUp: true, pill: true),
          ReminderInputs(
            now: now,
            lastPeriodStart: start,
            cycleLength: 28,
            ovulationDay: 14,
            prediction: CyclePrediction.fromStarts([start]),
            streak: LoggingStreak.fromLogs({}, now),
            urdu: false,
          ),
        );
        // The phone refuses a reminder in the past, and the ones after it
        // in the list (the pill!) were then never set.
        expect(plan.where((r) => !r.when.isAfter(now)), isEmpty);
        expect(
          plan.map((r) => r.id),
          containsAll([
            ReminderIds.periodHeadsUp,
            ReminderIds.fertileHeadsUp,
            ReminderIds.pill,
          ]),
        );
        for (final r in plan.where((r) => r.id <= 2)) {
          expect(r.when.difference(now).inDays, lessThanOrEqualTo(28));
        }
      });
    }
  });

  group('WB-A02: a change that was not uploaded before the app closed', () {
    late List<String> uploaded;
    late http.Response Function() onGet;
    var offline = false;

    setUp(() async {
      uploaded = [];
      offline = false;
      onGet = () => http.Response('{}', 404);
      HealthProfileService.overrideHttpClient(
        MockClient((r) async {
          if (offline) throw http.ClientException('no internet');
          if (r.method == 'PUT') {
            uploaded.add(r.body);
            return http.Response('{}', 200);
          }
          return onGet();
        }),
      );
      await signInAs('u1');
    });

    Future<void> note(String text) => service.updateProfile(
      (p) => p.copyWith(lifestyle: p.lifestyle.copyWith(notes: text)),
    );

    test('is uploaded the next time the app opens', () async {
      await note('first');
      await settle();
      final onServer = uploaded.single;
      onGet = () => http.Response(onServer, 200);

      offline = true;
      await note('written offline');
      await settle();
      expect(service.syncState.value, ProfileSyncState.failed);

      restartApp();
      offline = false;
      await service.loadProfile();
      await settle();
      expect(uploaded, hasLength(2));
      expect(uploaded.last, contains('written offline'));

      // And only once.
      restartApp();
      onGet = () => http.Response(uploaded.last, 200);
      await service.loadProfile();
      await settle();
      expect(uploaded, hasLength(2));
    });

    test(
      'still offline at the next start: she is told, nothing is lost',
      () async {
        offline = true;
        await note('written offline');
        await settle();
        restartApp();
        final shown = await service.loadProfile();
        await settle();
        expect(shown.lifestyle.notes, 'written offline');
        expect(service.syncState.value, ProfileSyncState.failed);
      },
    );

    test('a newer copy from another phone still wins', () async {
      offline = true;
      await note('old');
      await settle();
      restartApp();
      offline = false;
      final before = HealthProfile.empty('u1');
      final newer = stampChanges(
        before,
        before.copyWith(lifestyle: const Lifestyle(notes: 'newer')),
        DateTime.now().add(const Duration(minutes: 1)),
      ).toJson();
      onGet = () => http.Response(jsonEncode(newer), 200);
      await service.loadProfile();
      await settle();
      expect(uploaded, isEmpty);
      expect(service.profileUpdated.value!.lifestyle.notes, 'newer');
    });

    test('nothing waiting: opening the app uploads nothing', () async {
      await note('saved');
      await settle();
      restartApp();
      onGet = () => http.Response('{}', 404); // deleted on another phone
      await service.loadProfile();
      await settle();
      expect(uploaded, hasLength(1));
    });
  });

  test('WB-A03: the time of the last change carries its time zone', () {
    final json = HealthProfile.empty('u').toJson();
    final text = json['last_updated'] as String;
    // Without it, a phone in another country reads the wrong moment and
    // can keep the older of two copies.
    expect(DateTime.parse(text).isUtc, isTrue);
    final back = HealthProfile.fromJson(json).lastUpdated;
    expect(back.isUtc, isFalse, reason: 'the diary shows local time');
    expect(back.isAtSameMomentAs(DateTime.parse(text)), isTrue);
    // Copies saved by older versions have no zone: local time, as before.
    final old = HealthProfile.fromJson({'last_updated': '2026-01-02T03:04:05'});
    expect(old.lastUpdated, DateTime(2026, 1, 2, 3, 4, 5));
  });

  group('WB-A04: an answer that arrives after someone else signed in', () {
    test("does not give her the previous person's Premium", () async {
      final gate = Completer<void>();
      PremiumService.overrideHttpClient(
        MockClient((r) async {
          await gate.future;
          return http.Response('{"premium": true, "plan": "yearly"}', 200);
        }),
      );
      await signInAs('paid');
      final pending = PremiumService.instance.refresh();
      await settle();
      await signInAs('free');
      gate.complete();
      expect(await pending, isFalse);
      expect(PremiumService.instance.isPremium, isFalse);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('premium_status:free'), isNull);
    });
  });

  group('WB-A05: a late "session expired" does not sign out the next user', () {
    test('profile upload', () async {
      final gate = Completer<void>();
      HealthProfileService.overrideHttpClient(
        MockClient((r) async {
          if (r.method != 'PUT') return http.Response('{}', 404);
          await gate.future;
          return http.Response('{}', 401);
        }),
      );
      await signInAs('first');
      await service.updateProfile((p) => p.copyWith());
      await settle();
      await signInAs('second');
      gate.complete();
      await settle();
      expect(AuthSession.userId, 'second');
    });

    test('chat', () async {
      final gate = Completer<void>();
      final client = MockClient((r) async {
        await gate.future;
        return http.Response('{}', 401);
      });
      await signInAs('first');
      final pending = http.runWithClient(
        () => AiService().sendMessage(message: 'hi', history: const []),
        () => client,
      );
      final failed = expectLater(
        pending,
        throwsA(isA<AuthRequiredException>()),
      );
      await settle();
      await signInAs('second');
      gate.complete();
      await failed;
      expect(AuthSession.userId, 'second');
    });
  });

  group('WB-A06: values from the AI or the server that cannot be read', () {
    HealthProfile known() => HealthProfile.empty('u').copyWith(
      lifestyle: const Lifestyle(regularExercise: true),
      reproductiveHistory: const ReproductiveHistory(cycleLengthDays: 30),
    );

    HealthProfile apply(Map<String, dynamic> raw) {
      final clean = sanitizeChatProfileUpdates(raw);
      return clean == null ? known() : applyChatProfileUpdates(known(), clean);
    }

    test('an unclear yes/no keeps what is on record', () {
      final p = apply({
        'lifestyle': {'regular_exercise': 'sometimes'},
      });
      expect(p.lifestyle.regularExercise, isTrue);
    });

    test('a decimal cycle length is read, not erased', () {
      final p = apply({
        'reproductive_history': {'cycle_length_days': '28.0'},
      });
      expect(p.reproductiveHistory.cycleLengthDays, 28);
    });

    test('text that parses to infinity or not-a-number is dropped', () {
      for (final bad in ['Infinity', 'NaN', '1e999']) {
        final p = apply({
          'reproductive_history': {'cycle_length_days': bad},
        });
        expect(p.reproductiveHistory.cycleLengthDays, 30, reason: bad);
      }
    });

    test('a huge number does not make the whole profile unreadable', () {
      final json = jsonDecode(
        '{"user_id": "u", "demographics": {"age_yrs": 1e999},'
        ' "lifestyle": {"notes": "kept"}}',
      );
      final p = HealthProfile.fromJson(json as Map<String, dynamic>);
      expect(p.demographics.ageYrs, isNull);
      expect(p.lifestyle.notes, 'kept');
    });
  });

  test('WB-S03: crisis wording the server knows but the app missed', () {
    for (final text in [
      'I keep hurting myself',
      'I might harm myself',
      'I have been self-harming',
      'خود\u200cکشی',
      'jeena nahi hai',
    ]) {
      expect(containsCrisisSignal(text), isTrue, reason: text);
    }
    expect(containsCrisisSignal('I hurt my knee'), isFalse);
  });

  group('WB-A07: hint buttons under chat replies', () {
    String? hint(String text) => detectChatNavHint(userText: text)?.target;

    test('hormone words are not endometriosis', () {
      expect(hint('Should I see an endocrinologist?'), isNull);
      expect(hint('Do endorphins help?'), isNull);
    });

    test('endometriosis still is', () {
      for (final text in ['endo', 'Endometriosis?', 'my endometrium']) {
        expect(hint(text), 'endo', reason: text);
      }
    });
  });

  group('WB-A08: a web page instead of an answer', () {
    setUp(() => signInAs('u1'));

    test('weekly insights give a readable message', () async {
      InsightsService.overrideHttpClient(
        MockClient((_) async => http.Response('<html>busy</html>', 200)),
      );
      await expectLater(
        InsightsService().fetch(summary: const {}, language: 'en'),
        throwsA(isA<InsightsException>()),
      );
    });

    test('chat does not blame her internet', () async {
      await expectLater(
        http.runWithClient(
          () => AiService().sendMessage(message: 'hi', history: const []),
          () => MockClient((_) async => http.Response('<html></html>', 200)),
        ),
        throwsA(isA<ChatServerException>()),
      );
    });
  });

  test('WB-A09: the 90 day window holds when clocks change', () {
    // Only a phone in a country with daylight saving shows this:
    // TZ=America/New_York flutter test test/whitebox_defects_test.dart
    for (var i = 0; i < 365; i++) {
      final now = DateTime(2026, 1, 1 + i, 12);
      final d = DateTime(now.year, now.month, now.day - 91);
      final found = findPatterns(
        cycle: CycleData(),
        logs: {LoggingStreak.keyFor(d): DailyLog(mood: 'Happy')},
        now: now,
      );
      expect(found.loggedDays, 0, reason: '$now');
    }
  });

  test('WB-A10: a report made on the 31st covers whole months', () {
    DateTime from(DateTime now, int months) => buildCycleReportData(
      name: '',
      cycle: CycleData(),
      logs: const {},
      months: months,
      now: now,
    ).from;
    expect(from(DateTime(2026, 8, 31), 6), DateTime(2026, 2, 28));
    expect(from(DateTime(2024, 8, 31), 6), DateTime(2024, 2, 29));
    expect(from(DateTime(2026, 12, 31), 6), DateTime(2026, 6, 30));
    expect(from(DateTime(2026, 3, 15), 6), DateTime(2025, 9, 15));
  });
}
