import 'package:flutter_test/flutter_test.dart';
import 'package:wellness_saheli/models/cycle_insights.dart';
import 'package:wellness_saheli/services/reminder_service.dart';

void main() {
  final noStreak = LoggingStreak.fromLogs({}, DateTime(2026, 12, 11));

  ReminderInputs inputs({
    DateTime? now,
    DateTime? start,
    int length = 28,
    LoggingStreak? streak,
    bool urdu = false,
  }) => ReminderInputs(
    now: now ?? DateTime(2026, 12, 11, 10),
    lastPeriodStart: start,
    cycleLength: length,
    ovulationDay: length ~/ 2,
    prediction: CyclePrediction.fromStarts([if (start != null) start]),
    streak: streak ?? noStreak,
    urdu: urdu,
  );

  PlannedReminder? byId(List<PlannedReminder> l, int id) {
    for (final r in l) {
      if (r.id == id) return r;
    }
    return null;
  }

  test('period heads-up fires at 9 AM two days before the due date', () {
    final plan = planReminders(
      const ReminderSettings(dailyLog: false),
      inputs(start: DateTime(2026, 12, 1)), // due Dec 29
    );
    final r = byId(plan, ReminderIds.periodHeadsUp)!;
    expect(r.when, DateTime(2026, 12, 27, 9));
    expect(r.title, contains('Period'));
  });

  test('heads-up rolls to the next cycle once this one has passed', () {
    final plan = planReminders(
      const ReminderSettings(dailyLog: false),
      inputs(start: DateTime(2026, 11, 15)), // due Dec 13, heads-up Dec 11 9AM
    );
    final r = byId(plan, ReminderIds.periodHeadsUp)!;
    expect(r.when, DateTime(2027, 1, 8, 9));
  });

  test('no period date: no cycle reminders', () {
    final plan = planReminders(
      const ReminderSettings(fertileHeadsUp: true),
      inputs(),
    );
    expect(byId(plan, ReminderIds.periodHeadsUp), isNull);
    expect(byId(plan, ReminderIds.fertileHeadsUp), isNull);
  });

  test('fertile heads-up the evening before the window opens', () {
    // 28-day cycle, ovulation day 14, window opens cycle day 9 = Dec 9,
    // already past on Dec 11, so the next cycle: Jan 6, heads-up Jan 5.
    final plan = planReminders(
      const ReminderSettings(dailyLog: false, fertileHeadsUp: true),
      inputs(start: DateTime(2026, 12, 1)),
    );
    final r = byId(plan, ReminderIds.fertileHeadsUp)!;
    expect(r.when, DateTime(2027, 1, 5, 19));
  });

  test('daily nudges skip today once she has logged', () {
    final logged = LoggingStreak(
      daysThisWeek: 1,
      week: const [false, false, false, false, false, false, true],
      currentRun: 1,
      loggedToday: true,
    );
    final plan = planReminders(
      const ReminderSettings(periodHeadsUp: false),
      inputs(streak: logged),
    );
    final daily = plan.where((r) => r.id >= ReminderIds.dailyLogFirst).toList();
    expect(daily.length, 6);
    expect(daily.first.when, DateTime(2026, 12, 12, 20));
  });

  test('daily nudge for today is kept when not logged yet', () {
    final plan = planReminders(
      const ReminderSettings(periodHeadsUp: false),
      inputs(),
    );
    final daily = plan.where((r) => r.id >= ReminderIds.dailyLogFirst).toList();
    expect(daily.length, 7);
    expect(daily.first.when, DateTime(2026, 12, 11, 20));
  });

  test('discreet mode hides cycle words', () {
    final plan = planReminders(
      const ReminderSettings(discreet: true, pill: true, fertileHeadsUp: true),
      inputs(start: DateTime(2026, 12, 1)),
    );
    for (final r in plan) {
      final text = '${r.title} ${r.body}'.toLowerCase();
      expect(text, isNot(contains('period')));
      expect(text, isNot(contains('pill')));
      expect(text, isNot(contains('fertile')));
    }
  });

  test('pill reminder repeats daily, tomorrow if the time has passed', () {
    final plan = planReminders(
      const ReminderSettings(
        dailyLog: false,
        periodHeadsUp: false,
        pill: true,
        pillHour: 8,
      ),
      inputs(),
    );
    final r = byId(plan, ReminderIds.pill)!;
    expect(r.daily, isTrue);
    expect(r.when, DateTime(2026, 12, 12, 8));
  });

  test('Urdu text when the app is in Urdu', () {
    final plan = planReminders(
      const ReminderSettings(),
      inputs(start: DateTime(2026, 12, 1), urdu: true),
    );
    final arabic = RegExp(r'[؀-ۿ]');
    for (final r in plan) {
      expect(arabic.hasMatch(r.body), isTrue, reason: r.body);
    }
  });
}
