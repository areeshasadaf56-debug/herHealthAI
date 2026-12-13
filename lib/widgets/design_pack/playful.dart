import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// Small, playful building blocks for the design-pack screens: a ring
/// that fills up when it appears, an entrance that slides + fades a card
/// in (staggered by [index]), and a tile that squishes when pressed.
/// Kept in one file so screens stay lively without each re-inventing
/// the motion.

/// Fades and lifts [child] in once, [index] * 70 ms after it first
/// builds, with a gentle overshoot. Respects reduced-motion settings.
class PopIn extends StatefulWidget {
  final Widget child;
  final int index;
  const PopIn({super.key, required this.child, this.index = 0});

  @override
  State<PopIn> createState() => _PopInState();
}

class _PopInState extends State<PopIn> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  );

  Timer? _start;

  @override
  void initState() {
    super.initState();
    // A cancellable timer (not Future.delayed) so a card that leaves the
    // screen before its turn doesn't leave a timer running.
    _start = Timer(Duration(milliseconds: 70 * widget.index), () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _start?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      return widget.child;
    }
    final curve = CurvedAnimation(parent: _c, curve: Curves.easeOutBack);
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) {
        final t = curve.value;
        return Opacity(
          opacity: _c.value.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, (1 - t) * 18),
            child: child,
          ),
        );
      },
    );
  }
}

/// A tile that squishes to 94% while pressed and springs back.
class SquishTap extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  const SquishTap({super.key, required this.child, this.onTap});

  @override
  State<SquishTap> createState() => _SquishTapState();
}

class _SquishTapState extends State<SquishTap> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) => setState(() => _down = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down ? 0.94 : 1,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOutBack,
        child: widget.child,
      ),
    );
  }
}

/// A progress ring that sweeps from empty to [progress] when shown.
class AnimatedRing extends StatelessWidget {
  final double progress;
  final double size;
  final double stroke;
  final Color color;
  final Color track;
  final Widget? center;

  const AnimatedRing({
    super.key,
    required this.progress,
    this.size = 72,
    this.stroke = 9,
    this.color = AppColors.dustyRose,
    this.track = AppColors.blushPink,
    this.center,
  });

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: reduce ? progress : 0, end: progress),
      duration: const Duration(milliseconds: 1100),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _RingPainter(v, stroke, color, track),
          child: center == null ? null : Center(child: center),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double v;
  final double stroke;
  final Color color;
  final Color track;
  _RingPainter(this.v, this.stroke, this.color, this.track);

  @override
  void paint(Canvas canvas, Size size) {
    final rect =
        Offset(stroke / 2, stroke / 2) &
        Size(size.width - stroke, size.height - stroke);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = track;
    canvas.drawArc(rect, 0, math.pi * 2, false, base);
    final fg = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        startAngle: -0.35,
        endAngle: math.pi * 2,
        colors: [color.withValues(alpha: 0.55), color, color],
        transform: const GradientRotation(-math.pi / 2),
      ).createShader(rect);
    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 2 * v.clamp(0.0, 1.0),
      false,
      fg,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.v != v || old.color != color || old.track != track;
}

/// A soft blush card used across the design-pack screens.
BoxDecoration blushCard({double radius = 22}) => BoxDecoration(
  color: AppColors.paper,
  borderRadius: BorderRadius.circular(radius),
  border: Border.all(color: AppColors.cardBorder),
  boxShadow: AppShadows.soft,
);

/// Icon in a round blush bubble.
class IconBubble extends StatelessWidget {
  final IconData icon;
  final double size;
  final Color? color;
  const IconBubble(this.icon, {super.key, this.size = 46, this.color});

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [AppColors.blushPink, AppColors.lavender],
      ),
      border: Border.all(color: AppColors.rosePink.withValues(alpha: 0.5)),
    ),
    child: Icon(icon, size: size * 0.48, color: color ?? AppColors.plum),
  );
}
