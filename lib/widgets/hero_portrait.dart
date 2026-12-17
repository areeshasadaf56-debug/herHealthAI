import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The home hero's portrait: a woman in profile, eyes closed, a pink
/// blossom in her long hair. Drawn entirely in code.
///
/// It replaces `hero_lady.png`, a 622 px bitmap that went soft once it was
/// stretched across a tablet or desktop hero card. Paths stay sharp at every
/// size and pixel density.
///
/// The drawing faces the leading edge (left in LTR). Pass [mirror] to flip
/// it for RTL so she still faces the greeting.
class HeroPortrait extends StatelessWidget {
  final bool mirror;
  final double? width;
  final double? height;

  const HeroPortrait({super.key, this.mirror = false, this.width, this.height});

  @override
  Widget build(BuildContext context) {
    Widget art = CustomPaint(
      size: Size(width ?? 0, height ?? 0),
      painter: const HeroPortraitPainter(),
    );
    if (mirror) art = Transform.flip(flipX: true, child: art);
    return ExcludeSemantics(
      child: SizedBox(width: width, height: height, child: art),
    );
  }
}

/// Paints the portrait in a 600 × 520 design box (hair and shoulders run
/// on below it, so a tall canvas is still filled).
///
/// It is scaled by width so her whole head always fits: the tip of her
/// nose sits 30% in from the leading edge (clear of the hero card's fade)
/// and the back of her hair reaches the trailing edge.
class HeroPortraitPainter extends CustomPainter {
  const HeroPortraitPainter();

  static const Size design = Size(600, 520);

  // Palette, tuned to sit on the plum hero gradient.
  static const _hairDeep = Color(0xFF2B1622);
  static const _hair = Color(0xFF45232F);
  static const _hairLight = Color(0xFF7A4A45);
  static const _hairShine = Color(0xFFA9715F);
  static const _skinLight = Color(0xFFF6D9D8);
  static const _skin = Color(0xFFEBC0C4);
  static const _skinShade = Color(0xFFC995A6);
  static const _line = Color(0xFF6E3A4E);
  static const _lip = Color(0xFFD9879A);
  static const _petal = Color(0xFFF8D5E1);
  static const _petalDeep = Color(0xFFE9A9C0);
  static const _gold = Color(0xFFE2B866);
  static const _dress = Color(0xFFD9B3CF);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    const nose = 170.0, hairBack = 570.0;
    final s = size.width * 0.7 / (hairBack - nose);
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.translate(size.width * 0.3 - nose * s, 0);
    canvas.scale(s);

    _backHair(canvas);
    _shoulders(canvas);
    _neck(canvas);
    _face(canvas);
    _frontHair(canvas);
    _ear(canvas);
    _features(canvas);
    _strands(canvas);
    _blossom(canvas, const Offset(432, 178), 46);
    _sparkles(canvas);

