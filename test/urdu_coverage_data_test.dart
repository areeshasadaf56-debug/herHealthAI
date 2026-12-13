import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wellness_saheli/screens/ai_checkin_screen.dart';
import 'package:wellness_saheli/screens/cycle_data_screen.dart';
import 'package:wellness_saheli/screens/health_diary_screen.dart';
import 'package:wellness_saheli/screens/home_screen.dart';
import 'package:wellness_saheli/screens/ovulation_screen.dart';
import 'package:wellness_saheli/screens/settings_screen.dart';
import 'package:wellness_saheli/services/health_profile_service.dart';
import 'package:wellness_saheli/models/health_profile.dart';
import 'package:wellness_saheli/screens/home_shell.dart';
import 'package:wellness_saheli/services/auth_session.dart';

import 'urdu_test_utils.dart';

void main() {
  // ---- Screens again with real data in them (period logged, diary
  // entries, past checks, chat history), so the text that only shows
  // up once you use the app is checked too.
  group('with data', () {
    setUp(() {
      final start = DateTime.now().subtract(const Duration(days: 9));
      final millis = DateTime(
        start.year,
        start.month,
        start.day,
      ).millisecondsSinceEpoch;
      // Flow logged on the last few days, so the Period Flow graph and
      // its summary line show up too.
      String key(int back) {
        final d = DateTime.now().subtract(Duration(days: back));
        return '${d.year}-${d.month.toString().padLeft(2, '0')}-'
            '${d.day.toString().padLeft(2, '0')}';
      }

      final logs = jsonEncode({
        key(9): {'isPeriodDay': true, 'flowIntensity': 'Medium'},
        key(8): {'flowIntensity': 'Heavy'},
        key(7): {'flowIntensity': 'Light', 'symptoms': []},
        key(0): {
          'symptoms': ['Cramps', 'Mood Swings'],
        },
      });
      setUpUrduTest({
        'dailyLogs': logs,
        'dailyLogs:u1': logs,
        'lastPeriodStart': millis,
        'lastPeriodStart:u1': millis,
        'cycleLength': 28,
        'periodDuration': 5,
        'userName': 'Ayesha',
      });
    });
    tearDown(() => HealthProfileService.overrideHttpClient(null));

    Future<void> seed(WidgetTester tester) async {
      await tester.runAsync(() async {
        await AuthSession.update(userId: 'u1', token: 'tok-u1');
        final svc = HealthProfileService();
        await svc.updateProfile(
          (p) => p.copyWith(
            diaryEntries: [
              DiaryEntry(
                date: DateTime.now(),
                mood: 'Happy',
                symptomTags: const ['Cramps', 'Bloating'],
                text: 'Felt good after a walk.',
              ),
              DiaryEntry(
                date: DateTime.now().subtract(const Duration(days: 2)),
                mood: 'Anxious',
                text: 'Long day.',
              ),
            ],
          ),
        );
        await svc.appendPcosResult(
          prediction: 'No PCOS Detected',
          pcosProbability: 0.22,
          modelUsed: 'LogisticRegression',
        );
        await svc.appendEligibilityCheck(
          conditions: const ['Smoking'],
          results: const [
            EligibilityResultEntry(methodLabel: 'Copper IUD', category: 1),
          ],
        );
        await svc.appendConversationEntry('user', 'Hi Saheli');
        await svc.appendConversationEntry('assistant', 'Hello! How are you?');
      });
    }

    final seeded = <String, Widget Function()>{
      'Home': () => const HomeScreen(),
      'Diary': () => const HealthDiaryScreen(),
      'Cycle tracker': () => const OvulationScreen(),
      'Cycle data': () => const CycleDataScreen(),
      'Saheli chat': () => const AiCheckinScreen(),
      'Settings': () => const SettingsScreen(),
      'App shell': () => const HomeShell(),
    };
    for (final entry in seeded.entries) {
      testWidgets('${entry.key} with data: no English left', (tester) async {
        await seed(tester);
        await pumpScreen(tester, entry.value());
        await settleFonts(tester);
        final left = englishLeft(visibleStrings(tester));
        expect(
          left,
          isEmpty,
          reason: '${entry.key} still shows English:\n${left.join('\n')}',
        );
        await settleFonts(tester);
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 2));
      });
    }
  });
}
