import 'package:flutter/material.dart' hide Text;
import '../l10n/app_text.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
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
      MaterialPageRoute(builder: (context) => destination),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(28),
              ),
              child: const Icon(
                Icons.favorite_rounded,
                color: Colors.white,
                size: 44,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Saheli',
              style: AppTextStyles.serif(size: 28, weight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              'Your wellness companion',
              style: AppTextStyles.sans(
                size: 13,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 36),
            SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
