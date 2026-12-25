import 'dart:math';

import '../models/cycle_data.dart';
import '../models/daily_log.dart';
import '../models/health_profile.dart';
import '../utils/app_dates.dart';
import 'period_flow.dart';

/// One recorded period: its first day and how many days it lasted.
class ReportPeriod {
  final DateTime start;
  final int days;

  /// Days from this start to the next recorded start, or null for the
  /// most recent period (its cycle hasn't finished yet).
  final int? cycleLength;

  const ReportPeriod({
    required this.start,
    required this.days,
    this.cycleLength,
  });
}

/// Everything the doctor report shows, worked out from data the app
/// already keeps on the phone. Pure and synchronous so it's easy to test;
/// the PDF layout lives in cycle_report_pdf.dart.
class CycleReportData {
  final String name;
  final DateTime generatedOn;
  final DateTime from;
  final DateTime to;
  final int? ageYrs;
  final double? bmi;
  final int settingsCycleLength;
  final int settingsPeriodLength;
  final List<ReportPeriod> periods;
  final Map<String, int> flowDays;
  final List<MapEntry<String, int>> topSymptoms;
  final List<MapEntry<String, int>> moods;
  final int loggedDays;
  final String? currentContraception;
  final List<ContraceptionLogEntry> contraceptionChanges;
  final PcosCheckResult? latestPcosCheck;
  final int? stressLevel;
  final List<DiaryEntry> diaryNotes;

  const CycleReportData({
    required this.name,
    required this.generatedOn,
    required this.from,
    required this.to,
    required this.ageYrs,
    required this.bmi,
    required this.settingsCycleLength,
    required this.settingsPeriodLength,
    required this.periods,
    required this.flowDays,
    required this.topSymptoms,
    required this.moods,
    required this.loggedDays,
    required this.currentContraception,
    required this.contraceptionChanges,
    required this.latestPcosCheck,
    required this.stressLevel,
    required this.diaryNotes,
  });

  List<int> get cycleLengths => [
    for (final p in periods)
      if (p.cycleLength != null) p.cycleLength!,
  ];

  double? get averageCycleLength {
    final l = cycleLengths;
    if (l.isEmpty) return null;
    return l.reduce((a, b) => a + b) / l.length;
  }

  int? get shortestCycle => cycleLengths.isEmpty
      ? null
      : cycleLengths.reduce((a, b) => a < b ? a : b);

  int? get longestCycle => cycleLengths.isEmpty
      ? null
      : cycleLengths.reduce((a, b) => a > b ? a : b);

  double? get averagePeriodLength {
    if (periods.isEmpty) return null;
    return periods.map((p) => p.days).reduce((a, b) => a + b) / periods.length;
  }

  /// Plain-language points a clinician may want to look at. These follow
  /// common guidance (cycles 21-35 days, periods up to 7 days, cycle-to-
  /// cycle change under about 7-9 days). They are prompts for a
  /// conversation, not a diagnosis.
  List<String> get notes {
    final out = <String>[];
    final lengths = cycleLengths;
    final short = lengths.where((l) => l < 21).length;
    final long = lengths.where((l) => l > 35).length;
    if (short > 0) {
      out.add(
        '$short cycle${short == 1 ? ' was' : 's were'} shorter than 21 days.',
      );
    }
    if (long > 0) {
      out.add(
        '$long cycle${long == 1 ? ' was' : 's were'} longer than 35 days.',
      );
    }
    if (lengths.length >= 2 && longestCycle! - shortestCycle! > 9) {
      out.add(
        'Cycle length varied by ${longestCycle! - shortestCycle!} days '
        '(from $shortestCycle to $longestCycle).',
      );
    }
    final longPeriods = periods.where((p) => p.days > 7).length;
    if (longPeriods > 0) {
      out.add(
        '$longPeriods period${longPeriods == 1 ? '' : 's'} lasted more than '
        '7 days.',
      );
    }
    final heavy = flowDays['Heavy'] ?? 0;
    if (heavy >= 3) {
      out.add('Heavy flow was logged on $heavy days.');
    }
    if (periods.isNotEmpty) {
      final sinceLast = daysBetween(periods.last.start, to);
      if (sinceLast > 60) {
        out.add('No period has been logged for $sinceLast days.');
      }
    }
    return out;
  }
}

