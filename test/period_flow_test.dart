import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:wellness_saheli/l10n/language_provider.dart';
import 'package:wellness_saheli/models/daily_log.dart';
import 'package:wellness_saheli/providers/cycle_provider.dart';
import 'package:wellness_saheli/services/period_flow.dart';
import 'package:wellness_saheli/theme/app_theme.dart';
import 'package:wellness_saheli/widgets/design_pack/cycle_widgets.dart';

void main() {
  group('periodFlows', () {
    test('groups flow days into periods, oldest first', () {
      final logs = {
        '2026-10-07': DailyLog(flowIntensity: 'Medium'),
        '2026-10-08': DailyLog(flowIntensity: 'Heavy'),
        '2026-10-10': DailyLog(flowIntensity: 'Light'), // 1-day gap: same
        '2026-11-04': DailyLog(flowIntensity: 'Heavy'),
        '2026-11-05': DailyLog(flowIntensity: 'Spotting'),
        '2026-11-20': DailyLog(mood: 'Happy'), // no flow: ignored
        '2026-12-02': DailyLog(flowIntensity: 'None'), // None: ignored
      };
      final p = periodFlows(logs);
      expect(p, hasLength(2));
      expect(p[0].start, DateTime(2026, 10, 7));
      expect(p[0].levels, [3, 4, 0, 2]);
      expect(p[0].heaviestDay, 2);
      expect(p[1].levels, [4, 1]);
      expect(p[1].heaviestDay, 1);
    });

    test('keeps only the most recent periods', () {
      final logs = {
        for (final m in [1, 2, 3, 4, 5])
          '2026-0$m-10': DailyLog(flowIntensity: 'Light'),
      };
      final p = periodFlows(logs, limit: 3);
      expect(p.map((e) => e.start.month), [3, 4, 5]);
    });

    test('empty when nothing is logged', () {
      expect(periodFlows({}), isEmpty);
    });

    test('15 loggable symptoms, no duplicates', () {
      expect(kCycleSymptoms.toSet(), hasLength(15));
    });
  });

  group('Cycle Tracker widgets', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      GoogleFonts.config.allowRuntimeFetching = false;
      LanguageProvider.urdu = false;
    });

    Future<CycleProvider> pump(WidgetTester tester, Widget child) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      final cycle = CycleProvider();
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: cycle),
            ChangeNotifierProvider(create: (_) => LanguageProvider()),
          ],
          child: MaterialApp(
            theme: buildAppTheme(),
            home: Scaffold(body: SingleChildScrollView(child: child)),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 2));
      return cycle;
    }

    testWidgets('tapping a symptom logs it for today and back off', (
      tester,
    ) async {
      final cycle = await pump(tester, const SymptomGrid());
      expect(find.byKey(const ValueKey('symptom-Insomnia')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('symptom-Insomnia')));
      await tester.pump(const Duration(milliseconds: 400));
      expect(cycle.getLogFor(DateTime.now()).symptoms, ['Insomnia']);
      expect(find.text('1 logged'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('symptom-Insomnia')));
      await tester.pump(const Duration(milliseconds: 400));
      expect(cycle.getLogFor(DateTime.now()).symptoms, isEmpty);
    });

    testWidgets('logging flow fills the Period Flow graph', (tester) async {
      final cycle = await pump(tester, const PeriodFlowCard());
      expect(
        find.text('Log your flow on period days to see your graph here.'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('flow-Heavy')));
      await tester.pump(const Duration(seconds: 1));
      expect(cycle.getLogFor(DateTime.now()).flowIntensity, 'Heavy');
      expect(
        find.text('Heaviest on day 1 • last period lasted 1 day'),
        findsOneWidget,
      );
    });
  });
}
