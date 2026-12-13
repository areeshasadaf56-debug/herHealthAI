import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// How Kali is feeling on a pop-up card.
enum KaliMood {
  /// One arm waving hello (check-ins, reminders).
  wave,

  /// Both arms up and a big open smile (streaks, firsts, sign-up).
  cheer,

  /// Eyes closed in a soft smile, hugging herself (period days).
  cozy,
}

/// Kali (Urdu for "bud"): Wellness Saheli's little lotus-bud friend.
///
/// An original character drawn entirely in code -- a blush lotus bud
/// with lilac petal arms, a gold tip and a sticker-style white outline --
/// so it scales to any size and needs no image assets. It bobs gently,
/// blinks, and waves or cheers depending on [mood].
class KaliMascot extends StatefulWidget {
  const KaliMascot({
    super.key,
    this.size = 180,
    this.mood = KaliMood.wave,
    this.animate = true,
  });

  final double size;
  final KaliMood mood;

  /// Off in still screenshots / reduced motion.
  final bool animate;

  @override
  State<KaliMascot> createState() => _KaliMascotState();
}

class _KaliMascotState extends State<KaliMascot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );

  @override
  void initState() {
    super.initState();
    if (widget.animate) _c.repeat();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduce && _c.isAnimating) _c.stop();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: 'Kali',
      child: SizedBox(
        width: widget.size,
        height: widget.size * 1.1,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) => CustomPaint(
            painter: KaliPainter(t: _c.value, mood: widget.mood),
          ),
        ),
      ),
    );
  }
}

/// Paints Kali at animation phase [t] (0..1, loops).
class KaliPainter extends CustomPainter {
  KaliPainter({required this.t, required this.mood});

  final double t;
  final KaliMood mood;

  static const _blushTop = Color(0xFFFCE3EB);
  static const _petalLine = Color(0xFFB66B8A);
  static const _ink = Color(0xFF3A2140);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final wave = math.sin(t * 2 * math.pi);
    // Gentle bob; cheering bounces higher and quicker.
    final bob = mood == KaliMood.cheer
        ? -(math.sin(t * 4 * math.pi).abs()) * s * 0.05
        : wave * s * 0.018;
    // Squash a little at the bottom of each bounce.
    final squash = mood == KaliMood.cheer
        ? 1 + (1 - math.sin(t * 4 * math.pi).abs()) * 0.03
        : 1.0;

    // Body box.
    final bw = s * 0.62;
    final bh = s * 0.74;
    final cx = s / 2;
    final top = s * 0.16 + bob;
    final body = Rect.fromLTWH(cx - bw / 2, top, bw, bh);

