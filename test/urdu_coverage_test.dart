import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wellness_saheli/screens/about_screen.dart';
import 'package:wellness_saheli/screens/ai_checkin_screen.dart';
import 'package:wellness_saheli/screens/cycle_data_screen.dart';
import 'package:wellness_saheli/screens/data_privacy_screen.dart';
import 'package:wellness_saheli/screens/endo_screen.dart';
import 'package:wellness_saheli/screens/forgot_password_screen.dart';
import 'package:wellness_saheli/screens/health_diary_screen.dart';
import 'package:wellness_saheli/screens/home_screen.dart';
import 'package:wellness_saheli/screens/learn_screen.dart';
import 'package:wellness_saheli/screens/ovulation_screen.dart';
import 'package:wellness_saheli/screens/ovulation_detail_screen.dart';
import 'package:wellness_saheli/screens/splash_screen.dart';
import 'package:wellness_saheli/screens/pcos_screen.dart';
import 'package:wellness_saheli/screens/profile_edit_screen.dart';
import 'package:wellness_saheli/screens/protection_screen.dart';
import 'package:wellness_saheli/screens/settings_screen.dart';
import 'package:wellness_saheli/screens/settings_pages.dart';
import 'package:wellness_saheli/screens/premium_screen.dart';
import 'package:wellness_saheli/widgets/premium_lock.dart';
import 'package:wellness_saheli/services/mascot_moments.dart';
import 'package:wellness_saheli/widgets/mascot/mascot_moment_card.dart';
import 'package:wellness_saheli/widgets/settings_extras.dart';
import 'package:wellness_saheli/screens/sign_in_screen.dart';
import 'package:wellness_saheli/screens/sign_up_screen.dart';
import 'package:wellness_saheli/screens/terms_screen.dart';
import 'package:wellness_saheli/screens/verify_email_screen.dart';
import 'package:wellness_saheli/services/health_profile_service.dart';
import 'package:wellness_saheli/models/health_profile.dart';
import 'package:wellness_saheli/widgets/diary_entry_dialog.dart';
import 'package:wellness_saheli/widgets/support_resources_dialog.dart';
import 'package:wellness_saheli/widgets/wellness_check_in_dialog.dart';

import 'urdu_test_utils.dart';

void main() {
  setUp(setUpUrduTest);
  tearDown(() => HealthProfileService.overrideHttpClient(null));

  final screens = <String, Widget Function()>{
    'Home': () => const HomeScreen(),
    'Learn': () => const LearnScreen(),
    'Saheli chat': () => const AiCheckinScreen(),
    'Diary': () => const HealthDiaryScreen(),
    'Settings': () => const SettingsScreen(),
    'App settings': () => const AppSettingsScreen(),
    'Hide content': () => const HideContentScreen(),
    'Reminders': () => const RemindersScreen(),
    'Help': () => const HelpScreen(),
    'Premium': () => const PremiumScreen(),
    'Gift Premium': () => const PremiumScreen(gift: true),
    'Premium lock card': () => const PremiumLockCard(
      title: 'The doctor report is a Premium feature',
      message:
          'Preview what your doctor will see above for free. '
          'Creating and sharing the PDF comes with Premium.',
    ),
    'Cycle tracker': () => const OvulationScreen(),
    'Cycle data': () => const CycleDataScreen(),
    'Protection': () => const ProtectionScreen(),
    'Protection options': () => const ProtectionScreen(showLanding: false),
    'Ovulation': () => const OvulationDetailScreen(),
    'Welcome': () => const SplashScreen(),
    'PCOS': () => const PcosScreen(),
    'Endometriosis': () => const EndoScreen(),
    'Edit profile': () => const ProfileEditScreen(),
    'Data & privacy': () => const DataPrivacyScreen(),
    'About': () => const AboutScreen(),
    'Terms': () => const TermsScreen(),
    'Sign in': () => const SignInScreen(),
    'Sign up': () => const SignUpScreen(),
    'Forgot password': () => const ForgotPasswordScreen(),
    'Verify email': () => const VerifyEmailScreen(email: 'a@b.co'),
  };

  for (final entry in screens.entries) {
    testWidgets('${entry.key}: no English left in Urdu mode', (tester) async {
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

  // ---- Dialogs and sheets.
  final dialogs = <String, Future<void> Function(BuildContext)>{
    'Diary entry dialog': (c) => showDiaryEntryDialog(c, onSaved: () {}),
    'Support resources dialog': showSupportResourcesDialog,
    'Wellness check-in dialog': (c) => showWellnessCheckInDialog(
      c,
      current: HealthProfile.empty('u1'),
      onSaved: () {},
    ),
    'Refer a friend sheet': showReferFriendSheet,
    for (final m in [
      MascotMoment.dailyCheckIn(DateTime(2026, 1, 5)),
      MascotMoment.periodSoon(1, DateTime(2026, 1, 6)),
      MascotMoment.periodSoon(3, DateTime(2026, 1, 8)),
      MascotMoment.periodDue(DateTime(2026, 1, 5)),
      MascotMoment.periodStarted(DateTime(2026, 1, 5)),
      MascotMoment.streak(7, DateTime(2026, 1, 1)),
      MascotMoment.firstDiaryEntry(),
      MascotMoment.signUpFinished(name: 'Ayesha'),
      MascotMoment.signUpFinished(),
      MascotMoment.weeklyInsights(DateTime(2026, 1, 5)),
    ])
      'Kali card ${m.key}': (c) => showMascotMomentCard(c, m, animate: false),
  };
  for (final entry in dialogs.entries) {
    testWidgets('${entry.key}: no English left', (tester) async {
      await pumpScreen(
        tester,
        Builder(
          builder: (c) => Center(
            child: TextButton(
              key: const ValueKey('open'),
              onPressed: () => entry.value(c),
              child: const SizedBox(width: 40, height: 40),
            ),
          ),
        ),
      );
      await tester.tap(find.byKey(const ValueKey('open')));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      await settleFonts(tester);
      final left = englishLeft(visibleStrings(tester));
      expect(
        left,
        isEmpty,
        reason: '${entry.key} still shows English:\n${left.join('\n')}',
      );
    });
  }
}
