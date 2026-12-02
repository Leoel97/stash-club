import 'dart:math' as math;

import 'package:flutter/material.dart';

/// La nostra mappa stilizzata dello stato (disegno originale, non la mappa
/// del gioco), in stile cartina: terra verde salvia, mare azzurro, zone
/// urbane grigie con reticolo, strade crema, nomi con alone chiaro.
/// Coordinate di riferimento 390×844, scalate alla dimensione reale.
class StateMapPainter extends CustomPainter {
  const StateMapPainter();

  static const baseSize = Size(390, 844);

  static Path get mainland => Path()
    ..moveTo(0, 0)
    ..lineTo(286, 0)
    ..cubicTo(298, 70, 282, 150, 300, 230)
    ..cubicTo(316, 310, 286, 372, 296, 446)
    ..cubicTo(304, 516, 280, 566, 238, 594)
    ..cubicTo(200, 620, 160, 602, 128, 642)
    ..cubicTo(98, 680, 50, 676, 0, 694)
    ..close();

  static Path get beach => Path()
    ..moveTo(322, 318)
    ..cubicTo(336, 392, 334, 476, 320, 556)
    ..lineTo(311, 554)
    ..cubicTo(324, 476, 326, 394, 313, 320)
    ..close();

  static Path get city => Path()
    ..moveTo(186, 392)
    ..lineTo(292, 392)
    ..cubicTo(296, 446, 290, 520, 270, 566)
    ..cubicTo(250, 590, 214, 596, 190, 582)
    ..close();

  static Path get town => Path()
    ..moveTo(196, 250)
    ..cubicTo(226, 240, 262, 250, 270, 280)
    ..cubicTo(276, 304, 244, 318, 214, 310)
    ..cubicTo(192, 302, 182, 270, 196, 250)
    ..close();

