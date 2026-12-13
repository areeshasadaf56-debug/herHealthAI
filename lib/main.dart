import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'l10n/language_fab.dart';
import 'l10n/language_provider.dart';
import 'screens/sign_in_screen.dart';
import 'screens/splash_screen.dart';
import 'services/app_lock.dart';
import 'services/health_profile_service.dart';
import 'services/reminder_service.dart';
import 'theme/app_theme.dart';
import 'providers/cycle_provider.dart';
import 'widgets/app_lock_screen.dart';

/// Lets the app lock overlay (which sits above the app's Navigator)
/// send her back to Sign In after "Forgot PIN?".
final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  // All faces the UI renders are bundled under assets/fonts (Fredoka +
  // Nunito, see pubspec). Never reach out to fonts.gstatic.com at
  // runtime: offline first paint, and a missing variant falls back to
  // the platform font instead of hanging on a download (task 5.5).
  GoogleFonts.config.allowRuntimeFetching = false;
  WidgetsFlutterBinding.ensureInitialized();
  // Read the app lock before the first frame, so nothing private can
  // flash on screen before the lock appears.
  try {
    await AppLock.instance.load();
  } catch (_) {
    // Storage unavailable: start unlocked rather than not at all.
  }
  runApp(const WellnessSaheliApp());
}

class WellnessSaheliApp extends StatelessWidget {
  const WellnessSaheliApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => CycleProvider()),
        ChangeNotifierProvider(create: (_) => LanguageProvider()),
      ],
      child: const _AppRoot(),
    );
  }
}

class _AppRoot extends StatefulWidget {
  const _AppRoot();

  @override
  State<_AppRoot> createState() => _AppRootState();
}

class _AppRootState extends State<_AppRoot> with WidgetsBindingObserver {
  CycleProvider? _cycle;
  LanguageProvider? _lang;
  Timer? _reminderDebounce;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ReminderService.instance.settings.addListener(_scheduleReminderSync);
    ReminderService.instance.loadSettings();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Reminders follow her data: a new log, a new period date or a
    // language switch re-plans them (debounced, so a burst of edits
    // schedules once).
    final cycle = context.read<CycleProvider>();
    final lang = context.read<LanguageProvider>();
    if (!identical(cycle, _cycle)) {
      _cycle?.removeListener(_scheduleReminderSync);
      _cycle = cycle..addListener(_scheduleReminderSync);
    }
    if (!identical(lang, _lang)) {
      _lang?.removeListener(_scheduleReminderSync);
      _lang = lang..addListener(_scheduleReminderSync);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cycle?.removeListener(_scheduleReminderSync);
    _lang?.removeListener(_scheduleReminderSync);
    ReminderService.instance.settings.removeListener(_scheduleReminderSync);
    _reminderDebounce?.cancel();
    super.dispose();
  }

  void _scheduleReminderSync() {
    if (!ReminderService.supported) return;
    _reminderDebounce?.cancel();
    _reminderDebounce = Timer(const Duration(seconds: 2), _syncReminders);
  }

  void _syncReminders() {
    final cycle = _cycle;
    if (cycle == null || !cycle.isLoaded) return;
    final signedIn = cycle.isLoggedIn;
    ReminderService.instance.sync(
      enabled: signedIn && cycle.remindersEnabled,
      inputs: ReminderInputs(
        now: DateTime.now(),
        lastPeriodStart: cycle.cycleData.lastPeriodStart,
        cycleLength: cycle.cycleLength,
        ovulationDay: cycle.ovulationDay,
        prediction: cycle.prediction,
        streak: cycle.streak,
        urdu: LanguageProvider.urdu,
      ),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // FR-79: a failed background profile push is retried on the next
    // save, load, AND app resume.
    if (state == AppLifecycleState.resumed) {
      HealthProfileService().retryPendingSync();
      // A new day may have started: re-plan today's check-in nudge.
      _scheduleReminderSync();
      AppLock.instance.onResumed();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      AppLock.instance.onBackgrounded();
    }
  }

  Future<void> _forgotPin(BuildContext context) async {
    final cycle = context.read<CycleProvider>();
    try {
      // Sign out first (keeping data on the phone), then send her to
      // Sign In, and only then drop the lock, so the app underneath is
      // never shown unlocked.
      await cycle.logout(removeData: false);
    } catch (e) {
      debugPrint('Forgot PIN: logout failed: $e');
    }
    appNavigatorKey.currentState?.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const SignInScreen()),
      (route) => false,
    );
    await AppLock.instance.disable();
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LanguageProvider>();
    return MaterialApp(
      title: 'Wellness Saheli',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      // 'ur' makes Flutter lay everything out right-to-left automatically
      // and translates built-in widgets (date pickers, OK/Cancel, etc.).
      locale: lang.locale,
      supportedLocales: const [Locale('en'), Locale('ur')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      navigatorKey: appNavigatorKey,
      builder: (context, child) => Stack(
        fit: StackFit.expand,
        children: [
          child ?? const SizedBox.shrink(),
          const LanguageFab(),
          ListenableBuilder(
            listenable: AppLock.instance,
            builder: (context, _) => AppLock.instance.locked
                ? Navigator(
                    // Its own navigator, so the lock screen's dialogs
                    // open above it rather than under it.
                    onGenerateRoute: (_) => MaterialPageRoute(
                      builder: (_) =>
                          AppLockScreen(onForgotPin: () => _forgotPin(context)),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
      home: const SplashScreen(),
    );
  }
}
