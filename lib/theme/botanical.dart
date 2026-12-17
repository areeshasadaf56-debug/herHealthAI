import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'app_theme.dart';

/// Soft floral and leaf illustrations, drawn in code (no image assets) so
/// they stay crisp at any size, follow the palette tokens, and mirror for
/// right-to-left (Urdu) layouts.

/// Which surface the florals sit on: the light ivory pages or a dark plum
/// hero card. Each gets its own opacity so the art never fights the text.
enum BotanicalTone { light, dark }

/// Full-page backdrop: ivory-to-lilac wash with florals tucked into the
/// top-trailing and bottom-leading corners, behind [child].
class BotanicalBackground extends StatelessWidget {
  final Widget child;
  const BotanicalBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.maybeOf(context) == TextDirection.rtl;
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: AppColors.pageGradient),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: BotanicalPainter(
                    tone: BotanicalTone.light,
                    mirror: rtl,
                  ),
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

/// Florals for the trailing side of a dark hero card. Place it inside a
/// Stack under the card's content: `const Positioned.fill(child: HeroFlorals())`.
class HeroFlorals extends StatelessWidget {
  const HeroFlorals({super.key});

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.maybeOf(context) == TextDirection.rtl;
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: BotanicalPainter(
            tone: BotanicalTone.dark,
            mirror: rtl,
            heroLayout: true,
          ),
        ),
      ),
    );
  }
}

class BotanicalPainter extends CustomPainter {
  final BotanicalTone tone;
  final bool mirror;
  final bool heroLayout;

  const BotanicalPainter({
    required this.tone,
    this.mirror = false,
    this.heroLayout = false,
  });