  static Path get marsh => Path()
    ..moveTo(0, 470)
    ..cubicTo(60, 450, 110, 500, 120, 560)
    ..cubicTo(125, 610, 70, 650, 0, 660)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / baseSize.width, size.height / baseSize.height);

    const water = Color(0xFF3F8DA8);
    const shallows = Color(0xFF68B4C5);
    const land = Color(0xFF86AD8F);
    const forest = Color(0xFF6F977C);
    const urban = Color(0xFFAEB3BA);
    const sand = Color(0xFFE0D6AE);

    canvas.drawRect(Offset.zero & baseSize, Paint()..color = water);

    // Fondali chiari lungo la costa.
    final shallow = Paint()
      ..color = shallows
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(mainland, shallow..strokeWidth = 18);
    canvas.drawPath(beach, shallow..strokeWidth = 10);

    // Terraferma con bordo sabbia.
    canvas.drawPath(mainland, Paint()..color = land);
    canvas.drawPath(mainland, Paint()
      ..color = const Color(0xFFD9CFA6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4);

    // Rilievo leggero.
    canvas.save();
    canvas.clipPath(mainland);
    final light = Paint()..color = Colors.white.withValues(alpha: .06);
    final dark = Paint()..color = Colors.black.withValues(alpha: .05);
    for (double y = 0; y < 700; y += 40) {
      for (double x = 0; x < 320; x += 40) {
        canvas.drawCircle(Offset(x + 10, y + 12), 7, light);
        canvas.drawCircle(Offset(x + 30, y + 30), 9, dark);
      }
    }
    canvas.restore();

    // Boschi.
    final woods = Paint()..color = forest;
    canvas.drawPath(Path()..moveTo(40, 40)..cubicTo(90, 20, 140, 60, 120, 100)..cubicTo(100, 130, 50, 120, 30, 90)..close(), woods);
    canvas.drawPath(Path()..moveTo(200, 60)..cubicTo(240, 50, 270, 90, 250, 120)..cubicTo(230, 140, 200, 120, 196, 96)..close(), woods);
    canvas.drawPath(Path()..moveTo(60, 330)..cubicTo(90, 320, 110, 360, 90, 380)..cubicTo(70, 395, 48, 370, 52, 350)..close(), woods);

    // Palude con tratteggio.
    canvas.drawPath(marsh, Paint()..color = const Color(0xFF79A38E));
    canvas.save();
    canvas.clipPath(marsh);
    final hatch = Paint()
      ..color = const Color(0x80245C48)
      ..strokeWidth = .8;
    for (double y = 450; y < 670; y += 7) {
      for (double x = 0; x < 130; x += 7) {
        canvas.drawLine(Offset(x + 1, y + 5), Offset(x + 4, y + 5), hatch);
        canvas.drawLine(Offset(x + 4, y + 2), Offset(x + 6, y + 2), hatch);
      }
    }
    canvas.restore();

    // Lago.
    final lake = Rect.fromCenter(center: const Offset(128, 300), width: 104, height: 76);
    canvas.drawOval(lake, Paint()..color = const Color(0xFF4E9DB6));
    canvas.drawOval(lake, Paint()
      ..color = shallows
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3);

    // Zone urbane con reticolo stradale.
    for (final area in [city, town]) {
      canvas.drawPath(area, Paint()..color = urban);
      canvas.save();
      canvas.clipPath(area);
      final grid = Paint()
        ..color = Colors.white.withValues(alpha: .6)
        ..strokeWidth = .8;
      final b = area.getBounds();
      for (var x = b.left; x < b.right; x += 8) {
        canvas.drawLine(Offset(x, b.top), Offset(x, b.bottom), grid);
      }
      for (var y = b.top; y < b.bottom; y += 8) {
        canvas.drawLine(Offset(b.left, y), Offset(b.right, y), grid);
      }
      canvas.restore();
    }
    canvas.drawPath(Path()..moveTo(228, 448)..cubicTo(240, 444, 252, 452, 250, 466)..cubicTo(248, 476, 234, 478, 226, 470)..close(),
        Paint()..color = const Color(0xFF7FA88A));

    // Lungomare e isole.
    canvas.drawPath(beach, Paint()..color = sand);
    final keyLand = Paint()..color = land;
    final keySand = Paint()
      ..color = sand
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (final k in const [
      [118.0, 724.0, 14.0, 6.0], [152.0, 742.0, 12.0, 5.0], [190.0, 756.0, 16.0, 6.0],
      [232.0, 768.0, 12.0, 5.0], [272.0, 782.0, 15.0, 6.0], [318.0, 800.0, 20.0, 7.0],
    ]) {
      final r = Rect.fromCenter(center: Offset(k[0], k[1]), width: k[2] * 2, height: k[3] * 2);
      canvas.drawOval(r, keySand);
      canvas.drawOval(r, keyLand);
    }

    // Confini di contea tratteggiati.
    _dashed(canvas, Path()..moveTo(0, 250)..cubicTo(90, 236, 190, 268, 292, 236), const Color(0x59283732));
    _dashed(canvas, Path()..moveTo(146, 0)..cubicTo(158, 150, 136, 290, 176, 460), const Color(0x59283732));

    // Strade principali (bordo + riempimento) e secondarie.
    final majors = Path()
      ..moveTo(20, 120)..cubicTo(100, 140, 170, 110, 250, 160)..cubicTo(280, 180, 288, 260, 240, 330)..cubicTo(210, 380, 230, 430, 250, 470)
      ..moveTo(250, 470)..cubicTo(262, 520, 250, 560, 236, 590)
      ..moveTo(150, 470)..cubicTo(200, 476, 260, 470, 300, 476)
      ..moveTo(120, 560)..cubicTo(160, 600, 200, 640, 196, 700)..cubicTo(190, 730, 160, 740, 118, 724)
      ..moveTo(30, 380)..cubicTo(90, 360, 140, 380, 186, 420);
    canvas.drawPath(majors, Paint()
      ..color = const Color(0xFFBFB290)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.6
      ..strokeCap = StrokeCap.round);
    canvas.drawPath(majors, Paint()
      ..color = const Color(0xFFF6EED3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round);
    canvas.drawPath(
        Path()
          ..moveTo(60, 60)..cubicTo(80, 160, 70, 240, 90, 300)
          ..moveTo(180, 330)..cubicTo(150, 360, 120, 420, 110, 470)
          ..moveTo(10, 300)..cubicTo(40, 310, 70, 290, 80, 300)
          ..moveTo(296, 446)..cubicTo(310, 440, 318, 446, 322, 450),
        Paint()
          ..color = Colors.white.withValues(alpha: .75)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..strokeCap = StrokeCap.round);

    // Nomi.
    _label(canvas, 'LEONARD COUNTY', const Offset(30, 192), 9);
    _label(canvas, 'KELLY COUNTY', const Offset(190, 182), 9);
    _label(canvas, 'GRASSRIVERS', const Offset(24, 552), 9);
    _label(canvas, 'KEYS', const Offset(150, 782), 9);
    _label(canvas, 'Vice City', const Offset(204, 418), 14, weight: FontWeight.w800, spacing: 0);
    canvas.save();
    canvas.translate(343, 410);
    canvas.rotate(math.pi / 2);
    _label(canvas, 'VICE BEACH', Offset.zero, 8);
    canvas.restore();

    canvas.restore();
  }

  void _dashed(Canvas canvas, Path path, Color color) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (final m in path.computeMetrics()) {
      for (double d = 0; d < m.length; d += 8) {
        canvas.drawPath(m.extractPath(d, math.min(d + 4, m.length)), p);
      }
    }
  }

  void _label(Canvas canvas, String text, Offset at, double size, {FontWeight weight = FontWeight.w700, double spacing = 1.6}) {
    TextPainter tp(Paint? stroke) => TextPainter(
          text: TextSpan(
            text: text,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: size,
              fontWeight: weight,
              letterSpacing: spacing,
              foreground: stroke,
              color: stroke == null ? const Color(0xFF22302D) : null,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
    // Alone chiaro attorno alle lettere, poi il testo scuro sopra.
    tp(Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = size > 10 ? 3 : 2.6
          ..strokeJoin = StrokeJoin.round
          ..color = const Color(0xFFF4F1E6))
        .paint(canvas, at);
    tp(null).paint(canvas, at);
  }

  @override
  bool shouldRepaint(StateMapPainter oldDelegate) => false;
}