    // Ground shadow (does not bob; shrinks as she rises).
    final lift = (-bob / (s * 0.05)).clamp(0.0, 1.0);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, s * 0.16 + bh + s * 0.07),
        width: bw * (0.85 - lift * 0.15),
        height: s * 0.06,
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.16 - lift * 0.05),
    );

    canvas.save();
    // Squash from the feet.
    canvas.translate(cx, body.bottom);
    canvas.scale(squash, 2 - squash);
    canvas.translate(-cx, -body.bottom);

    _feet(canvas, body, s);
    _body(canvas, body, s);
    _face(canvas, body, s);
    _arms(canvas, body, s);
    canvas.restore();

    _sparkles(canvas, s);
  }

  Path _budPath(Rect r) {
    Offset p(double x, double y) =>
        Offset(r.left + r.width * x, r.top + r.height * y);
    final path = Path()..moveTo(p(0.5, 0).dx, p(0.5, 0).dy);
    void cubic(Offset a, Offset b, Offset c) =>
        path.cubicTo(a.dx, a.dy, b.dx, b.dy, c.dx, c.dy);
    cubic(p(0.64, 0.12), p(1.0, 0.34), p(1.0, 0.62));
    cubic(p(1.0, 0.9), p(0.78, 1.0), p(0.5, 1.0));
    cubic(p(0.22, 1.0), p(0.0, 0.9), p(0.0, 0.62));
    cubic(p(0.0, 0.34), p(0.36, 0.12), p(0.5, 0));
    return path..close();
  }

  void _body(Canvas canvas, Rect r, double s) {
    final path = _budPath(r);
    // Sticker outline.
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.035
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_blushTop, AppColors.rosePink, AppColors.dustyRose],
          stops: [0, 0.55, 1],
        ).createShader(r),
    );
    // Soft shine on the upper left.
    canvas.drawOval(
      Rect.fromLTWH(
        r.left + r.width * 0.18,
        r.top + r.height * 0.22,
        r.width * 0.16,
        r.height * 0.22,
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.45),
    );
    // Petal seams: two curves rising from the base.
    final seam = Paint()
      ..color = _petalLine.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.012
      ..strokeCap = StrokeCap.round;
    for (final side in [-1.0, 1.0]) {
      final p = Path()
        ..moveTo(
          r.center.dx + side * r.width * 0.06,
          r.bottom - r.height * 0.02,
        )
        ..quadraticBezierTo(
          r.center.dx + side * r.width * 0.42,
          r.top + r.height * 0.82,
          r.center.dx + side * r.width * 0.46,
          r.top + r.height * 0.5,
        );
      canvas.drawPath(p, seam);
    }
    // Gold tip: a tiny four-point sparkle on top of the bud.
    _star(
      canvas,
      Offset(r.center.dx, r.top - s * 0.012),
      s * 0.05,
      AppColors.highlight,
    );
  }

  void _feet(Canvas canvas, Rect r, double s) {
    final paint = Paint()..color = AppColors.plum;
    final outline = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.02;
    for (final side in [-1.0, 1.0]) {
      final foot = Rect.fromCenter(
        center: Offset(r.center.dx + side * r.width * 0.2, r.bottom + s * 0.02),
        width: s * 0.13,
        height: s * 0.07,
      );
      canvas.drawOval(foot, outline);
      canvas.drawOval(foot, paint);
    }
  }

  /// Lilac petal arms. Each is drawn hanging straight down from its
  /// shoulder, then turned outward by `out` radians (negative = across
  /// the body, for a cosy self-hug).
  void _arms(Canvas canvas, Rect r, double s) {
    final w = math.sin(t * 2 * math.pi * 2);
    for (final side in [-1.0, 1.0]) {
      final double out;
      switch (mood) {
        case KaliMood.wave:
          // Her left arm (screen left) waves above her head.
          out = side < 0 ? 2.35 + w * 0.35 : 0.45;
        case KaliMood.cheer:
          out = 2.45 + w.abs() * 0.22;
        case KaliMood.cozy:
          out = -0.75;
      }
      final shoulder = Offset(
        r.center.dx + side * r.width * 0.42,
        r.top + r.height * 0.6,
      );
      canvas.save();
      canvas.translate(shoulder.dx, shoulder.dy);
      // rotate(+) swings the hanging tip toward screen left.
      canvas.rotate(side < 0 ? out : -out);
      final petal = Path()
        ..moveTo(0, 0)
        ..quadraticBezierTo(s * 0.11, s * 0.08, 0, s * 0.25)
        ..quadraticBezierTo(-s * 0.11, s * 0.08, 0, 0)
        ..close();
      canvas.drawPath(
        petal,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.025
          ..strokeJoin = StrokeJoin.round,
      );
      canvas.drawPath(
        petal,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.lilac, AppColors.lavenderDusty],
          ).createShader(Rect.fromLTWH(-s * 0.11, 0, s * 0.22, s * 0.25)),
      );
      canvas.restore();
    }
  }

  void _face(Canvas canvas, Rect r, double s) {
    final eyeY = r.top + r.height * 0.56;
    final dx = r.width * 0.16;
    // Blink once per loop (a quick close around t = 0.47).
    final bt = ((t - 0.45) / 0.06).clamp(0.0, 1.0);
    final blink = 1 - math.sin(bt * math.pi);
    final closed = mood == KaliMood.cozy;

    for (final side in [-1.0, 1.0]) {
      final c = Offset(r.center.dx + side * dx, eyeY);
      if (closed) {
        // Happy closed eyes: little upside-down arcs.
        final p = Path()
          ..moveTo(c.dx - s * 0.04, c.dy + s * 0.01)
          ..quadraticBezierTo(
            c.dx,
            c.dy - s * 0.035,
            c.dx + s * 0.04,
            c.dy + s * 0.01,
          );
        canvas.drawPath(
          p,
          Paint()
            ..color = _ink
            ..style = PaintingStyle.stroke
            ..strokeWidth = s * 0.016
            ..strokeCap = StrokeCap.round,
        );
      } else {
        final eye = Rect.fromCenter(
          center: c,
          width: s * 0.1,
          height: s * 0.12 * blink.clamp(0.08, 1.0),
        );
        canvas.drawOval(eye, Paint()..color = Colors.white);
        if (blink > 0.3) {
          final pupil = Rect.fromCenter(
            center: c + Offset(-side * s * 0.008, s * 0.012),
            width: s * 0.068,
            height: s * 0.082 * blink,
          );
          canvas.drawOval(pupil, Paint()..color = _ink);
          canvas.drawCircle(
            pupil.center + Offset(-s * 0.012, -s * 0.016 * blink),
            s * 0.013,
            Paint()..color = Colors.white,
          );
        }
      }
      // Lashes on the outer corner.
      final lash = Paint()
        ..color = _ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.011
        ..strokeCap = StrokeCap.round;
      final o = Offset(c.dx + side * s * 0.045, c.dy - s * 0.035);
      canvas.drawLine(o, o + Offset(side * s * 0.03, -s * 0.02), lash);
      canvas.drawLine(
        o + Offset(-side * s * 0.015, -s * 0.012),
        o + Offset(side * s * 0.008, -s * 0.04),
        lash,
      );
      // Rosy cheeks.
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(r.center.dx + side * r.width * 0.3, eyeY + s * 0.075),
          width: s * 0.09,
          height: s * 0.05,
        ),
        Paint()..color = const Color(0xFFE0708F).withValues(alpha: 0.45),
      );
    }

    // Mouth.
    final m = Offset(r.center.dx, eyeY + s * 0.085);
    if (mood == KaliMood.cheer) {
      final open = Path()
        ..moveTo(m.dx - s * 0.05, m.dy - s * 0.01)
        ..quadraticBezierTo(
          m.dx,
          m.dy - s * 0.02,
          m.dx + s * 0.05,
          m.dy - s * 0.01,
        )
        ..quadraticBezierTo(
          m.dx,
          m.dy + s * 0.08,
          m.dx - s * 0.05,
          m.dy - s * 0.01,
        )
        ..close();
      canvas.drawPath(open, Paint()..color = _ink);
      canvas.save();
      canvas.clipPath(open);
      canvas.drawCircle(
        Offset(m.dx, m.dy + s * 0.05),
        s * 0.03,
        Paint()..color = const Color(0xFFE77A98),
      );
      canvas.restore();
    } else {
      final smile = Path()
        ..moveTo(m.dx - s * 0.04, m.dy)
        ..quadraticBezierTo(m.dx, m.dy + s * 0.04, m.dx + s * 0.04, m.dy);
      canvas.drawPath(
        smile,
        Paint()
          ..color = _ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.016
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  void _sparkles(Canvas canvas, double s) {
    // Three twinkling gold sparkles around her, out of phase.
    const spots = [Offset(0.12, 0.22), Offset(0.9, 0.3), Offset(0.84, 0.08)];
    for (var i = 0; i < spots.length; i++) {
      final phase = (t + i / 3) % 1;
      final k = math.sin(phase * math.pi);
      _star(
        canvas,
        Offset(spots[i].dx * s, spots[i].dy * s),
        s * (0.025 + 0.02 * k),
        AppColors.highlight.withValues(alpha: 0.35 + 0.65 * k),
      );
    }
  }

  void _star(Canvas canvas, Offset c, double r, Color color) {
    final p = Path()
      ..moveTo(c.dx, c.dy - r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx + r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx - r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - r)
      ..close();
    canvas.drawPath(p, Paint()..color = color);
  }

  @override
  bool shouldRepaint(KaliPainter old) => old.t != t || old.mood != mood;
}