  Color get _petal => tone == BotanicalTone.light
      ? AppColors.rosePink.withValues(alpha: 0.38)
      : AppColors.rosePink.withValues(alpha: 0.26);
  Color get _petalEdge => tone == BotanicalTone.light
      ? AppColors.dustyRose.withValues(alpha: 0.30)
      : Colors.white.withValues(alpha: 0.10);
  Color get _leaf => tone == BotanicalTone.light
      ? AppColors.lavenderDeep.withValues(alpha: 0.16)
      : AppColors.lavenderDusty.withValues(alpha: 0.16);
  Color get _stem => tone == BotanicalTone.light
      ? AppColors.lavenderDeep.withValues(alpha: 0.22)
      : AppColors.lavenderDusty.withValues(alpha: 0.24);
  Color get _center => AppColors.highlight.withValues(
    alpha: tone == BotanicalTone.light ? 0.55 : 0.75,
  );

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    canvas.save();
    if (mirror) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }
    if (heroLayout) {
      _paintHero(canvas, size);
    } else {
      _paintPage(canvas, size);
    }
    canvas.restore();
  }

  void _paintPage(Canvas canvas, Size size) {
    final s = (size.shortestSide / 390).clamp(0.8, 1.6).toDouble();

    // Top-trailing corner: an arching sprig and one open flower.
    _sprig(
      canvas,
      Offset(size.width + 6 * s, 150 * s),
      length: 190 * s,
      angle: -2.55,
      bend: 0.22,
      leaves: 7,
      scale: s,
    );
    _flower(canvas, Offset(size.width - 34 * s, 70 * s), 40 * s, 6, 0.4);
    _flower(canvas, Offset(size.width - 92 * s, 30 * s), 18 * s, 5, 1.1);

    // Bottom-leading corner: a rising sprig and a smaller flower.
    _sprig(
      canvas,
      Offset(-8 * s, size.height + 10 * s),
      length: 220 * s,
      angle: -0.75,
      bend: -0.2,
      leaves: 8,
      scale: s,
    );
    _flower(canvas, Offset(30 * s, size.height - 150 * s), 26 * s, 6, 0.9);
  }

  void _paintHero(Canvas canvas, Size size) {
    final s = (size.height / 260).clamp(0.6, 1.4).toDouble();
    _sprig(
      canvas,
      Offset(size.width + 4 * s, size.height + 8 * s),
      length: 230 * s,
      angle: -1.95,
      bend: 0.18,
      leaves: 8,
      scale: s,
    );
    _flower(canvas, Offset(size.width - 42 * s, 54 * s), 46 * s, 6, 0.2);
  }

  /// A lily-like flower: [petals] pointed petals around a gold centre.
  void _flower(Canvas canvas, Offset c, double r, int petals, double turn) {
    final fill = Paint()..color = _petal;
    final edge = Paint()
      ..color = _petalEdge
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(0.8, r / 40);
    for (var i = 0; i < petals; i++) {
      final a = turn + i * 2 * math.pi / petals;
      final path = _petalPath(c, r, a, r * 0.32);
      canvas.drawPath(path, fill);
      canvas.drawPath(path, edge);
      // Thin vein down the middle of each petal.
      canvas.drawLine(c, c + Offset(math.cos(a), math.sin(a)) * r * 0.7, edge);
    }
    final dot = Paint()..color = _center;
    canvas.drawCircle(c, r * 0.11, dot);
    for (var i = 0; i < 5; i++) {
      final a = turn + 0.3 + i * 2 * math.pi / 5;
      canvas.drawCircle(
        c + Offset(math.cos(a), math.sin(a)) * r * 0.26,
        r * 0.045,
        dot,
      );
    }
  }

  Path _petalPath(Offset c, double len, double angle, double width) {
    final dir = Offset(math.cos(angle), math.sin(angle));
    final nrm = Offset(-dir.dy, dir.dx);
    final tip = c + dir * len;
    final mid = c + dir * (len * 0.45);
    return Path()
      ..moveTo(c.dx, c.dy)
      ..quadraticBezierTo(
        (mid + nrm * width).dx,
        (mid + nrm * width).dy,
        tip.dx,
        tip.dy,
      )
      ..quadraticBezierTo(
        (mid - nrm * width).dx,
        (mid - nrm * width).dy,
        c.dx,
        c.dy,
      )
      ..close();
  }

  /// A curved stem from [start] with alternating leaves.
  void _sprig(
    Canvas canvas,
    Offset start, {
    required double length,
    required double angle,
    required double bend,
    required int leaves,
    required double scale,
  }) {
    final dir = Offset(math.cos(angle), math.sin(angle));
    final nrm = Offset(-dir.dy, dir.dx);
    final end = start + dir * length;
    final ctrl = start + dir * (length / 2) + nrm * (length * bend);

    final stem = Paint()
      ..color = _stem
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4 * scale
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      Path()
        ..moveTo(start.dx, start.dy)
        ..quadraticBezierTo(ctrl.dx, ctrl.dy, end.dx, end.dy),
      stem,
    );

    final leafPaint = Paint()..color = _leaf;
    for (var i = 1; i <= leaves; i++) {
      final t = i / (leaves + 1);
      final p = _quad(start, ctrl, end, t);
      final tangent = _quadTangent(start, ctrl, end, t);
      final side = i.isEven ? 1.0 : -1.0;
      final leafAngle = math.atan2(tangent.dy, tangent.dx) + side * 0.75;
      final leafLen = (26 - 10 * t) * scale;
      canvas.drawPath(
        _petalPath(p, leafLen, leafAngle, leafLen * 0.34),
        leafPaint,
      );
    }
    // A small bud at the tip.
    canvas.drawCircle(end, 3.2 * scale, Paint()..color = _petal);
  }

  Offset _quad(Offset a, Offset b, Offset c, double t) {
    final u = 1 - t;
    return a * (u * u) + b * (2 * u * t) + c * (t * t);
  }

  Offset _quadTangent(Offset a, Offset b, Offset c, double t) =>
      (b - a) * (2 * (1 - t)) + (c - b) * (2 * t);

  @override
  bool shouldRepaint(BotanicalPainter old) =>
      old.tone != tone || old.mirror != mirror || old.heroLayout != heroLayout;
}

/// The lotus brand mark, drawn as thin outlines. Gold by default (the
/// accent touch); pass [color] for plum on light surfaces.
class LotusMark extends StatelessWidget {
  final double size;
  final Color? color;
  const LotusMark({super.key, this.size = 28, this.color});

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size * 0.72,
    child: CustomPaint(painter: _LotusPainter(color ?? AppColors.highlight)),
  );
}

