import 'dart:math' as math;

import 'package:flutter/material.dart' hide Text;

import '../../l10n/app_text.dart';
import '../../services/mascot_moments.dart';
import '../../theme/app_theme.dart';
import '../micro_interactions.dart';
import 'kali_mascot.dart';

/// Shows [moment] as a full-screen card: a night-plum sky, Kali on a
/// little stage, her speech bubble and one big button.
///
/// Resolves to true when the main button was pressed, false when it was
/// dismissed ("Not now", the close button or back).
Future<bool> showMascotMomentCard(
  BuildContext context,
  MascotMoment moment, {
  bool animate = true,
}) async {
  Haptics.light();
  final result = await showGeneralDialog<bool>(
    context: context,
    barrierDismissible: false,
    barrierLabel: tr('Close'),
    barrierColor: Colors.black.withValues(alpha: 0.35),
    transitionDuration: const Duration(milliseconds: 420),
    pageBuilder: (dialogContext, _, _) =>
        MascotMomentCard(moment: moment, animate: animate),
    transitionBuilder: (context, anim, _, child) {
      final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween(
            begin: const Offset(0, 0.06),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
  return result ?? false;
}

class MascotMomentCard extends StatefulWidget {
  const MascotMomentCard({
    super.key,
    required this.moment,
    this.animate = true,
  });

  final MascotMoment moment;
  final bool animate;

  @override
  State<MascotMomentCard> createState() => _MascotMomentCardState();
}

class _MascotMomentCardState extends State<MascotMomentCard>
    with TickerProviderStateMixin {
  // Entrance: Kali drops in, the bubble pops, the button slides up.
  late final AnimationController _enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  );
  // Background twinkle + floating prop.
  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  );

  @override
  void initState() {
    super.initState();
    if (widget.animate) {
      _enter.forward();
      _loop.repeat();
    } else {
      _enter.value = 1;
    }
    if (widget.moment.celebrate) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Haptics.medium();
          showConfetti(context, count: 50);
        }
      });
    }
  }

  @override
  void dispose() {
    _enter.dispose();
    _loop.dispose();
    super.dispose();
  }

  Animation<double> _interval(double a, double b, Curve curve) =>
      CurvedAnimation(
        parent: _enter,
        curve: Interval(a, b, curve: curve),
      );

  void _close(bool accepted) {
    Haptics.light();
    Navigator.of(context).pop(accepted);
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.moment;
    final size = MediaQuery.sizeOf(context);
    final mascotSize = math.min(200.0, size.height * 0.24);

    final kali = _interval(0.0, 0.55, Curves.easeOutBack);
    final bubble = _interval(0.3, 0.75, Curves.elasticOut);
    final button = _interval(0.55, 1.0, Curves.easeOutCubic);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close(false);
      },
      child: Material(
        color: Colors.transparent,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Night-plum sky fading into a blush glow at the bottom.
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFF341A3B),
                    AppColors.plum,
                    Color(0xFF9A6AA6),
                    Color(0xFFF1D3E0),
                  ],
                  stops: [0, 0.38, 0.72, 1],
                ),
              ),
            ),
            AnimatedBuilder(
              animation: _loop,
              builder: (context, _) =>
                  CustomPaint(painter: _SkyPainter(_loop.value)),
            ),
            SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: LayoutBuilder(
                    builder: (context, box) => SingleChildScrollView(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minHeight: box.maxHeight),
                        child: IntrinsicHeight(
                          child: _content(m, mascotSize, kali, bubble, button),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _content(
    MascotMoment m,
    double mascotSize,
    Animation<double> kali,
    Animation<double> bubble,
    Animation<double> button,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 4, 22, 18),
      child: Column(
        children: [
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: IconButton(
              key: const ValueKey('kali-close'),
              tooltip: tr('Close'),
              onPressed: () => _close(false),
              icon: const Icon(Icons.close_rounded, color: Colors.white),
            ),
          ),
          const Spacer(flex: 2),
          _Tag(text: tr(m.tag, m.args)),
          const SizedBox(height: 14),
          ScaleTransition(
            scale: bubble,
            alignment: Alignment.bottomCenter,
            child: _SpeechBubble(text: tr(m.message, m.args)),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: mascotSize * 1.3,
            child: Stack(
              alignment: Alignment.bottomCenter,
              clipBehavior: Clip.none,
              children: [
                _Stage(width: mascotSize * 1.45),
                AnimatedBuilder(
                  animation: kali,
                  builder: (context, child) => Transform.translate(
                    offset: Offset(0, (1 - kali.value) * 160),
                    child: Opacity(
                      opacity: kali.value.clamp(0.0, 1.0),
                      child: child,
                    ),
                  ),
                  child: Padding(
                    padding: EdgeInsets.only(bottom: mascotSize * 0.12),
                    child: KaliMascot(
                      size: mascotSize,
                      mood: m.mood,
                      animate: widget.animate,
                    ),
                  ),
                ),
                PositionedDirectional(
                  end: 0,
                  top: mascotSize * 0.15,
                  child: AnimatedBuilder(
                    animation: _loop,
                    builder: (context, child) => Transform.translate(
                      offset: Offset(
                        0,
                        math.sin(_loop.value * 2 * math.pi) * 6,
                      ),
                      child: child,
                    ),
                    child: ScaleTransition(
                      scale: bubble,
                      child: _PropBadge(icon: m.prop),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Spacer(flex: 3),
          FadeTransition(
            opacity: button,
            child: SlideTransition(
              position: Tween(
                begin: const Offset(0, 0.6),
                end: Offset.zero,
              ).animate(button),
              child: Column(
                children: [
                  _BigButton(
                    label: m.button,
                    args: m.args,
                    onPressed: () => _close(true),
                  ),
                  if (m.secondary != null)
                    TextButton(
                      onPressed: () => _close(false),
                      child: Text(
                        m.secondary!,
                        style: AppTextStyles.sans(
                          size: 14,
                          weight: FontWeight.w600,
                          color: AppColors.plum,
                        ),
                      ),
                    )
                  else
                    const SizedBox(height: 12),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.highlight.withValues(alpha: 0.8)),
      ),
      child: Text(
        text,
        style: AppTextStyles.sans(
          size: 12.5,
          weight: FontWeight.w700,
          color: const Color(0xFFF4E2BE),
        ),
      ),
    );
  }
}

class _SpeechBubble extends StatelessWidget {
  const _SpeechBubble({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _BubblePainter(),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 18, 22, 30),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: AppTextStyles.sans(
            size: 16,
            weight: FontWeight.w600,
            color: AppColors.textPrimary,
          ).copyWith(height: 1.4),
        ),
      ),
    );
  }
}

class _BubblePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const tail = 14.0;
    final body = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.width, size.height - tail),
      const Radius.circular(24),
    );
    final path = Path()
      ..addRRect(body)
      ..moveTo(size.width / 2 - 14, size.height - tail - 1)
      ..lineTo(size.width / 2 - 2, size.height)
      ..lineTo(size.width / 2 + 12, size.height - tail - 1)
      ..close();
    canvas.drawShadow(path, Colors.black, 6, false);
    canvas.drawPath(path, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_BubblePainter old) => false;
}

/// The little lit-up stage Kali stands on.
class _Stage extends StatelessWidget {
  const _Stage({required this.width});
  final double width;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: width * 0.3,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.all(Radius.elliptical(width, width * 0.3)),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF6E6EF), AppColors.lavenderDusty],
        ),
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: [
          BoxShadow(
            color: AppColors.rosePink.withValues(alpha: 0.6),
            blurRadius: 30,
            spreadRadius: 4,
          ),
        ],
      ),
    );
  }
}

