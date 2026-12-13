import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wellness_saheli/l10n/language_provider.dart';
import 'package:wellness_saheli/models/cycle_data.dart';
import 'package:wellness_saheli/models/daily_log.dart';
import 'package:wellness_saheli/providers/cycle_provider.dart';
import 'package:wellness_saheli/services/insights_service.dart';
import 'package:wellness_saheli/services/pattern_insights.dart';
import 'package:wellness_saheli/theme/app_theme.dart';
import 'package:wellness_saheli/widgets/saheli_noticed_card.dart';

String k(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Three 28-day cycles; headaches logged 2-4 days before each period.
Map<String, DailyLog> logs() {
  final out = <String, DailyLog>{};
  for (final s in [
    DateTime(2026, 9, 5),
    DateTime(2026, 10, 3),
    DateTime(2026, 10, 31),
    DateTime(2026, 11, 28),
  ]) {
    for (var i = 0; i < 5; i++) {
      out[k(s.add(Duration(days: i)))] = DailyLog(
        isPeriodDay: true,
        flowIntensity: 'Medium',
      );
    }
    for (final b in [2, 3, 4]) {
      out[k(s.subtract(Duration(days: b)))] = DailyLog(
        symptoms: ['Headache'],
        mood: 'Irritable',
      );
    }
  }
  return out;
}

void main() {
  final now = DateTime(2026, 12, 12);

  test('finds a symptom that clusters before the period', () {
    final p = findPatterns(
      cycle: CycleData(lastPeriodStart: DateTime(2026, 11, 28)),
      logs: logs(),
      now: now,
    );
    expect(p.hasEnoughData, isTrue);
    final headache = p.patterns.firstWhere(
      (x) => x.title.startsWith('Headache'),
    );
    expect(headache.title, contains('before your period'));
    expect(headache.summaryLine, contains('Luteal'));
    expect(p.patterns.any((x) => x.title == 'Your cycle is steady'), isTrue);
    expect(p.summary['cycle_lengths'], [28, 28, 28]);
  });

  test('the summary carries counts and labels only', () {
    final p = findPatterns(cycle: CycleData(), logs: logs(), now: now);
    final json = jsonEncode(p.summary);
    expect(json, isNot(contains('diary')));
    expect(p.summary.keys, containsAll(['logged_days', 'patterns', 'moods']));
  });

  test('mood labels drop the emoji but keep plain names', () {
    expect(moodLabel('😠 Irritable'), 'Irritable');
    expect(moodLabel('Irritable'), 'Irritable');
    expect(moodLabel('Happy 😄'), 'Happy');
  });

  test('little data says so instead of guessing', () {
    final p = findPatterns(
      cycle: CycleData(),
      logs: {k(now): DailyLog(mood: 'Happy')},
      now: now,
    );
    expect(p.hasEnoughData, isFalse);
    expect(p.patterns, isEmpty);
  });

  group('card', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      FlutterSecureStorage.setMockInitialValues({
        'authToken': 't',
        'authUserId': 'u1',
        'authTokenExpiresAt':
            '${DateTime.now().add(const Duration(days: 1)).millisecondsSinceEpoch}',
      });
      GoogleFonts.config.allowRuntimeFetching = false;
    });
    tearDown(() => InsightsService.overrideHttpClient(null));

    Future<void> pump(WidgetTester tester) async {
      final cycle = CycleProvider();
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<CycleProvider>.value(value: cycle),
            ChangeNotifierProvider(create: (_) => LanguageProvider()),
          ],
          child: MaterialApp(
            theme: buildAppTheme(),
            home: const Scaffold(
              body: SingleChildScrollView(child: SaheliNoticedCard()),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('asks for more logs when there is little data', (tester) async {
      await pump(tester);
      expect(find.textContaining('of 5 so far'), findsOneWidget);
    });

    testWidgets('shows Saheli insights from the server', (tester) async {
      final cached = WeeklyInsights(
        headline: 'A calm month',
        items: const [WeeklyInsight('Sleep helps', 'You slept more.')],
        seeDoctor: true,
        seeDoctorReason: 'One cycle was 40 days.',
        createdAt: DateTime.now(),
        language: 'en',
      );
      SharedPreferences.setMockInitialValues({
        'weekly_insights_u1': jsonEncode(cached.toJson()),
      });
      InsightsService.overrideHttpClient(
        _FakeClient((_) => http.Response('{}', 500)),
      );
      await pump(tester);
      expect(find.text('A calm month'), findsOneWidget);
      expect(find.text('Sleep helps'), findsOneWidget);
      expect(find.text('Make a report for your doctor'), findsOneWidget);
    });
  });
}

class _FakeClient extends http.BaseClient {
  final http.Response Function(http.BaseRequest) handler;
  _FakeClient(this.handler);
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final r = handler(request);
    return http.StreamedResponse(
      Stream.value(utf8.encode(r.body)),
      r.statusCode,
    );
  }
}
