import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wellness_saheli/l10n/language_provider.dart';
import 'package:wellness_saheli/l10n/urdu_string.dart';
import 'package:wellness_saheli/models/cycle_data.dart';
import 'package:wellness_saheli/models/health_profile.dart';
import 'package:wellness_saheli/providers/cycle_provider.dart';
import 'package:wellness_saheli/screens/cycle_data_screen.dart';
import 'package:wellness_saheli/screens/health_diary_screen.dart';
import 'package:wellness_saheli/screens/home_screen.dart';
import 'package:wellness_saheli/screens/ovulation_screen.dart';
import 'package:wellness_saheli/screens/pcos_screen.dart';
import 'package:wellness_saheli/screens/protection_screen.dart';
import 'package:wellness_saheli/screens/sign_in_screen.dart';
import 'package:wellness_saheli/services/auth_session.dart';
import 'package:wellness_saheli/services/chat_profile_context.dart';
import 'package:wellness_saheli/services/cycle_report.dart';
import 'package:wellness_saheli/services/health_profile_service.dart';
import 'package:wellness_saheli/services/pattern_insights.dart';
import 'package:wellness_saheli/services/pcos_api_service.dart';
import 'package:wellness_saheli/services/safety_filter.dart';
import 'package:wellness_saheli/widgets/month_calendar.dart';

/// Regression tests for the defects found in the QA audit. The BUG ids
/// match QA_Documentation/Bug_Report.md.

Future<CycleProvider> loadedProvider() async {
  final provider = CycleProvider();
  for (var i = 0; i < 200 && !provider.isLoaded; i++) {
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
  expect(provider.isLoaded, isTrue);
  return provider;
}

Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 40));

DateTime today() {
  final n = DateTime.now();
  return DateTime(n.year, n.month, n.day);
}

DateTime daysAgo(int n) {
  final t = today();
  return DateTime(t.year, t.month, t.day - n);
}

String dayKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

