import 'package:flutter_test/flutter_test.dart';
import 'package:wellness_saheli/models/cycle_insights.dart';
import 'package:wellness_saheli/models/daily_log.dart';

void main() {
  group('CyclePrediction', () {
    test('no history: nothing learned, wide range', () {
      final p = CyclePrediction.fromStarts([DateTime(2026, 11, 1)]);
      expect(p.learnedLength, isNull);
      expect(p.cyclesUsed, 0);
      expect(p.isLearned, isFalse);
      expect(p.cyclesUntilLearned, 2);
      expect(p.rangeDays, 3);
    });

    test('one cycle is not enough to override her setting', () {
      final p = CyclePrediction.fromStarts([
        DateTime(2026, 10, 1),
        DateTime(2026, 10, 31),
      ]);
      expect(p.learnedLength, 30);
      expect(p.isLearned, isFalse);
      expect(p.cyclesUntilLearned, 1);
    });

    test('regular cycles: learned average and a tight range', () {
      final p = CyclePrediction.fromStarts([
        DateTime(2026, 8, 1),
        DateTime(2026, 8, 31), // 30
        DateTime(2026, 9, 30), // 30
        DateTime(2026, 10, 31), // 31
      ]);
      expect(p.isLearned, isTrue);
      expect(p.learnedLength, 30);
      expect(p.cyclesUsed, 3);
      expect(p.rangeDays, 1);
      expect(p.isIrregular, isFalse);
    });

    test('varying cycles are flagged irregular with a wider range', () {
      final p = CyclePrediction.fromStarts([
        DateTime(2026, 5, 1),
        DateTime(2026, 5, 27), // 26
        DateTime(2026, 7, 10), // 44
        DateTime(2026, 8, 8), // 29
      ]);
      expect(p.isIrregular, isTrue);
      expect(p.rangeDays, greaterThan(3));
      expect(p.rangeDays, lessThanOrEqualTo(7));
    });

    test('implausible gaps (missed or doubled logs) are ignored', () {
      final p = CyclePrediction.fromStarts([
        DateTime(2026, 1, 1),
        DateTime(2026, 1, 5), // 4: doubled log
        DateTime(2026, 2, 2), // 28
        DateTime(2026, 3, 2), // 28
        DateTime(2026, 9, 1), // 183: months not logged
      ]);
      expect(p.cyclesUsed, 2);
      expect(p.learnedLength, 28);
    });

    test('only the six most recent cycles count', () {
      final starts = <DateTime>[DateTime(2025, 1, 1)];
      // Eight 40-day cycles, then six 28-day cycles.
      for (var i = 0; i < 8; i++) {
        final l = starts.last;
        starts.add(DateTime(l.year, l.month, l.day + 40));
      }
      for (var i = 0; i < 6; i++) {
        final l = starts.last;
        starts.add(DateTime(l.year, l.month, l.day + 28));
      }
      final p = CyclePrediction.fromStarts(starts);
      expect(p.cyclesUsed, 6);
      expect(p.learnedLength, 28);
    });
  });

  group('LoggingStreak', () {
    final today = DateTime(2026, 12, 11, 15);
    String k(int daysAgo) =>
        LoggingStreak.keyFor(DateTime(2026, 12, 11 - daysAgo));

    test('empty logs', () {
      final s = LoggingStreak.fromLogs({}, today);
      expect(s.daysThisWeek, 0);
      expect(s.currentRun, 0);
      expect(s.loggedToday, isFalse);
      expect(s.week, List.filled(7, false));
    });

    test('a run still counts while today is not logged yet', () {
      final s = LoggingStreak.fromLogs({
        k(1): DailyLog(mood: '😊 Happy'),
        k(2): DailyLog(symptoms: ['Cramps']),
        k(3): DailyLog(isPeriodDay: true),
      }, today);
      expect(s.loggedToday, isFalse);
      expect(s.currentRun, 3);
      expect(s.daysThisWeek, 3);
    });

    test('a missed day ends the run but not the weekly count', () {
      final s = LoggingStreak.fromLogs({
        k(0): DailyLog(mood: '😊 Happy'),
        k(1): DailyLog(mood: '😊 Happy'),
        k(3): DailyLog(mood: '😊 Happy'),
        k(4): DailyLog(mood: '😊 Happy'),
        k(9): DailyLog(mood: '😊 Happy'),
      }, today);
      expect(s.loggedToday, isTrue);
      expect(s.currentRun, 2);
      expect(s.daysThisWeek, 4);
      expect(s.week, [false, false, true, true, false, true, true]);
    });

    test('empty log entries do not count', () {
      final s = LoggingStreak.fromLogs({k(0): DailyLog()}, today);
      expect(s.loggedToday, isFalse);
    });
  });
}
