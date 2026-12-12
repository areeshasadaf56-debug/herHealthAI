import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wellness_saheli/providers/cycle_provider.dart';
import 'package:wellness_saheli/theme/app_theme.dart';
import 'package:wellness_saheli/widgets/month_calendar.dart';

/// The Home week strip used to overwrite the last period date on any
/// tap, future days included. Future days are now refused and past days
/// ask before changing anything.
void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  Future<CycleProvider> pump(WidgetTester tester) async {
    final cycle = CycleProvider();
    await tester.pumpWidget(
      ChangeNotifierProvider<CycleProvider>.value(
        value: cycle,
        child: MaterialApp(
          theme: buildAppTheme(),
          home: const Scaffold(body: MonthCalendar()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return cycle;
  }

  String label(DateTime d) => '${d.day}';

  testWidgets('a future day is refused and changes nothing', (tester) async {
    final cycle = await pump(tester);
    final before = cycle.cycleData.lastPeriodStart;
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    await tester.tap(find.text(label(tomorrow)).first);
    await tester.pumpAndSettle();
    expect(
      find.text("You can't log a period start in the future."),
      findsOneWidget,
    );
    expect(cycle.cycleData.lastPeriodStart, before);
  });

  testWidgets('a past day asks first; Cancel keeps the old date', (
    tester,
  ) async {
    final cycle = await pump(tester);
    final before = cycle.cycleData.lastPeriodStart;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    await tester.tap(find.text(label(today)).first);
    await tester.pumpAndSettle();
    expect(find.text('Log period start?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(cycle.cycleData.lastPeriodStart, before);

    await tester.tap(find.text(label(today)).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Log period'));
    await tester.pumpAndSettle();
    expect(cycle.cycleData.lastPeriodStart, today);
  });
}
