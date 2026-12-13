import '../models/daily_log.dart';

/// Flow levels as logged ("None", "Spotting", "Light", "Medium",
/// "Heavy"), mapped to 0..4 for the Period Flow graph.
const List<String> kFlowLevels = [
  'None',
  'Spotting',
  'Light',
  'Medium',
  'Heavy',
];

int flowLevel(String? intensity) {
  if (intensity == null) return 0;
  final i = kFlowLevels.indexOf(intensity);
  return i < 0 ? 0 : i;
}

/// One period's flow, day by day from its first logged day.
class PeriodFlow {
  final DateTime start;

  /// Flow level (0..4) for day 1, day 2, ... of this period. A day
  /// inside the period with nothing logged is 0.
  final List<int> levels;

  const PeriodFlow(this.start, this.levels);

  int get length => levels.length;

  /// 1-based day of the heaviest flow (first one on ties).
  int get heaviestDay {
    var best = 0;
    for (var i = 1; i < levels.length; i++) {
      if (levels[i] > levels[best]) best = i;
    }
    return best + 1;
  }
}

/// Groups logged flow days into periods: days with flow that are at
/// most [maxGap] days apart belong to the same period. Returns the most
/// recent [limit] periods, oldest first.
///
/// [logs] is keyed like CycleProvider.dailyLogs ("yyyy-mm-dd"); keys
/// that don't parse are skipped.
List<PeriodFlow> periodFlows(
  Map<String, DailyLog> logs, {
  int limit = 3,
  int maxGap = 2,
}) {
  final days = <DateTime, int>{};
  logs.forEach((key, log) {
    final level = flowLevel(log.flowIntensity);
    if (level == 0) return;
    final d = DateTime.tryParse(key);
    if (d == null) return;
    days[DateTime(d.year, d.month, d.day)] = level;
  });
  if (days.isEmpty) return const [];

  final sorted = days.keys.toList()..sort();
  final periods = <PeriodFlow>[];
  var start = sorted.first;
  var levels = <int>[days[start]!];
  var prev = start;
  for (final d in sorted.skip(1)) {
    final gap = DateTime.utc(
      d.year,
      d.month,
      d.day,
    ).difference(DateTime.utc(prev.year, prev.month, prev.day)).inDays;
    if (gap > maxGap + 1) {
      periods.add(PeriodFlow(start, levels));
      start = d;
      levels = <int>[days[d]!];
    } else {
      for (var i = 1; i < gap; i++) {
        levels.add(0);
      }
      levels.add(days[d]!);
    }
    prev = d;
  }
  periods.add(PeriodFlow(start, levels));
  return periods.length <= limit
      ? periods
      : periods.sublist(periods.length - limit);
}

/// The 15 symptoms that can be logged from the Cycle Tracker (and the
/// Home symptom picker). Stored by these English names.
const List<String> kCycleSymptoms = [
  'Cramps',
  'Headache',
  'Bloating',
  'Fatigue',
  'Nausea',
  'Back Pain',
  'Breast Tenderness',
  'Acne',
  'Mood Swings',
  'Food Cravings',
  'Insomnia',
  'Dizziness',
  'Constipation',
  'Hot Flashes',
  'Anxiety',
];