/// Every period on record: the [periodStarts] and [lastPeriodStart] kept
/// by the tracker, plus the period days in the daily [logs]. Days at most
/// one day apart count as the same period, so one missed log doesn't
/// split it in two.
///
/// Days with flow logged extend a period that has a start. When only the
/// first day is known, [defaultPeriodLength] stands in for the length.
List<ReportPeriod> periodsFromLogs(
  Map<String, DailyLog> logs, {
  List<DateTime> periodStarts = const [],
  DateTime? lastPeriodStart,
  int defaultPeriodLength = 5,
}) {
  final marked = {
    for (final d in periodStarts) dateOnly(d),
    if (lastPeriodStart != null) dateOnly(lastPeriodStart),
  };
  final days = {...marked};
  logs.forEach((key, log) {
    final d = DateTime.tryParse(key);
    if (d == null) return;
    if (log.isPeriodDay) marked.add(dateOnly(d));
    if (log.isPeriodDay || flowLevel(log.flowIntensity) >= flowLevel('Light')) {
      days.add(dateOnly(d));
    }
  });

  final runs = <List<DateTime>>[];
  for (final d in days.toList()..sort()) {
    if (runs.isNotEmpty && daysBetween(runs.last.last, d) <= 2) {
      runs.last.add(d);
    } else {
      runs.add([d]);
    }
  }

  final starts = <DateTime, int>{};
  for (final run in runs) {
    final first = run.where(marked.contains).firstOrNull;
    if (first == null) continue; // flow without a logged period
    final length = daysBetween(first, run.last) + 1;
    starts[first] = length == 1 ? defaultPeriodLength : length;
  }

  final startList = starts.keys.toList()..sort();
  return [
    for (var i = 0; i < startList.length; i++)
      ReportPeriod(
        start: startList[i],
        days: starts[startList[i]]!,
        cycleLength: i + 1 < startList.length
            ? daysBetween(startList[i], startList[i + 1])
            : null,
      ),
  ];
}

CycleReportData buildCycleReportData({
  required String name,
  required CycleData cycle,
  required Map<String, DailyLog> logs,
  List<DateTime> periodStarts = const [],
  HealthProfile? profile,
  int months = 6,
  bool includeDiary = false,
  DateTime? now,
}) {
  final today = now ?? DateTime.now();
  final to = DateTime(today.year, today.month, today.day);
  // Day 0 of the next month is the last day of this one: six months before
  // 31 August is 28 February, not 3 March.
  final lastDay = DateTime(to.year, to.month - months + 1, 0);
  final from = DateTime(lastDay.year, lastDay.month, min(to.day, lastDay.day));

  bool inRange(DateTime d) =>
      daysBetween(from, d) >= 0 && daysBetween(d, to) >= 0;

  final allPeriods = periodsFromLogs(
    logs,
    periodStarts: periodStarts,
    lastPeriodStart: cycle.lastPeriodStart,
    defaultPeriodLength: cycle.periodDuration,
  );
  final periods = allPeriods.where((p) => inRange(p.start)).toList();

  final flow = <String, int>{};
  final symptoms = <String, int>{};
  final moods = <String, int>{};
  var logged = 0;
  logs.forEach((key, log) {
    final d = DateTime.tryParse(key);
    if (d == null || !inRange(d)) return;
    var any = false;
    final f = log.flowIntensity;
    if (f != null && f.isNotEmpty && f != 'None') {
      flow[f] = (flow[f] ?? 0) + 1;
      any = true;
    }
    for (final s in log.symptoms) {
      symptoms[s] = (symptoms[s] ?? 0) + 1;
      any = true;
    }
    final m = log.mood;
    if (m != null && m.isNotEmpty) {
      moods[m] = (moods[m] ?? 0) + 1;
      any = true;
    }
    if (any || log.isPeriodDay) logged++;
  });

  // Diary symptom tags count too: many people log there instead.
  final diary = profile?.diaryEntries ?? const <DiaryEntry>[];
  for (final e in diary) {
    if (!inRange(e.date)) continue;
    for (final s in e.symptomTags) {
      symptoms[s] = (symptoms[s] ?? 0) + 1;
    }
  }

  List<MapEntry<String, int>> ranked(Map<String, int> m) =>
      m.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

  final demo = profile?.demographics;
  double? bmi;
  if (demo?.weightKg != null && demo?.heightCm != null && demo!.heightCm! > 0) {
    final h = demo.heightCm! / 100;
    bmi = demo.weightKg! / (h * h);
  }

  final repro = profile?.reproductiveHistory;
  final pcos = [...?profile?.pcosHistory]
    ..sort((a, b) => a.date.compareTo(b.date));

  return CycleReportData(
    name: name,
    generatedOn: today,
    from: from,
    to: to,
    ageYrs: demo?.ageYrs,
    bmi: bmi,
    settingsCycleLength: cycle.cycleLength,
    settingsPeriodLength: cycle.periodDuration,
    periods: periods,
    flowDays: flow,
    topSymptoms: ranked(symptoms).take(8).toList(),
    moods: ranked(moods),
    loggedDays: logged,
    currentContraception: repro?.currentContraceptionMethod,
    contraceptionChanges: [
      for (final c in repro?.contraceptionHistory ?? <ContraceptionLogEntry>[])
        if (inRange(c.date)) c,
    ],
    latestPcosCheck: pcos.isEmpty ? null : pcos.last,
    stressLevel: profile?.mentalHealth.selfReportedStressLevel,
    diaryNotes: includeDiary
        ? ([
            for (final e in diary)
              if (inRange(e.date) && e.text.trim().isNotEmpty) e,
          ]..sort((a, b) => b.date.compareTo(a.date)))
        : const [],
  );
}