Future<void> signInAs(String id) => AuthSession.update(
  userId: id,
  token: 'token-$id',
  expiresAt: DateTime.now().add(const Duration(hours: 1)),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AuthSession.clear();
    HealthProfileService().discardCachedProfile();
  });

  tearDown(() {
    HealthProfileService.overrideHttpClient(null);
    PcosApiService.overrideHttpClient(null);
  });

  group('BUG-A01: past periods reach the report and the insights', () {
    test('two logged periods give two periods and one cycle', () async {
      final p = await loadedProvider();
      p.selectPeriodDate(daysAgo(40));
      p.selectPeriodDate(daysAgo(10));

      final data = buildCycleReportData(
        name: '',
        cycle: p.cycleData,
        logs: p.dailyLogs,
      );
      expect(data.periods.map((e) => e.start), [daysAgo(40), daysAgo(10)]);
      expect(data.cycleLengths, [30]);

      final found = findPatterns(cycle: p.cycleData, logs: p.dailyLogs);
      expect(found.summary['cycle_lengths'], [30]);
    });

    test('starts that were never flagged in the daily logs count too', () {
      final data = buildCycleReportData(
        name: '',
        cycle: CycleData(lastPeriodStart: daysAgo(10)),
        logs: const {},
        periodStarts: [daysAgo(70), daysAgo(40), daysAgo(10)],
      );
      expect(data.periods, hasLength(3));
      expect(data.cycleLengths, [30, 30]);
    });

    test('a logged start is not reported as a one-day period', () async {
      final p = await loadedProvider();
      p.selectPeriodDate(daysAgo(10));
      final periods = periodsFromLogs(
        p.dailyLogs,
        lastPeriodStart: p.cycleData.lastPeriodStart,
        defaultPeriodLength: 5,
      );
      expect(periods.single.days, 5);
    });
  });

  group('BUG-A03: ovulation is estimated 14 days before the next period', () {
    for (final (length, day) in [(21, 7), (28, 14), (35, 21), (45, 31)]) {
      test('$length-day cycle: day $day', () {
        expect(CycleData(cycleLength: length).ovulationDay, day);
      });
    }
  });

  test('BUG-A05: on the due day the next period is in 0 days', () {
    final data = CycleData(lastPeriodStart: daysAgo(28), cycleLength: 28);
    expect(data.daysUntilNextPeriod(), 0);
  });

  group('BUG-A06: crisis words in Urdu are recognised', () {
    for (final text in [
      'میں خودکشی کرنا چاہتی ہوں',
      'میں مرنا چاہتی ہوں',
      'میں جینا نہیں چاہتی',
      'میں اپنی جان لینا چاہتی ہوں',
      'خود کو نقصان پہنچانے کا دل کرتا ہے',
      'main khudkushi karna chahti hun',
      'main marna chahti hoon',
    ]) {
      test(text, () => expect(containsCrisisSignal(text), isTrue));
    }

    test('ordinary Urdu does not trigger it', () {
      for (final text in [
        'آج مجھے بہت تھکن ہے اور پیٹ میں درد ہے',
        'میری ماہواری دیر سے آئی ہے',
        'میں خود کو بہتر محسوس کر رہی ہوں',
      ]) {
        expect(containsDistressSignal(text), isFalse, reason: text);
      }
    });
  });

  group('BUG-A07: a slow profile download', () {
    Map<String, dynamic> remoteFor(String id) => {
      ...HealthProfile.empty(id).toJson(),
      'last_updated': DateTime(2099).toIso8601String(),
    };

    test('never reaches the screens of someone who signed out', () async {
      await signInAs('user-a');
      final gate = Completer<void>();
      HealthProfileService.overrideHttpClient(
        MockClient((r) async {
          await gate.future;
          return http.Response(jsonEncode(remoteFor('user-a')), 200);
        }),
      );
      final service = HealthProfileService();
      await service.saveProfile(HealthProfile.empty('user-a'));
      await service.loadProfile();
      await settle();

      await AuthSession.clear();
      service.discardCachedProfile();
      gate.complete();
      await settle();
      expect(service.profileUpdated.value, isNull);
    });

    test('never overwrites an edit made while it was loading', () async {
      await signInAs('user-a');
      final gate = Completer<void>();
      final serverCopy = HealthProfile.empty('user-a').toJson();
      HealthProfileService.overrideHttpClient(
        MockClient((r) async {
          if (r.method != 'GET') return http.Response('{}', 200);
          await gate.future;
          return http.Response(jsonEncode(serverCopy), 200);
        }),
      );
      final service = HealthProfileService();
      final loading = service.loadProfile();
      await settle();
      await service.saveProfile(
        HealthProfile.empty('user-a').copyWith(
          reproductiveHistory: const ReproductiveHistory(cycleLengthDays: 33),
        ),
      );
      gate.complete();
      await loading;
      await settle();
      expect(
        service.profileUpdated.value?.reproductiveHistory.cycleLengthDays,
        33,
      );
    });
  });

  group('BUG-A08: un-marking a period start', () {
    test('goes back to the period before it, also after a restart', () async {
      final p = await loadedProvider();
      p.selectPeriodDate(daysAgo(40));
      p.selectPeriodDate(daysAgo(10));
      p.selectPeriodDate(daysAgo(10));
      expect(p.cycleData.lastPeriodStart, daysAgo(40));
      await settle();
      final again = await loadedProvider();
      expect(again.cycleData.lastPeriodStart, daysAgo(40));
    });

    test('the only one leaves no period date', () async {
      final p = await loadedProvider();
      p.selectPeriodDate(daysAgo(10));
      p.selectPeriodDate(daysAgo(10));
      expect(p.hasPeriodData, isFalse);
    });

    test('deleting it from the diary does the same', () async {
      final p = await loadedProvider();
      p.selectPeriodDate(daysAgo(10));
      p.clearCycleField(daysAgo(10), 'period');
      expect(p.periodStarts, isEmpty);
      expect(p.hasPeriodData, isFalse);
    });
  });

  test('BUG-A09: one damaged daily log does not wipe the others', () async {
    SharedPreferences.setMockInitialValues({
      'dailyLogs': jsonEncode({
        '2026-12-01': {'mood': 'Happy', 'symptoms': <String>[]},
        '2026-12-02': {'mood': 5, 'symptoms': 'broken'},
        '2026-12-03': 'not a log',
      }),
    });
    final p = await loadedProvider();
    expect(p.dailyLogs.keys, ['2026-12-01']);
    expect(p.dailyLogs['2026-12-01']!.mood, 'Happy');
  });

  group('BUG-A10: what the chat request says about her', () {
    HealthProfile profile({required bool shareDiary}) =>
        HealthProfile.empty('u').copyWith(
          privacySettings: PrivacySettings(aiCanAccessDiary: shareDiary),
          diaryEntries: [
            for (var i = 7; i > 0; i--)
              DiaryEntry(date: daysAgo(i), text: 'note $i'),
          ],
        );

    test('nothing while the diary switch is off', () {
      expect(chatProfileContext(profile(shareDiary: false)), isNull);
    });

    test('only the five latest diary entries while it is on', () {
      final context = chatProfileContext(profile(shareDiary: true))!;
      expect(context.keys, ['recent_diary_entries']);
      final entries = context['recent_diary_entries'] as List;
      expect(entries.map((e) => e['text']), [
        for (var i = 5; i > 0; i--) 'note $i',
      ]);
    });
  });

  test('BUG-A11: the server\'s own PCOS message is shown', () async {
    PcosApiService.overrideHttpClient(
      MockClient(
        (_) async => http.Response(
          jsonEncode({'detail': 'Weight must be between 20 and 300.'}),
          422,
        ),
      ),
    );
    await expectLater(
      PcosApiService.predict(
        ageYrs: 25,
        weightKg: 1,
        heightCm: 160,
        cycleRegularity: 'Regular',
        cycleLengthDays: 28,
        prl: 20,
        vitD3: 30,
        prg: 0.5,
        rbs: 100,
        bpSystolic: 110,
        bpDiastolic: 70,
        follicleNoL: 5,
        follicleNoR: 5,
        avgFSizeL: 15,
        avgFSizeR: 15,
        endometrium: 8,
        weightGain: 'No',
        hairGrowth: 'No',
        skinDarkening: 'No',
        hairLoss: 'No',
        pimples: 'No',
        fastFood: 'No',
        regularExercise: 'Yes',
      ),
      throwsA(
        predicate((e) => '$e'.contains('Weight must be between 20 and 300.')),
      ),
    );
  });

  test('BUG-A14: old single-user data keeps its period history', () async {
    SharedPreferences.setMockInitialValues({
      'lastPeriodStart': daysAgo(10).millisecondsSinceEpoch,
      'periodStarts': jsonEncode([dayKey(daysAgo(40)), dayKey(daysAgo(10))]),
    });
    final p = await loadedProvider();
    await p.login(
      'First',
      userId: 'uid-first',
      token: 't',
      tokenExpiresAt: DateTime.now().add(const Duration(hours: 1)),
    );
    expect(p.periodStarts, hasLength(2));
  });

  test('BUG-A15: logging an older period keeps the current cycle', () async {
    final p = await loadedProvider();
    p.selectPeriodDate(daysAgo(10));
    p.selectPeriodDate(daysAgo(40));
    expect(p.cycleData.lastPeriodStart, daysAgo(10));
    expect(p.periodStarts, [daysAgo(40), daysAgo(10)]);
  });

  Future<void> pumpScreen(WidgetTester tester, Widget screen) async {
    tester.view.physicalSize = const Size(900, 6000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => CycleProvider()),
          ChangeNotifierProvider(create: (_) => LanguageProvider()),
        ],
        child: MaterialApp(home: Scaffold(body: screen)),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('BUG-A04: not "Fertile now" once ovulation has passed', (
    tester,
  ) async {
    // Day 17 of 28: three days after ovulation.
    SharedPreferences.setMockInitialValues({
      'lastPeriodStart': daysAgo(16).millisecondsSinceEpoch,
    });
    await pumpScreen(tester, const OvulationScreen());
    expect(find.text('Passed'), findsOneWidget);
    expect(find.text('Fertile now'), findsNothing);
  });

  testWidgets('BUG-A13: a malformed email is caught before sending', (
    tester,
  ) async {
    await pumpScreen(tester, const SignInScreen());
    await tester.enterText(find.byType(TextField).at(0), 'me@home');
    await tester.enterText(find.byType(TextField).at(1), 'secret123');
    await tester.tap(find.text('Log In').last);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Please enter a valid email address.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 40));
  });

  testWidgets('BUG-A02: results go away when the conditions change', (
    tester,
  ) async {
    final client = MockClient((r) async {
      if (r.url.path == '/conditions') {
        return http.Response(
          jsonEncode([
            {'id': 'test_one', 'label': 'Condition one'},
            {'id': 'test_two', 'label': 'Condition two'},
          ]),
          200,
        );
      }
      return http.Response(
        jsonEncode([
          {'method_label': 'Implants', 'category': 1},
        ]),
        200,
      );
    });
    await http.runWithClient(() async {
      await pumpScreen(tester, const ProtectionScreen(showLanding: false));
      await tester.tap(find.textContaining('My Plan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Eligibility tool'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Condition one'));
      await tester.pump();
      await tester.tap(find.text('Check my eligibility'));
      await tester.pumpAndSettle();
      expect(find.text('YOUR RESULTS'), findsOneWidget);

      await tester.tap(find.text('Condition two'));
      await tester.pumpAndSettle();
      expect(find.text('YOUR RESULTS'), findsNothing);
    }, () => client);
  });

  testWidgets('BUG-A16: an incomplete PCOS form says what to do', (
    tester,
  ) async {
    await pumpScreen(tester, const PcosScreen());
    await tester.tap(find.text('Detection'));
    await tester.pumpAndSettle();
    expect(find.textContaining("Skip what you don't know"), findsNothing);
    await tester.tap(find.text('Run PCOS Detection'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(
      find.text('Please fill in the fields marked in red first.'),
      findsOneWidget,
    );
    await tester.pumpAndSettle();
  });

  testWidgets('BUG-A17: View Calendar opens a calendar', (tester) async {
    SharedPreferences.setMockInitialValues({
      'lastPeriodStart': daysAgo(5).millisecondsSinceEpoch,
    });
    await pumpScreen(tester, const OvulationScreen());
    await tester.tap(find.text('View Calendar'));
    await tester.pumpAndSettle();
    expect(find.byType(MonthCalendar), findsOneWidget);
  });

  testWidgets('BUG-A18: the cycle +/- buttons have names', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpScreen(tester, const CycleDataScreen());
    expect(
      find.bySemanticsLabel('Increase: Average cycle length'),
      findsOneWidget,
    );
    handle.dispose();
  });

  test('BUG-A19: screens opening together share one download', () async {
    await signInAs('user-a');
    var downloads = 0;
    HealthProfileService.overrideHttpClient(
      MockClient((r) async {
        if (r.method == 'GET') downloads++;
        return http.Response(
          jsonEncode(HealthProfile.empty('user-a').toJson()),
          200,
        );
      }),
    );
    final service = HealthProfileService();
    await service.saveProfile(HealthProfile.empty('user-a'));
    await Future.wait([for (var i = 0; i < 3; i++) service.loadProfile()]);
    await settle();
    expect(downloads, 1);
  });

  testWidgets('BUG-A20: Home knows about a chat she had', (tester) async {
    HealthProfileService.overrideHttpClient(
      MockClient((_) async => http.Response('{}', 404)),
    );
    await tester.runAsync(() async {
      await signInAs('user-a');
      await HealthProfileService().saveProfile(
        HealthProfile.empty('user-a').copyWith(
          conversationLog: [
            ConversationEntry(
              timestamp: DateTime.now(),
              role: 'user',
              message: 'Hello',
            ),
          ],
        ),
      );
      await settle();
    });
    await pumpScreen(tester, const HomeScreen());
    expect(find.textContaining("Haven't met yet"), findsNothing);
    // No phase is named while no period date is known.
    expect(find.textContaining('follicular phase'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 1));
  });

  testWidgets('BUG-A21: the diary words a PCOS result like the result card', (
    tester,
  ) async {
    HealthProfileService.overrideHttpClient(
      MockClient((_) async => http.Response('{}', 404)),
    );
    await tester.runAsync(() async {
      await signInAs('user-a');
      await HealthProfileService().saveProfile(
        HealthProfile.empty('user-a').copyWith(
          pcosHistory: [
            PcosCheckResult(
              date: DateTime.now(),
              prediction: 'No PCOS Detected',
              pcosProbability: 0.377,
              modelUsed: 'm',
            ),
          ],
        ),
      );
      await settle();
    });
    await pumpScreen(tester, const HealthDiaryScreen());
    expect(find.textContaining('No PCOS Detected'), findsNothing);
    expect(
      find.text('PCOS Check — Uncertain — needs clinical review'),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 1));
  });

  test('BUG-A24: Home\'s mood question is fully in Urdu', () {
    for (final mood in ['sad', 'irritable', 'anxious']) {
      final urdu = translate(
        "Last time you mentioned feeling $mood -- how's that now?",
      );
      expect(urdu, isNot(matches(RegExp('[A-Za-z]'))), reason: mood);
    }
  });
}
