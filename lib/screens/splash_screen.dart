import 'package:flutter/material.dart' hide Text;
import '../l10n/app_text.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../theme/botanical.dart';
import '../providers/cycle_provider.dart';
import 'sign_in_screen.dart';
import 'home_shell.dart';
import 'verify_email_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _navigateAfterDelay();
  }

  Future<void> _navigateAfterDelay() async {
    final cycle = context.read<CycleProvider>();
    final start = DateTime.now();

    // Wait until CycleProvider has actually finished reading the saved
    // login state from SharedPreferences. A fixed delay isn't reliable —
    // on a real phone (especially the first launch after install) that
    // read can take longer than the timer, so isLoggedIn was still at its
    // default (false) when we checked it, which bounced logged-in users
    // back to Sign In every time.
    while (!cycle.isLoaded) {
      await Future.delayed(const Duration(milliseconds: 50));
      if (!mounted) return;
    }

    // Keep a small minimum splash duration so it doesn't flash instantly
    // on fast devices.
    const minSplash = Duration(milliseconds: 900);
    final elapsed = DateTime.now().difference(start);
    if (elapsed < minSplash) {
      await Future.delayed(minSplash - elapsed);
    }

    if (!mounted) return;

    // Only skip Sign In when there is BOTH a logged-in flag and a usable,
    // unexpired token. A flag without a token (e.g. saved by an older
    // version, or after the token expired) would otherwise let you in and
    // then fail with "Please sign in to use AI Check-in."
    // An account created here but not yet verified (app closed on the
    // code screen) goes back to the code screen, not Sign In.
    final pendingEmail = cycle.emailNeedingVerification;
    final Widget destination = (cycle.isLoggedIn && cycle.hasValidSession)
        ? const HomeShell()
        : pendingEmail != null
        ? VerifyEmailScreen(email: pendingEmail)
        : const SignInScreen();

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        settings: destination is HomeShell
            ? const RouteSettings(name: HomeShell.routeName)
            : null,
        builder: (context) => destination,
      ),
    );
  }

  /// Minimal welcome: ivory, the gold lotus, the wordmark and tagline.
  /// It still moves on by itself once saved login state is read.
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.ivory,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const LotusMark(size: 64),
              const SizedBox(height: 22),
              Text(
                'Wellness Saheli',
                textAlign: TextAlign.center,
                style: AppTextStyles.display(size: 38, color: AppColors.plum),
              ),
              const SizedBox(height: 12),
              Text(
                'HEALTH  •  HARMONY  •  YOU',
                textAlign: TextAlign.center,
                style: AppTextStyles.label(
                  size: 11,
                  color: AppColors.textSecondary,
                ).copyWith(letterSpacing: 2.4),
              ),
              const SizedBox(height: 26),
              Container(width: 40, height: 1, color: AppColors.highlight),
              const SizedBox(height: 22),
              Text(
                'Your wellness companion ♡',
                textAlign: TextAlign.center,
                style: AppTextStyles.serifItalic(
                  size: 17,
                  weight: FontWeight.w500,
                  color: AppColors.dustyRose,
                ),
              ),
              const SizedBox(height: 40),
              const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(AppColors.rosePink),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