class _PropBadge extends StatelessWidget {
  const _PropBadge({required this.icon});
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.highlight, width: 2),
        boxShadow: AppShadows.soft,
      ),
      child: Icon(icon, color: AppColors.periodRed, size: 24),
    );
  }
}

class _BigButton extends StatelessWidget {
  const _BigButton({required this.label, this.args, required this.onPressed});

  final String label;
  final Map<String, Object?>? args;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final text = tr(label, args);
    return Semantics(
      button: true,
      label: text,
      excludeSemantics: true,
      child: GlowPressable(
        onTap: onPressed,
        child: Container(
          key: const ValueKey('kali-main-button'),
          height: 58,
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFD0587F), Color(0xFFA93D6B)],
            ),
            borderRadius: BorderRadius.circular(29),
            border: Border.all(color: Colors.white.withValues(alpha: 0.7)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFA93D6B).withValues(alpha: 0.4),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: Text(
            text,
            style: AppTextStyles.sans(
              size: 16.5,
              weight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}

/// Twinkling stars, a gold crescent and drifting petals.
class _SkyPainter extends CustomPainter {
  _SkyPainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final rnd = math.Random(7);
    for (var i = 0; i < 46; i++) {
      final x = rnd.nextDouble() * size.width;
      final y = rnd.nextDouble() * size.height * 0.62;
      final phase = rnd.nextDouble();
      final k = (math.sin((t + phase) * 2 * math.pi) + 1) / 2;
      final r = 0.8 + rnd.nextDouble() * 1.6;
      canvas.drawCircle(
        Offset(x, y),
        r,
        Paint()..color = Colors.white.withValues(alpha: 0.25 + 0.6 * k),
      );
    }
    // Gold crescent.
    final moon = Offset(size.width * 0.16, size.height * 0.11);
    canvas.saveLayer(Rect.fromCircle(center: moon, radius: 30), Paint());
    canvas.drawCircle(
      moon,
      20,
      Paint()..color = AppColors.highlight.withValues(alpha: 0.85),
    );
    canvas.drawCircle(
      moon + const Offset(8, -5),
      17,
      Paint()..blendMode = BlendMode.clear,
    );
    canvas.restore();
    // Petals drifting down.
    for (var i = 0; i < 6; i++) {
      final phase = (t + i / 6) % 1;
      final x =
          size.width * (0.1 + 0.8 * ((i * 0.37) % 1)) +
          math.sin(phase * 2 * math.pi) * 14;
      final y = size.height * (phase * 0.9);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(phase * 4);
      canvas.drawOval(
        const Rect.fromLTWH(-5, -3, 10, 6),
        Paint()..color = AppColors.rosePink.withValues(alpha: 0.35),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_SkyPainter old) => old.t != t;
}
