import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// The app's small illustrations, drawn in code.
///
/// They used to be PNGs cut from low-resolution mockup screenshots, which
/// looked soft and smeared once stretched to card size. Vector paths stay
/// sharp at every screen density and follow the palette.
enum BrandArtKind { pcosUterus, endoBloom, endoRibbon, learnDrop, learnLeaf }

/// Maps the old asset paths to the vector art, so call sites keep passing
/// a single string. Unknown paths fall back to [Image.asset].
Widget brandImage(
  String path, {
  double? width,
  double? height,
  BoxFit fit = BoxFit.contain,
}) {
  final kind = switch (path) {
    'assets/brand/pcos_uterus.png' => BrandArtKind.pcosUterus,
    'assets/brand/endo_bloom.png' => BrandArtKind.endoBloom,
    'assets/brand/endo_ribbon.png' => BrandArtKind.endoRibbon,
    'assets/brand/learn_drop.png' => BrandArtKind.learnDrop,
    'assets/brand/learn_leaf.png' => BrandArtKind.learnLeaf,
    _ => null,
  };
  if (kind == null) {
    return Image.asset(
      path,
      width: width,
      height: height,
      fit: fit,
      filterQuality: FilterQuality.high,
      excludeFromSemantics: true,
    );
  }
  return BrandArt(kind, width: width, height: height, fit: fit);
}

class BrandArt extends StatelessWidget {
  final BrandArtKind kind;
  final double? width;
  final double? height;
  final BoxFit fit;

  const BrandArt(
    this.kind, {
    super.key,
    this.width,
    this.height,
    this.fit = BoxFit.contain,
  });

  /// The drawing's own aspect, in design units.
  Size get _design => switch (kind) {
    BrandArtKind.pcosUterus || BrandArtKind.endoBloom => const Size(220, 140),
    BrandArtKind.endoRibbon => const Size(120, 160),
    BrandArtKind.learnDrop || BrandArtKind.learnLeaf => const Size(120, 120),
  };

  /// Drop and leaf fill their tile like a photo would.
  bool get _fillsTile =>
      kind == BrandArtKind.learnDrop || kind == BrandArtKind.learnLeaf;

  @override
  Widget build(BuildContext context) {
    final painter = _BrandArtPainter(kind);
    if (_fillsTile && fit == BoxFit.cover) {
      return SizedBox(
        width: width,
        height: height,
        child: CustomPaint(painter: painter, size: Size.infinite),
      );
    }
    return SizedBox(
      width: width,
      height: height,
      child: FittedBox(
        fit: fit,
        child: SizedBox.fromSize(
          size: _design,
          child: CustomPaint(painter: painter),
        ),
      ),
    );
  }
}

class _BrandArtPainter extends CustomPainter {
  final BrandArtKind kind;
  const _BrandArtPainter(this.kind);

  @override
  void paint(Canvas canvas, Size size) {
    switch (kind) {
      case BrandArtKind.pcosUterus:
        _uterus(canvas, size, flowers: false);
      case BrandArtKind.endoBloom:
        _uterus(canvas, size, flowers: true);
      case BrandArtKind.endoRibbon:
        _ribbon(canvas, size);
      case BrandArtKind.learnDrop:
        _tile(canvas, size);
        _drop(canvas, size);
      case BrandArtKind.learnLeaf:
        _tile(canvas, size);
        _sprig(
          canvas,
          Offset(size.width * 0.28, size.height * 0.95),
          size.shortestSide * 0.85,
          -1.05,
          AppColors.lavenderDeep,
        );
        _sprig(
          canvas,
          Offset(size.width * 0.75, size.height * 1.02),
          size.shortestSide * 0.5,
          -1.9,
          AppColors.dustyRose,
        );
    }
  }

  // ---- Uterus (PCOS) and uterus with blossoms (endometriosis) ----