    canvas.restore();
  }

  // Hair falling behind the head and down past the shoulders.
  void _backHair(Canvas canvas) {
    final path = Path()
      ..moveTo(262, 92)
      ..cubicTo(300, 30, 420, 18, 492, 70)
      ..cubicTo(566, 124, 560, 220, 584, 300)
      ..cubicTo(604, 370, 640, 440, 640, 560)
      ..lineTo(660, 900)
      ..lineTo(330, 900)
      ..cubicTo(360, 470, 372, 420, 360, 360)
      ..cubicTo(346, 300, 300, 260, 262, 92)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomRight,
          colors: [_hair, _hairDeep],
        ).createShader(const Rect.fromLTWH(260, 20, 360, 520)),
    );
    // A long lock that falls in front of the shoulder, on the face side.
    final lock = Path()
      ..moveTo(300, 330)
      ..cubicTo(282, 380, 236, 420, 236, 470)
      ..cubicTo(236, 500, 250, 520, 256, 540)
      ..lineTo(300, 540)
      ..cubicTo(292, 500, 306, 460, 330, 420)
      ..cubicTo(346, 392, 340, 356, 322, 330)
      ..close();
    canvas.drawPath(lock, Paint()..color = _hairDeep);
  }

  void _shoulders(Canvas canvas) {
    final path = Path()
      ..moveTo(140, 900)
      ..lineTo(164, 590)
      ..cubicTo(190, 480, 262, 448, 330, 442)
      ..cubicTo(410, 436, 490, 456, 540, 500)
      ..cubicTo(580, 540, 604, 610, 620, 700)
      ..lineTo(640, 900)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_dress, Color(0xFFB993B4)],
        ).createShader(const Rect.fromLTWH(140, 436, 500, 200)),
    );
  }

  void _neck(Canvas canvas) {
    final path = Path()
      ..moveTo(280, 318)
      ..cubicTo(290, 370, 294, 410, 286, 450)
      ..cubicTo(330, 466, 382, 462, 404, 446)
      ..cubicTo(388, 404, 376, 364, 380, 296)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_skin, _skinShade],
        ).createShader(const Rect.fromLTWH(280, 320, 130, 180)),
    );
    // Shadow under the jaw.
    final shade = Path()
      ..moveTo(282, 336)
      ..cubicTo(316, 372, 352, 372, 376, 350)
      ..lineTo(374, 318)
      ..cubicTo(340, 336, 308, 344, 282, 336)
      ..close();
    canvas.drawPath(
      shade,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            _skinShade.withValues(alpha: 0.85),
            _skinShade.withValues(alpha: 0.0),
          ],
        ).createShader(const Rect.fromLTWH(280, 320, 100, 56)),
    );
    // Collarbone hint.
    canvas.drawPath(
      Path()
        ..moveTo(300, 458)
        ..quadraticBezierTo(330, 450, 356, 458),
      _stroke(_skinShade, 2.2),
    );
  }

  // Profile: forehead, brow, nose, lips, chin and jaw, closed at the back
  // of the skull (which the hair covers).
  Path get _facePath => Path()
    ..moveTo(258, 96)
    ..cubicTo(236, 112, 224, 140, 222, 168)
    ..cubicTo(221, 180, 226, 188, 224, 196)
    ..cubicTo(214, 214, 190, 236, 176, 252)
    ..cubicTo(170, 259, 174, 266, 184, 267)
    ..cubicTo(190, 268, 194, 270, 192, 276)
    ..cubicTo(184, 282, 180, 288, 186, 292)
    ..cubicTo(190, 295, 192, 298, 190, 302)
    ..cubicTo(184, 308, 186, 316, 194, 320)
    ..cubicTo(198, 324, 198, 330, 202, 338)
    ..cubicTo(210, 352, 236, 356, 262, 350)
    ..cubicTo(300, 342, 336, 322, 352, 296)
    ..cubicTo(374, 250, 360, 150, 330, 100)
    ..close();

  void _face(Canvas canvas) {
    canvas.drawPath(
      _facePath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [_skinLight, _skin, _skinShade],
          stops: [0.0, 0.55, 1.0],
        ).createShader(const Rect.fromLTWH(170, 90, 200, 270)),
    );
    // Soft blush on the cheek.
    canvas.drawCircle(
      const Offset(256, 262),
      34,
      Paint()
        ..shader =
            RadialGradient(
              colors: [
                _lip.withValues(alpha: 0.45),
                _lip.withValues(alpha: 0.0),
              ],
            ).createShader(
              Rect.fromCircle(center: const Offset(256, 262), radius: 34),
            ),
    );
  }

  void _ear(Canvas canvas) {
    final ear = Path()
      ..moveTo(330, 236)
      ..cubicTo(350, 226, 364, 248, 358, 272)
      ..cubicTo(354, 290, 340, 298, 330, 290)
      ..cubicTo(324, 272, 324, 252, 330, 236)
      ..close();
    canvas.drawPath(ear, Paint()..color = _skin);
    canvas.drawPath(
      Path()
        ..moveTo(338, 248)
        ..quadraticBezierTo(350, 256, 342, 278),
      _stroke(_skinShade, 2.4),
    );
  }

  // Hair over the crown, framing the forehead and sweeping back behind
  // the ear.
  void _frontHair(Canvas canvas) {
    final path = Path()
      ..moveTo(252, 104)
      ..cubicTo(262, 60, 330, 36, 392, 48)
      ..cubicTo(452, 60, 500, 110, 500, 180)
      ..cubicTo(500, 250, 470, 300, 440, 350)
      ..cubicTo(424, 378, 404, 392, 390, 372)
      ..cubicTo(380, 356, 370, 336, 356, 322)
      ..cubicTo(342, 304, 336, 270, 334, 226)
      ..cubicTo(316, 206, 312, 170, 300, 140)
      ..cubicTo(290, 118, 270, 110, 252, 104)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_hairLight, _hair, _hairDeep],
          stops: [0.0, 0.45, 1.0],
        ).createShader(const Rect.fromLTWH(250, 40, 260, 430)),
    );
    // Hairline wisps over the temple.
    canvas.drawPath(
      Path()
        ..moveTo(256, 104)
        ..cubicTo(274, 112, 290, 128, 296, 152),
      _stroke(_hair, 3),
    );
  }

  void _features(Canvas canvas) {
    // Brow: a tapered stroke, full at the inner end.
    canvas.drawPath(
      Path()
        ..moveTo(228, 181)
        ..cubicTo(244, 166, 266, 163, 286, 171)
        ..cubicTo(266, 168, 246, 171, 231, 183)
        ..close(),
      Paint()..color = _hair,
    );
    // Closed eye: a thin crescent along the lid.
    canvas.drawPath(
      Path()
        ..moveTo(234, 204)
        ..cubicTo(246, 216, 264, 217, 278, 205)
        ..cubicTo(264, 213, 246, 212, 234, 204)
        ..close(),
      Paint()..color = _line,
    );
    canvas.drawPath(
      Path()
        ..moveTo(234, 204)
        ..cubicTo(246, 216, 264, 217, 278, 205),
      _stroke(_line, 2.0),
    );
    // Lashes fanning down and towards the nose, longest in the middle.
    for (final (x, y, dx, dy) in const [
      (240.0, 209.0, -7.0, 6.0),
      (247.0, 212.0, -7.0, 9.0),
      (254.0, 213.5, -5.0, 10.0),
      (261.0, 213.5, -3.0, 9.0),
      (268.0, 211.5, -1.0, 7.0),
    ]) {
      canvas.drawPath(
        Path()
          ..moveTo(x, y)
          ..quadraticBezierTo(x + dx * 0.2, y + dy * 0.8, x + dx, y + dy),
        _stroke(_line, 1.6),
      );
    }
    // Nostril.
    canvas.drawPath(
      Path()
        ..moveTo(196, 258)
        ..quadraticBezierTo(204, 262, 200, 266),
      _stroke(_skinShade, 2.2),
    );
    // Lips: a deeper upper lip and a fuller, lighter lower lip.
    canvas.drawPath(
      Path()
        ..moveTo(189, 277)
        ..cubicTo(195, 273, 204, 276, 209, 285)
        ..cubicTo(202, 288, 194, 288, 186, 290)
        ..cubicTo(184, 285, 185, 280, 189, 277)
        ..close(),
      Paint()..color = const Color(0xFFC86F88),
    );
    canvas.drawPath(
      Path()
        ..moveTo(187, 291)
        ..cubicTo(196, 290, 204, 290, 208, 287)
        ..cubicTo(207, 298, 197, 304, 190, 301)
        ..cubicTo(191, 297, 189, 294, 187, 291)
        ..close(),
      Paint()..color = _lip,
    );
    canvas.drawPath(
      Path()
        ..moveTo(193, 295)
        ..quadraticBezierTo(198, 294, 201, 295.5),
      _stroke(Colors.white.withValues(alpha: 0.35), 1.2),
    );
  }

  // Fine highlight strands for texture and a few loose waves.
  void _strands(Canvas canvas) {
    final shine = _stroke(_hairShine.withValues(alpha: 0.55), 2.0);
    final soft = _stroke(_hairLight.withValues(alpha: 0.6), 1.6);
    final strands = <Path>[
      Path()
        ..moveTo(290, 70)
        ..cubicTo(360, 50, 450, 90, 476, 190),
      Path()
        ..moveTo(320, 60)
        ..cubicTo(410, 70, 480, 150, 470, 250),
      Path()
        ..moveTo(470, 250)
        ..cubicTo(462, 300, 436, 340, 420, 372),
      Path()
        ..moveTo(300, 100)
        ..cubicTo(340, 120, 370, 180, 380, 240),
      Path()
        ..moveTo(500, 140)
        ..cubicTo(540, 220, 560, 320, 580, 420),
      Path()
        ..moveTo(520, 110)
        ..cubicTo(560, 170, 566, 260, 600, 340),
    ];
    for (var i = 0; i < strands.length; i++) {
      canvas.drawPath(strands[i], i.isEven ? shine : soft);
    }
  }

  void _blossom(Canvas canvas, Offset c, double r) {
    const petals = 6;
    final petalPaint = Paint()
      ..shader = RadialGradient(
        colors: const [_petal, _petal, _petalDeep],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(Rect.fromCircle(center: c, radius: r));
    final vein = _stroke(_petalDeep.withValues(alpha: 0.8), 1.2);
    for (var i = 0; i < petals; i++) {
      final a = -math.pi / 2 + i * 2 * math.pi / petals + 0.18;
      final tip = c + Offset(math.cos(a), math.sin(a)) * r;
      final side = Offset(math.cos(a + math.pi / 2), math.sin(a + math.pi / 2));
      final mid = c + Offset(math.cos(a), math.sin(a)) * r * 0.55;
      // A notch at the tip, like a cherry blossom petal.
      final notch = c + Offset(math.cos(a), math.sin(a)) * r * 0.86;
      final petal = Path()
        ..moveTo(c.dx, c.dy)
        ..quadraticBezierTo(
          (mid + side * r * 0.42).dx,
          (mid + side * r * 0.42).dy,
          (tip + side * r * 0.16).dx,
          (tip + side * r * 0.16).dy,
        )
        ..lineTo(notch.dx, notch.dy)
        ..lineTo((tip - side * r * 0.16).dx, (tip - side * r * 0.16).dy)
        ..quadraticBezierTo(
          (mid - side * r * 0.42).dx,
          (mid - side * r * 0.42).dy,
          c.dx,
          c.dy,
        )
        ..close();
      canvas.drawPath(petal, petalPaint);
      canvas.drawLine(c, c + (notch - c) * 0.7, vein);
    }
    canvas.drawCircle(c, r * 0.16, Paint()..color = _gold);
    final stamen = Paint()..color = const Color(0xFFC98A3A);
    for (var i = 0; i < 8; i++) {
      final a = i * math.pi / 4;
      canvas.drawCircle(
        c + Offset(math.cos(a), math.sin(a)) * r * 0.24,
        r * 0.04,
        stamen,
      );
    }
  }

  void _sparkles(Canvas canvas) {
    final p = Paint()..color = _gold.withValues(alpha: 0.85);
    for (final (o, r) in const [
      (Offset(520, 70), 5.0),
      (Offset(560, 200), 3.5),
      (Offset(380, 20), 3.0),
    ]) {
      final star = Path()
        ..moveTo(o.dx, o.dy - r * 2)
        ..quadraticBezierTo(o.dx, o.dy, o.dx + r * 2, o.dy)
        ..quadraticBezierTo(o.dx, o.dy, o.dx, o.dy + r * 2)
        ..quadraticBezierTo(o.dx, o.dy, o.dx - r * 2, o.dy)
        ..quadraticBezierTo(o.dx, o.dy, o.dx, o.dy - r * 2)
        ..close();
      canvas.drawPath(star, p);
    }
  }

  static Paint _stroke(Color color, double width) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  @override
  bool shouldRepaint(HeroPortraitPainter oldDelegate) => false;
}
