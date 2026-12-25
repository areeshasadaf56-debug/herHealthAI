import '../models/cycle_data.dart';
import '../models/daily_log.dart';
import '../utils/app_dates.dart';
import 'cycle_report.dart';

/// A pattern the app found in her own logs, worked out on the phone.
class LocalPattern {
  final String title;
  final String body;

  /// The short machine-readable line sent to the server, e.g.
  /// "Headache: 5 of 6 logs in the Luteal phase".
  final String summaryLine;

  const LocalPattern({
    required this.title,
    required this.body,
    required this.summaryLine,
  });
}

/// What the weekly insights card works from: local patterns (always
/// shown if the AI can't be reached) plus the compact summary sent to
/// POST /insights. No diary text or name ever goes in here.
class PatternSummary {
  final int loggedDays;
  final List<LocalPattern> patterns;
  final Map<String, dynamic> summary;

  const PatternSummary({
    required this.loggedDays,
    required this.patterns,
    required this.summary,
  });

  /// Enough logs to say anything useful.
  bool get hasEnoughData => loggedDays >= 5;
}

/// "😠 Irritable" -> "Irritable". Moods are saved with their emoji;
/// older or AI-set ones may not have one, so only drop tokens without a
/// letter in them.
String moodLabel(String mood) {
  final words = mood
      .split(RegExp(r'\s+'))
      .where((w) => RegExp(r'[A-Za-z\u0600-\u06FF]').hasMatch(w))
      .toList();
  return words.isEmpty ? mood.trim() : words.join(' ');
}

const _phaseWords = {
  'Menstrual': 'during your period',
  'Follicular': 'in the days after your period',
  'Ovulation': 'around ovulation',
  'Luteal': 'in the week or so before your period',
};

PatternSummary findPatterns({
  required CycleData cycle,
  required Map<String, DailyLog> logs,
  List<DateTime> periodStarts = const [],
  int days = 90,
  DateTime? now,
}) {
  final today = now ?? DateTime.now();
  final to = DateTime(today.year, today.month, today.day);
  final from = DateTime(to.year, to.month, to.day - days);

  final periods = periodsFromLogs(
    logs,
    periodStarts: periodStarts,
    lastPeriodStart: cycle.lastPeriodStart,
    defaultPeriodLength: cycle.periodDuration,
  );
  final starts = periods.map((p) => p.start).toList();

  /// Phase of [d] measured from the latest period start on or before it.
  String? phaseOf(DateTime d) {
    DateTime? start;
    for (final s in starts) {
      if (daysBetween(s, d) >= 0) start = s;
    }
    if (start == null) return null;
    final day = daysBetween(start, d) + 1;
    if (day > cycle.cycleLength + 10) return null; // gap in logging
    return cycle.getPhaseOn(day);
  }

  final symptomPhases = <String, Map<String, int>>{};
  final symptomTotals = <String, int>{};
  final moodPhases = <String, Map<String, int>>{};
  final moods = <String, int>{};
  final flow = <String, int>{};
  var logged = 0;

  logs.forEach((key, log) {
    final d = DateTime.tryParse(key);
    if (d == null || daysBetween(from, d) < 0 || daysBetween(d, to) < 0) {
      return;
    }
    final hasAny =
        log.symptoms.isNotEmpty ||
        log.mood != null ||
        (log.flowIntensity != null && log.flowIntensity != 'None');
    if (!hasAny && !log.isPeriodDay) return;
    logged++;
    final phase = phaseOf(d);
    for (final s in log.symptoms) {
      symptomTotals[s] = (symptomTotals[s] ?? 0) + 1;
      if (phase != null) {
        final m = symptomPhases.putIfAbsent(s, () => {});
        m[phase] = (m[phase] ?? 0) + 1;
      }
    }
    final rawMood = log.mood;
    final mood = rawMood == null ? null : moodLabel(rawMood);
    if (mood != null && mood.isNotEmpty) {
      moods[mood] = (moods[mood] ?? 0) + 1;
      if (phase != null) {
        final m = moodPhases.putIfAbsent(mood, () => {});
        m[phase] = (m[phase] ?? 0) + 1;
      }
    }
    final f = log.flowIntensity;
    if (f != null && f.isNotEmpty && f != 'None') flow[f] = (flow[f] ?? 0) + 1;
  });

  final patterns = <LocalPattern>[];

  // A symptom or mood that mostly shows up in one phase.
  void clusters(Map<String, Map<String, int>> byPhase, {required bool mood}) {
    final entries = byPhase.entries.toList()
      ..sort(
        (a, b) => b.value.values
            .fold<int>(0, (x, y) => x + y)
            .compareTo(a.value.values.fold<int>(0, (x, y) => x + y)),
      );
    for (final e in entries) {
      final total = e.value.values.fold<int>(0, (a, b) => a + b);
      if (total < 3) continue;
      final top = e.value.entries.reduce((a, b) => a.value >= b.value ? a : b);
      if (top.value / total < 0.6) continue;
      final name = e.key;
      final when = _phaseWords[top.key] ?? 'in the ${top.key} phase';
      patterns.add(
        LocalPattern(
          title: mood ? 'Feeling $name $when' : '$name $when',
          body:
              '${top.value} of your $total ${mood ? '"$name" days' : '$name logs'} '
              'were $when.',
          summaryLine:
              '${mood ? 'Mood ' : ''}$name: ${top.value} of $total logs in '
              'the ${top.key} phase',
        ),
      );
      if (patterns.length >= 4) return;
    }
  }

  clusters(symptomPhases, mood: false);
  clusters(moodPhases, mood: true);

  final inRangePeriods = periods
      .where((p) => daysBetween(from, p.start) >= 0)
      .toList();
  final cycleLengths = [
    for (final p in periods)
      if (p.cycleLength != null && daysBetween(from, p.start) >= -40)
        p.cycleLength!,
  ];
  if (cycleLengths.length >= 2) {
    final lo = cycleLengths.reduce((a, b) => a < b ? a : b);
    final hi = cycleLengths.reduce((a, b) => a > b ? a : b);
    patterns.add(
      LocalPattern(
        title: hi - lo <= 7
            ? 'Your cycle is steady'
            : 'Your cycle length varies',
        body: hi - lo <= 7
            ? 'Your last ${cycleLengths.length} cycles were $lo to $hi days, '
                  'which is a regular pattern.'
            : 'Your last ${cycleLengths.length} cycles ranged from $lo to $hi '
                  'days.',
        summaryLine: 'Cycle lengths: ${cycleLengths.join(', ')} days',
      ),
    );
  }

  final day = cycle.getCurrentCycleDayOn(to);
  return PatternSummary(
    loggedDays: logged,
    patterns: patterns,
    summary: {
      'days_covered': days,
      'logged_days': logged,
      'cycle_lengths': cycleLengths,
      'period_lengths': [for (final p in inRangePeriods) p.days],
      'current_cycle_day': ?day,
      'current_phase': ?(day == null ? null : cycle.getPhaseOn(day)),
      'patterns': [for (final p in patterns) p.summaryLine],
      'top_symptoms': Map.fromEntries(
        (symptomTotals.entries.toList()
              ..sort((a, b) => b.value.compareTo(a.value)))
            .take(6),
      ),
      'moods': moods,
      'flow': flow,
    },
  );
}
