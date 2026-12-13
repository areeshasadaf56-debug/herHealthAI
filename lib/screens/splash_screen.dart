import 'package:flutter/material.dart' hide Text;
import '../l10n/app_text.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../theme/botanical.dart';
import '../widgets/design_pack/playful.dart';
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

    // Signed-in people go straight in. Everyone else sees the welcome
    // and taps Get Started.
    if (destination is HomeShell || destination is VerifyEmailScreen) {
      _go(destination);
    } else {
      setState(() => _next = destination);
    }
  }

  /// Where Get Started leads (Sign In); null until saved state is read.
  Widget? _next;

  void _go(Widget destination) {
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

  /// The welcome from the enhanced mockup: soft leaf sprigs in the
  /// corners, the plum lotus, a big two-line wordmark, the tagline with a
  /// heart divider, and a solid plum Get Started pill. Everything is drawn
  /// in code (no bitmap) so it stays sharp on every screen density.
  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Scaffold(
      backgroundColor: AppColors.ivory,
      body: BotanicalBackground(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: box.maxHeight),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 460),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(32, 48, 32, 40),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          SizedBox(height: box.maxHeight * 0.12),
                          const PopIn(
                            child: _Floating(
                              child: LotusMark(size: 96, color: AppColors.plum),
                            ),
                          ),
                          const SizedBox(height: 22),
                          PopIn(
                            index: 1,
                            child: Text(
                              'Wellness\nSaheli',
                              textAlign: TextAlign.center,
                              style: AppTextStyles.display(
                                size: 52,
                                color: AppColors.plumDeep,
                              ).copyWith(height: 1.08),
                            ),
                          ),
                          const SizedBox(height: 16),
                          PopIn(
                            index: 2,
                            child: Text(
                              'Your Health. Our Care.',
                              textAlign: TextAlign.center,
                              style: AppTextStyles.sans(
                                size: 17,
                                weight: FontWeight.w500,
                                color: AppColors.plumDeep,
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          const PopIn(index: 3, child: _HeartDivider()),
                          SizedBox(height: box.maxHeight * 0.16),
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 300),
                            child: _next == null
                                ? const SizedBox(
                                    key: ValueKey('wait'),
                                    height: 58,
                                    child: Center(
                                      child: SizedBox(
                                        width: 22,
                                        height: 22,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          valueColor:
                                              AlwaysStoppedAnimation<Color>(
                                                AppColors.rosePink,
                                              ),
                                        ),
                                      ),
                                    ),
                                  )
                                : SquishTap(
                                    key: const ValueKey('get-started'),
                                    onTap: () => _go(_next!),
                                    child: Container(
                                      height: 58,
                                      constraints: const BoxConstraints(
                                        maxWidth: 340,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.plum,
                                        borderRadius: BorderRadius.circular(30),
                                        boxShadow: [
                                          BoxShadow(
                                            color: AppColors.plum.withValues(
                                              alpha: 0.28,
                                            ),
                                            blurRadius: 18,
                                            offset: const Offset(0, 8),
                                          ),
                                        ],
                                      ),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Text(
                                            'Get Started',
                                            style: AppTextStyles.sans(
                                              size: 17,
                                              weight: FontWeight.w600,
                                              color: Colors.white,
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Icon(
                                            rtl
                                                ? Icons.arrow_back_rounded
                                                : Icons.arrow_forward_rounded,
                                            color: Colors.white,
                                            size: 20,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A thin line, a small heart, a thin line: sits under the tagline.
class _HeartDivider extends StatelessWidget {
  const _HeartDivider();

  @override
  Widget build(BuildContext context) {
    final line = Container(
      width: 64,
      height: 1,
      color: AppColors.dustyRose.withValues(alpha: 0.45),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        line,
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 10),
          child: Icon(
            Icons.favorite_border_rounded,
            size: 18,
            color: AppColors.plum,
          ),
        ),
        line,
      ],
    );
  }
}

/// Bobs its child up and down a few pixels, slowly.
class _Floating extends StatefulWidget {
  final Widget child;
  const _Floating({required this.child});

  @override
  State<_Floating> createState() => _FloatingState();
}

class _FloatingState extends State<_Floating>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );

  @override
  void initState() {
    super.initState();
    _c.repeat(reverse: true);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      return widget.child;
    }
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) => Transform.translate(
        offset: Offset(0, -6 * Curves.easeInOut.transform(_c.value)),
        child: child,
      ),
    );
  }
}
