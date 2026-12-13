import 'dart:math' as math;

import '../utils/app_dates.dart';
import 'daily_log.dart';

/// What the app has learned about the user's cycle from the period
/// starts she has logged. Pure data, no Flutter, so it is unit-tested
/// directly (test/cycle_insights_test.dart).
class CyclePrediction {
  /// Average gap between her logged period starts, in days. Null until
  /// at least one full cycle (two starts) is logged.
  final int? learnedLength;

  /// How many full cycles the average is based on (0 = none yet).
  final int cyclesUsed;

  /// +/- days around the predicted start: wide with little data,
  /// narrowing as she logs more cycles.
  final int rangeDays;

  /// True when her logged cycles vary by more than a week, or any of
  /// them ran longer than 35 days. Shown as a gentle "worth a check"
  /// note, never as a diagnosis.
  final bool isIrregular;

  const CyclePrediction({
    required this.learnedLength,
    required this.cyclesUsed,
    required this.rangeDays,
    required this.isIrregular,
  });

  /// Cycles the app needs before it replaces the typed-in cycle length
  /// with the learned one. One odd cycle should not override her own
  /// setting.
  static const int cyclesToLearn = 2;

  /// Only the most recent cycles count, so a change in her body shows
  /// up within a few months.
  static const int maxCyclesUsed = 6;

  /// Gaps outside this window are almost always a missed or doubled
  /// log, not a real cycle, so they are left out of the average.
  static const int minPlausibleGap = 15;
  static const int maxPlausibleGap = 90;

  bool get isLearned => learnedLength != null && cyclesUsed >= cyclesToLearn;

  /// Cycles still to log before predictions switch to learned mode.
  int get cyclesUntilLearned => math.max(0, cyclesToLearn - cyclesUsed);

  static CyclePrediction fromStarts(List<DateTime> starts) {
    final sorted = starts.map(dateOnly).toSet().toList()..sort();
    final gaps = <int>[];
    for (var i = 1; i < sorted.length; i++) {
      final gap = daysBetween(sorted[i - 1], sorted[i]);
      if (gap >= minPlausibleGap && gap <= maxPlausibleGap) gaps.add(gap);
    }
    final recent = gaps.length > maxCyclesUsed
        ? gaps.sublist(gaps.length - maxCyclesUsed)
        : gaps;

    if (recent.isEmpty) {
      return const CyclePrediction(
        learnedLength: null,
        cyclesUsed: 0,
        rangeDays: 3,
        isIrregular: false,
      );
    }

    final mean = recent.reduce((a, b) => a + b) / recent.length;
    final variance =
        recent.map((g) => (g - mean) * (g - mean)).reduce((a, b) => a + b) /
        recent.length;
    final sd = math.sqrt(variance);
    final spread = recent.reduce(math.max) - recent.reduce(math.min);

    // Range: start at +/-3 days; once two or more cycles are known use
    // her own variation, never tighter than +/-1 or looser than +/-7.
    final range = recent.length < cyclesToLearn
        ? 3
        : sd.round().clamp(1, 7).toInt();

    return CyclePrediction(
      learnedLength: mean.round(),
      cyclesUsed: recent.length,
      rangeDays: range,
      isIrregular:
          recent.length >= cyclesToLearn &&
          (spread > 7 || recent.any((g) => g > 35)),
    );
  }
}

/// A gentle logging streak: "5 of the last 7 days" instead of a run
/// that resets to zero the first day she misses.
class LoggingStreak {
  /// Days with something logged in the 7 days ending today.
  final int daysThisWeek;

  /// Which of the last 7 days have a log, oldest first (index 6 = today).
  final List<bool> week;

  /// Consecutive logged days ending today, or ending yesterday when
  /// today simply hasn't been logged yet (the evening is still ahead).
  final int currentRun;

  final bool loggedToday;

  const LoggingStreak({
    required this.daysThisWeek,
    required this.week,
    required this.currentRun,
    required this.loggedToday,
  });

  static bool hasContent(DailyLog log) =>
      log.isPeriodDay ||
      (log.mood != null && log.mood!.isNotEmpty) ||
      log.symptoms.isNotEmpty ||
      (log.flowIntensity != null && log.flowIntensity!.isNotEmpty);

  static String keyFor(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static LoggingStreak fromLogs(Map<String, DailyLog> logs, DateTime today) {
    bool logged(DateTime d) {
      final log = logs[keyFor(d)];
      return log != null && hasContent(log);
    }

    final t = dateOnly(today);
    // Calendar-day arithmetic (no Duration) so DST never skips a day.
    DateTime back(int n) => DateTime(t.year, t.month, t.day - n);

    final week = [for (var i = 6; i >= 0; i--) logged(back(i))];
    final loggedToday = week.last;

    var run = 0;
    var n = loggedToday ? 0 : 1;
    while (n < 3660 && logged(back(n))) {
      run++;
      n++;
    }

    return LoggingStreak(
      daysThisWeek: week.where((b) => b).length,
      week: week,
      currentRun: run,
      loggedToday: loggedToday,
    );
  }
}