class _LotusPainter extends CustomPainter {
  final Color color;
  const _LotusPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.0, w / 22)
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    final base = Offset(w / 2, h * 0.92);
    // Centre petal.
    canvas.drawPath(
      Path()
        ..moveTo(base.dx, base.dy)
        ..cubicTo(w * 0.30, h * 0.62, w * 0.36, h * 0.25, w / 2, h * 0.04)
        ..cubicTo(w * 0.64, h * 0.25, w * 0.70, h * 0.62, base.dx, base.dy),
      p,
    );
    // Side petals.
    canvas.drawPath(
      Path()
        ..moveTo(base.dx, base.dy)
        ..cubicTo(w * 0.28, h * 0.86, w * 0.12, h * 0.6, w * 0.10, h * 0.32)
        ..cubicTo(w * 0.30, h * 0.40, w * 0.44, h * 0.62, base.dx, base.dy),
      p,
    );
    canvas.drawPath(
      Path()
        ..moveTo(base.dx, base.dy)
        ..cubicTo(w * 0.72, h * 0.86, w * 0.88, h * 0.6, w * 0.90, h * 0.32)
        ..cubicTo(w * 0.70, h * 0.40, w * 0.56, h * 0.62, base.dx, base.dy),
      p,
    );
    // Outer sweep.
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.02, h * 0.70)
        ..quadraticBezierTo(w * 0.22, h * 0.98, base.dx, base.dy)
        ..quadraticBezierTo(w * 0.78, h * 0.98, w * 0.98, h * 0.70),
      p,
    );
  }

  @override
  bool shouldRepaint(_LotusPainter old) => old.color != color;
}

/// The app's logo tile: a gold five-petal lotus with a small star above it
/// on a rounded plum square, matching the launcher icon.
///
/// Drawn in code rather than shown from `mark.png`, so it stays crisp at
/// any size and screen density.
class BrandMark extends StatelessWidget {
  final double size;
  final String? semanticLabel;
  const BrandMark({super.key, this.size = 72, this.semanticLabel});

  @override
  Widget build(BuildContext context) {
    final mark = SizedBox.square(
      dimension: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(size * 0.23),
          gradient: const RadialGradient(
            center: Alignment(-0.35, -0.55),
            radius: 1.25,
            colors: [Color(0xFF6E3573), Color(0xFF45224B), Color(0xFF2F1735)],
            stops: [0.0, 0.6, 1.0],
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.plumDeep.withValues(alpha: 0.28),
              blurRadius: size * 0.22,
              offset: Offset(0, size * 0.08),
            ),
          ],
        ),
        child: const CustomPaint(painter: BrandMarkPainter()),
      ),
    );
    if (semanticLabel == null) return ExcludeSemantics(child: mark);
    return Semantics(image: true, label: semanticLabel, child: mark);
  }
}

/// Paints the gold lotus and star of [BrandMark] (in a 512 unit box).
class BrandMarkPainter extends CustomPainter {
  const BrandMarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide / 512;
    canvas.save();
    canvas.scale(s);
    const gold = Color(0xFFD6B577);
    final line = Paint()
      ..color = gold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    const base = Offset(256, 352);
    // Centre petal.
    canvas.drawPath(
      Path()
        ..moveTo(base.dx, base.dy)
        ..cubicTo(200, 300, 196, 210, 256, 156)
        ..cubicTo(316, 210, 312, 300, base.dx, base.dy),
      line,
    );
    // Inner side petals.
    for (final dir in const [-1.0, 1.0]) {
      canvas.drawPath(
        Path()
          ..moveTo(base.dx, base.dy)
          ..cubicTo(
            256 + dir * 20,
            300,
            256 + dir * 60,
            236,
            256 + dir * 124,
            216,
          )
          ..cubicTo(
            256 + dir * 128,
            272,
            256 + dir * 84,
            336,
            base.dx,
            base.dy,
          ),
        line,
      );
      // Outer sweep.
      canvas.drawPath(
        Path()
          ..moveTo(256 + dir * 152, 300)
          ..cubicTo(
            256 + dir * 110,
            340,
            256 + dir * 60,
            356,
            base.dx,
            base.dy,
          ),
        line,
      );
    }
    // Four-point star.
    const c = Offset(256, 112);
    const r = 22.0;
    canvas.drawPath(
      Path()
        ..moveTo(c.dx, c.dy - r)
        ..quadraticBezierTo(c.dx + 3, c.dy - 3, c.dx + r, c.dy)
        ..quadraticBezierTo(c.dx + 3, c.dy + 3, c.dx, c.dy + r)
        ..quadraticBezierTo(c.dx - 3, c.dy + 3, c.dx - r, c.dy)
        ..quadraticBezierTo(c.dx - 3, c.dy - 3, c.dx, c.dy - r)
        ..close(),
      Paint()..color = gold,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(BrandMarkPainter oldDelegate) => false;
}