  void _uterus(Canvas canvas, Size s, {required bool flowers}) {
    final sx = s.width / 220, sy = s.height / 140;
    canvas.save();
    canvas.scale(sx, sy);

    final body = flowers ? const Color(0xFFF0A9BC) : const Color(0xFFEFA3B8);
    final deep = flowers ? const Color(0xFFD9748F) : const Color(0xFFD06A88);
    final inner = const Color(0xFFFFE4EB);

    if (flowers) {
      _blossomBranch(canvas, const Offset(18, 118), -0.4);
      _blossomBranch(canvas, const Offset(202, 118), math.pi + 0.4);
    }

    // Fallopian tubes: from the top corners of the body, arching out and
    // curling down to the fimbriae.
    final tube = Paint()
      ..color = body
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round;
    final tubeEdge = Paint()
      ..color = deep
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round;
    for (final side in [-1.0, 1.0]) {
      final p = Path()
        ..moveTo(110 + side * 30, 34)
        ..cubicTo(110 + side * 52, 16, 110 + side * 82, 14, 110 + side * 92, 36)
        ..quadraticBezierTo(110 + side * 98, 52, 110 + side * 86, 62);
      canvas.drawPath(p, tubeEdge);
      canvas.drawPath(p, tube);
      // Fimbriae: three little fingers.
      final f = Paint()
        ..color = deep
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < 3; i++) {
        final a = 1.2 + i * 0.45;
        final o = Offset(110 + side * 86, 62);
        canvas.drawLine(
          o,
          o + Offset(side * math.cos(a) * 9, math.sin(a) * 9),
          f,
        );
      }
      // Ovary.
      final ov = Rect.fromCenter(
        center: Offset(110 + side * 66, 70),
        width: 30,
        height: 22,
      );
      canvas.drawOval(ov, Paint()..color = const Color(0xFFF6C6D3));
      canvas.drawOval(
        ov,
        Paint()
          ..color = deep
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      // Follicles: the "string of pearls" for PCOS, one for endo.
      final dots = flowers ? 1 : 4;
      for (var i = 0; i < dots; i++) {
        final a = i * (2 * math.pi / dots);
        canvas.drawCircle(
          ov.center + Offset(math.cos(a) * 7, math.sin(a) * 4.5),
          3,
          Paint()..color = Colors.white.withValues(alpha: 0.9),
        );
      }
    }

    // Body: a soft inverted pear narrowing to the cervix.
    final b = Path()
      ..moveTo(78, 34)
      ..quadraticBezierTo(110, 22, 142, 34)
      ..cubicTo(146, 62, 132, 86, 122, 98)
      ..lineTo(122, 126)
      ..quadraticBezierTo(110, 132, 98, 126)
      ..lineTo(98, 98)
      ..cubicTo(88, 86, 74, 62, 78, 34)
      ..close();
    canvas.drawPath(
      b,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [body, deep],
        ).createShader(const Rect.fromLTWH(70, 20, 80, 115)),
    );
    canvas.drawPath(
      b,
      Paint()
        ..color = deep
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeJoin = StrokeJoin.round,
    );
    // Cavity.
    final c = Path()
      ..moveTo(92, 42)
      ..quadraticBezierTo(110, 36, 128, 42)
      ..quadraticBezierTo(120, 70, 112, 90)
      ..lineTo(112, 120)
      ..lineTo(108, 120)
      ..lineTo(108, 90)
      ..quadraticBezierTo(100, 70, 92, 42)
      ..close();
    canvas.drawPath(c, Paint()..color = inner);
    canvas.restore();
  }

  void _blossomBranch(Canvas canvas, Offset root, double angle) {
    final stem = Paint()
      ..color = AppColors.dustyRose.withValues(alpha: 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    final dir = Offset(math.cos(angle), math.sin(angle));
    final tip = root + dir * 70;
    canvas.drawLine(root, tip, stem);
    for (final t in [0.45, 1.0]) {
      final c = Offset.lerp(root, tip, t)!;
      _blossom(canvas, c, t == 1.0 ? 11 : 8);
    }
    _leaf(
      canvas,
      Offset.lerp(root, tip, 0.25)!,
      14,
      angle - 0.9,
      AppColors.rosePink,
    );
  }

  void _blossom(Canvas canvas, Offset c, double r) {
    final petal = Paint()..color = const Color(0xFFF7C9D5);
    final edge = Paint()
      ..color = AppColors.dustyRose.withValues(alpha: 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9;
    for (var i = 0; i < 5; i++) {
      final a = -math.pi / 2 + i * 2 * math.pi / 5;
      final o = c + Offset(math.cos(a), math.sin(a)) * r * 0.55;
      final rect = Rect.fromCenter(
        center: o,
        width: r * 0.95,
        height: r * 0.95,
      );
      canvas.drawOval(rect, petal);
      canvas.drawOval(rect, edge);
    }
    canvas.drawCircle(c, r * 0.22, Paint()..color = AppColors.highlight);
  }

  // ---- Awareness ribbon (endometriosis is yellow, but the app's
  // palette uses plum, matching the mockup) ----

  void _ribbon(Canvas canvas, Size s) {
    final sx = s.width / 120, sy = s.height / 160;
    canvas.save();
    canvas.scale(sx, sy);
    const light = Color(0xFF9B6FB8);
    const dark = Color(0xFF6E4590);
    final band = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 18
      ..strokeCap = StrokeCap.butt
      ..strokeJoin = StrokeJoin.round;

    // Back tail: top-right loop down to bottom-left.
    final back = Path()
      ..moveTo(60, 74)
      ..cubicTo(82, 50, 86, 14, 60, 14)
      ..moveTo(60, 74)
      ..lineTo(26, 146);
    canvas.drawPath(back, band..color = dark);
    // Front tail: top-left loop down to bottom-right, over the back.
    final front = Path()
      ..moveTo(60, 14)
      ..cubicTo(34, 14, 38, 50, 60, 74)
      ..lineTo(94, 146);
    canvas.drawPath(front, band..color = light);
    // Tail cuts (swallowtail notches) in the background colour of tiles.
    final notch = Paint()..color = AppColors.blushPink;
    for (final p in [const Offset(26, 146), const Offset(94, 146)]) {
      canvas.drawPath(
        Path()
          ..moveTo(p.dx - 9, p.dy + 4)
          ..lineTo(p.dx, p.dy - 6)
          ..lineTo(p.dx + 9, p.dy + 4)
          ..close(),
        notch,
      );
    }
    // Soft highlight down the front band.
    canvas.drawPath(
      Path()
        ..moveTo(52, 20)
        ..cubicTo(42, 26, 46, 52, 62, 70),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();
  }

  // ---- Learn tiles ----

  void _tile(Canvas canvas, Size s) {
    final r = Offset.zero & s;
    canvas.drawRect(
      r,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFF6E7F0), Color(0xFFE6D6EE)],
        ).createShader(r),
    );
    // A couple of soft blobs for depth.
    canvas.drawCircle(
      Offset(s.width * 0.85, s.height * 0.15),
      s.shortestSide * 0.35,
      Paint()..color = Colors.white.withValues(alpha: 0.35),
    );
    canvas.drawCircle(
      Offset(s.width * 0.1, s.height * 0.9),
      s.shortestSide * 0.3,
      Paint()..color = AppColors.lavenderDusty.withValues(alpha: 0.18),
    );
  }

  void _drop(Canvas canvas, Size s) {
    final h = s.shortestSide * 0.52;
    final w = h * 0.72;
    final c = Offset(s.width / 2, s.height / 2 + h * 0.06);
    final top = c - Offset(0, h / 2);
    final p = Path()
      ..moveTo(top.dx, top.dy)
      ..cubicTo(
        c.dx + w * 0.15,
        top.dy + h * 0.22,
        c.dx + w / 2,
        c.dy,
        c.dx + w / 2,
        c.dy + h * 0.16,
      )
      ..arcToPoint(
        Offset(c.dx - w / 2, c.dy + h * 0.16),
        radius: Radius.circular(w / 2),
        clockwise: true,
      )
      ..cubicTo(
        c.dx - w / 2,
        c.dy,
        c.dx - w * 0.15,
        top.dy + h * 0.22,
        top.dx,
        top.dy,
      )
      ..close();
    canvas.drawShadow(p, AppColors.plum, 4, false);
    canvas.drawPath(
      p,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFA77CC4), Color(0xFF5B2C5F)],
        ).createShader(p.getBounds()),
    );
    // Glossy highlight.
    canvas.drawOval(
      Rect.fromCenter(
        center: c + Offset(-w * 0.2, h * 0.08),
        width: w * 0.16,
        height: h * 0.26,
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.55),
    );
    // Little leaves at the base.
    _leaf(
      canvas,
      Offset(s.width * 0.22, s.height * 0.98),
      s.shortestSide * 0.3,
      -1.2,
      AppColors.lavenderDeep.withValues(alpha: 0.55),
    );
    _leaf(
      canvas,
      Offset(s.width * 0.82, s.height * 1.0),
      s.shortestSide * 0.26,
      -2.0,
      AppColors.dustyRose.withValues(alpha: 0.55),
    );
  }

  void _sprig(Canvas canvas, Offset root, double len, double angle, Color c) {
    final dir = Offset(math.cos(angle), math.sin(angle));
    final tip = root + dir * len;
    final ctrl =
        Offset.lerp(root, tip, 0.5)! + Offset(-dir.dy, dir.dx) * len * 0.12;
    final stem = Path()
      ..moveTo(root.dx, root.dy)
      ..quadraticBezierTo(ctrl.dx, ctrl.dy, tip.dx, tip.dy);
    canvas.drawPath(
      stem,
      Paint()
        ..color = c.withValues(alpha: 0.8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.2, len / 70)
        ..strokeCap = StrokeCap.round,
    );
    final metric = stem.computeMetrics().first;
    const n = 5;
    for (var i = 1; i <= n; i++) {
      final t = metric.getTangentForOffset(metric.length * i / (n + 0.4))!;
      final a = math.atan2(t.vector.dy, t.vector.dx);
      final size = len * (0.34 - i * 0.03);
      _leaf(canvas, t.position, size, a - 0.75, c.withValues(alpha: 0.75));
      if (i < n) {
        _leaf(
          canvas,
          t.position,
          size * 0.9,
          a + 0.75,
          c.withValues(alpha: 0.6),
        );
      }
    }
    _leaf(canvas, tip, len * 0.2, angle, c.withValues(alpha: 0.8));
  }

  void _leaf(Canvas canvas, Offset base, double len, double angle, Color c) {
    canvas.save();
    canvas.translate(base.dx, base.dy);
    canvas.rotate(angle);
    final w = len * 0.36;
    final p = Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(len * 0.45, -w, len, 0)
      ..quadraticBezierTo(len * 0.45, w, 0, 0)
      ..close();
    canvas.drawPath(p, Paint()..color = c);
    canvas.drawLine(
      Offset.zero,
      Offset(len * 0.85, 0),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.35)
        ..strokeWidth = math.max(0.6, len / 40),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BrandArtPainter old) => old.kind != kind;
}
