import 'package:flutter_test/flutter_test.dart';
import 'package:wellness_saheli/models/cycle_data.dart';
import 'package:wellness_saheli/models/daily_log.dart';
import 'package:wellness_saheli/services/cycle_report.dart';
import 'package:wellness_saheli/services/cycle_report_pdf.dart';

String k(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

Map<String, DailyLog> periodLogs(List<DateTime> starts, int len) => {
  for (final s in starts)
    for (var i = 0; i < len; i++)
      k(s.add(Duration(days: i))): DailyLog(
        isPeriodDay: true,
        flowIntensity: i == 0 ? 'Heavy' : 'Medium',
        symptoms: i == 0 ? ['Cramps'] : const [],
      ),
};

void main() {
  final now = DateTime(2026, 12, 12);

  test('groups period days into periods and measures cycles', () {
    final starts = [
      DateTime(2026, 9, 1),
      DateTime(2026, 9, 29),
      DateTime(2026, 10, 30),
      DateTime(2026, 11, 27),
    ];
    final data = buildCycleReportData(
      name: 'Ayesha',
      cycle: CycleData(lastPeriodStart: starts.last),
      logs: periodLogs(starts, 5),
      now: now,
    );
    expect(data.periods.map((p) => p.start), starts);
    expect(data.cycleLengths, [28, 31, 28]);
    expect(data.periods.last.cycleLength, isNull);
    expect(data.averagePeriodLength, 5);
    expect(data.topSymptoms.first.key, 'Cramps');
    expect(data.topSymptoms.first.value, 4);
    expect(data.flowDays['Heavy'], 4);
    expect(data.notes, contains('Heavy flow was logged on 4 days.'));
  });

  test('a single missed day does not split a period', () {
    final logs = {
      k(DateTime(2026, 11, 1)): DailyLog(isPeriodDay: true),
      k(DateTime(2026, 11, 3)): DailyLog(isPeriodDay: true),
    };
    final p = periodsFromLogs(logs);
    expect(p, hasLength(1));
    expect(p.first.days, 3);
  });

  test('the tracker start date counts when no days were tapped', () {
    final data = buildCycleReportData(
      name: '',
      cycle: CycleData(lastPeriodStart: DateTime(2026, 12, 1)),
      logs: const {},
      now: now,
    );
    expect(data.periods, hasLength(1));
    expect(data.periods.first.days, 5);
  });

  test('flags long and irregular cycles for discussion', () {
    final starts = [
      DateTime(2026, 7, 1),
      DateTime(2026, 8, 20),
      DateTime(2026, 9, 10),
    ];
    final data = buildCycleReportData(
      name: '',
      cycle: CycleData(),
      logs: periodLogs(starts, 4),
      now: now,
    );
    expect(data.notes.join(' '), contains('longer than 35 days'));
    expect(data.notes.join(' '), contains('varied by 29 days'));
    expect(data.notes.join(' '), contains('No period has been logged for'));
  });

  test('diary notes are left out unless she opts in', () {
    final data = buildCycleReportData(
      name: '',
      cycle: CycleData(),
      logs: const {},
      now: now,
    );
    expect(data.diaryNotes, isEmpty);
  });

  test('builds a PDF', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final data = buildCycleReportData(
      name: 'Ayesha',
      cycle: CycleData(lastPeriodStart: DateTime(2026, 11, 27)),
      logs: periodLogs([DateTime(2026, 10, 30), DateTime(2026, 11, 27)], 5),
      now: now,
    );
    final bytes = await buildCycleReportPdf(data);
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
  });
}
