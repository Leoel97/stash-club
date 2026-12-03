import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Mappa completa dello stato, disegnata da noi in stile cartina
/// (non è la mappa ufficiale del gioco): entroterra a nord, penisola verso
/// sud con il lago centrale, paludi, Vice City sulla costa est con il
/// lungomare, e le isole Keys in fondo.
/// Coordinate di riferimento 640×900, scalate alla dimensione reale.
class StateMapPainter extends CustomPainter {
  const StateMapPainter();

  static const baseSize = Size(640, 900);

  // Punti di riferimento usati anche dalla schermata (centratura iniziale).
  static const viceCity = Offset(540, 595);

  /// Centri delle regioni con nome, per dare un'etichetta agli spot.
  static const _regionCenters = <String, Offset>{
    'Vice City': Offset(540, 595),
    'Vice Beach': Offset(600, 595),
    'Grassrivers': Offset(460, 660),
    'Leonida Keys': Offset(380, 845),
    'Ambrosia': Offset(330, 190),
    'Port Gellhorn': Offset(120, 270),
    'Mount Kalaga': Offset(470, 110),
  };

  /// Regione del punto [p] (coordinate base 640×900): prima le aree
  /// disegnate (Vice Beach, Vice City, Grassrivers), poi la più vicina.
  static String regionAt(Offset p) {
    if (viceBeach.contains(p)) return 'Vice Beach';
    if (viceCityArea.contains(p)) return 'Vice City';
    if (grassrivers.contains(p)) return 'Grassrivers';
    if (p.dy > 780) return 'Leonida Keys';
    var best = 'Vice City';
    var bestD = double.infinity;
    _regionCenters.forEach((name, c) {
      final d = (c - p).distanceSquared;
      if (d < bestD) {
        bestD = d;
        best = name;
      }
    });
    return best;
  }

  static Path get mainland => Path()
    ..moveTo(0, 0)
    ..lineTo(600, 0)
    ..lineTo(600, 120)
    ..cubicTo(560, 180, 540, 260, 548, 340)
    ..cubicTo(556, 420, 590, 500, 586, 580)
    ..cubicTo(582, 650, 560, 700, 520, 740)
    ..cubicTo(490, 770, 450, 770, 430, 745)
    ..cubicTo(400, 700, 390, 640, 360, 600)
    ..cubicTo(330, 560, 300, 520, 296, 470)
    ..cubicTo(292, 420, 270, 380, 240, 350)
    ..cubicTo(200, 320, 140, 300, 80, 296)
    ..cubicTo(50, 294, 20, 300, 0, 304)
    ..close();

  static Path get viceBeach => Path()
    ..moveTo(604, 500)
    ..cubicTo(612, 560, 610, 630, 598, 690)
    ..lineTo(589, 688)
    ..cubicTo(601, 630, 603, 562, 596, 502)
    ..close();

  static Path get viceCityArea => Path()
    ..moveTo(500, 520)
    ..lineTo(586, 520)
    ..cubicTo(590, 580, 578, 640, 552, 672)
    ..lineTo(500, 662)
    ..close();

  static Path get grassrivers => Path()
    ..moveTo(380, 600)
    ..cubicTo(420, 580, 500, 590, 540, 620)
    ..cubicTo(540, 680, 510, 722, 470, 736)
    ..cubicTo(430, 720, 400, 660, 380, 600)
    ..close();

  static Path blob(Offset c, double rx, double ry, [double wobble = .18]) {
    final p = Path();
    for (var i = 0; i <= 24; i++) {
      final a = i / 24 * math.pi * 2;
      final r = 1 + math.sin(a * 3 + c.dx) * wobble * .5 + math.cos(a * 2 + c.dy) * wobble * .5;
      final pt = Offset(c.dx + math.cos(a) * rx * r, c.dy + math.sin(a) * ry * r);
      i == 0 ? p.moveTo(pt.dx, pt.dy) : p.lineTo(pt.dx, pt.dy);
    }
    return p..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / baseSize.width, size.height / baseSize.height);

    const water = Color(0xFF3F8DA8);
    const shallows = Color(0xFF68B4C5);
    const land = Color(0xFF86AD8F);
    const forest = Color(0xFF6F977C);
    const hills = Color(0xFF7B9A74);
    const urban = Color(0xFFAEB3BA);
    const sand = Color(0xFFE0D6AE);

    canvas.drawRect(Offset.zero & baseSize, Paint()..color = water);

    // Onde leggere sul mare.
    final wave = Paint()
      ..color = Colors.white.withValues(alpha: .05)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (double y = 20; y < baseSize.height; y += 28) {
      for (double x = (y ~/ 28).isEven ? 10 : 24; x < baseSize.width; x += 36) {
        canvas.drawArc(Rect.fromLTWH(x, y, 10, 6), math.pi, math.pi, false, wave);
      }
    }

    // Fondali chiari lungo le coste.
    final shallow = Paint()
      ..color = shallows
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(mainland, shallow..strokeWidth = 22);
    canvas.drawPath(viceBeach, shallow..strokeWidth = 12);

    // Terraferma.
    canvas.drawPath(mainland, Paint()..color = land);
    canvas.drawPath(mainland, Paint()
      ..color = const Color(0xFFD9CFA6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6);

    canvas.save();
    canvas.clipPath(mainland);

    // Rilievo morbido.
    final light = Paint()..color = Colors.white.withValues(alpha: .05);
    final dark = Paint()..color = Colors.black.withValues(alpha: .04);
    for (double y = 0; y < 780; y += 46) {
      for (double x = 0; x < 620; x += 46) {
        canvas.drawCircle(Offset(x + 12, y + 14), 9, light);
        canvas.drawCircle(Offset(x + 34, y + 34), 11, dark);
      }
    }

    // Colline del nord con curve di livello.
    final ridge = blob(const Offset(470, 110), 90, 60, .25);
    canvas.drawPath(ridge, Paint()..color = hills);
    final contour = Paint()
      ..color = Colors.black.withValues(alpha: .12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = .8;
    for (final f in [.78, .56, .34]) {
      canvas.drawPath(blob(const Offset(470, 110), 90 * f, 60 * f, .25), contour);
    }

    // Boschi.
    final woods = Paint()..color = forest;
    for (final b in const [
      [60.0, 80.0, 50.0, 34.0], [190.0, 150.0, 40.0, 28.0], [300.0, 60.0, 46.0, 26.0],
      [120.0, 220.0, 36.0, 22.0], [420.0, 300.0, 40.0, 30.0], [500.0, 420.0, 30.0, 40.0],
      [340.0, 420.0, 26.0, 34.0], [250.0, 260.0, 30.0, 20.0],
    ]) {
      canvas.drawPath(blob(Offset(b[0], b[1]), b[2], b[3]), woods);
    }

    // Paludi con tratteggio.
    canvas.drawPath(grassrivers, Paint()..color = const Color(0xFF79A38E));
    canvas.save();
    canvas.clipPath(grassrivers);
    final hatch = Paint()
      ..color = const Color(0x80245C48)
      ..strokeWidth = .8;
    for (double y = 570; y < 750; y += 7) {
      for (double x = 370; x < 560; x += 8) {
        canvas.drawLine(Offset(x + 1, y + 5), Offset(x + 4, y + 5), hatch);
        canvas.drawLine(Offset(x + 4, y + 2), Offset(x + 6, y + 2), hatch);
      }
    }
    canvas.restore();

    // Fiumi.
    final river = Paint()
      ..color = const Color(0xFF4E9DB6)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(Path()..moveTo(440, 470)..cubicTo(450, 520, 430, 570, 460, 640), river..strokeWidth = 3);
    canvas.drawPath(Path()..moveTo(330, 120)..cubicTo(310, 180, 360, 230, 340, 300), river..strokeWidth = 2.4);
    canvas.drawPath(Path()..moveTo(150, 120)..cubicTo(160, 190, 130, 250, 140, 296), river..strokeWidth = 2.4);

    // Lago centrale.
    final lake = blob(const Offset(440, 430), 52, 42, .12);
    canvas.drawPath(lake, Paint()..color = const Color(0xFF4E9DB6));
    canvas.drawPath(lake, Paint()
      ..color = shallows
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3);

    // Zone urbane con reticolo stradale.
    final towns = [
      viceCityArea,
      blob(const Offset(330, 190), 34, 24, .15), // Ambrosia
      blob(const Offset(120, 270), 30, 20, .15), // Port Gellhorn
      blob(const Offset(560, 300), 22, 26, .15), // cittadina costa est
    ];
    for (final area in towns) {
      canvas.drawPath(area, Paint()..color = urban);
      canvas.save();
      canvas.clipPath(area);
      final grid = Paint()
        ..color = Colors.white.withValues(alpha: .6)
        ..strokeWidth = .7;
      final b = area.getBounds();
      for (var x = b.left; x < b.right; x += 7) {
        canvas.drawLine(Offset(x, b.top), Offset(x, b.bottom), grid);
      }
      for (var y = b.top; y < b.bottom; y += 7) {
        canvas.drawLine(Offset(b.left, y), Offset(b.right, y), grid);
      }
      canvas.restore();
    }
    // Parco in città.
    canvas.drawPath(blob(const Offset(540, 560), 12, 9, .1), Paint()..color = const Color(0xFF7FA88A));

    // Confini di contea.
    _dashed(canvas, Path()..moveTo(0, 200)..cubicTo(200, 210, 400, 180, 600, 230), const Color(0x59283732));
    _dashed(canvas, Path()..moveTo(250, 0)..cubicTo(260, 120, 240, 240, 300, 360), const Color(0x59283732));
    _dashed(canvas, Path()..moveTo(300, 470)..cubicTo(400, 480, 500, 470, 590, 480), const Color(0x59283732));

    // Strade principali e secondarie.
    final majors = Path()
      ..moveTo(10, 250)..cubicTo(80, 240, 200, 230, 330, 195)..cubicTo(420, 170, 520, 190, 570, 240)
      ..moveTo(570, 240)..cubicTo(560, 320, 545, 400, 560, 470)..cubicTo(570, 520, 560, 560, 545, 600)
      ..moveTo(330, 195)..cubicTo(340, 280, 320, 380, 330, 470)..cubicTo(340, 540, 420, 560, 500, 560)
      ..moveTo(380, 610)..cubicTo(440, 600, 500, 610, 530, 640);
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
          ..moveTo(120, 270)..cubicTo(130, 200, 110, 120, 140, 40)
          ..moveTo(330, 195)..cubicTo(380, 120, 440, 90, 520, 60)
          ..moveTo(440, 470)..cubicTo(470, 470, 500, 480, 520, 520)
          ..moveTo(230, 330)..cubicTo(260, 300, 300, 290, 330, 300),
        Paint()
          ..color = Colors.white.withValues(alpha: .75)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..strokeCap = StrokeCap.round);

    canvas.restore(); // fine clip terraferma

    // Lungomare (Vice Beach) e ponti.
    canvas.drawPath(viceBeach, Paint()..color = sand);
    final bridge = Paint()
      ..color = const Color(0xFFF6EED3)
      ..strokeWidth = 1.6;
    canvas.drawLine(const Offset(584, 545), const Offset(598, 543), bridge);
    canvas.drawLine(const Offset(580, 610), const Offset(600, 612), bridge);

    // Isole Keys collegate dalla strada sul mare.
    const keys = [
      [470.0, 790.0, 16.0, 7.0], [428.0, 810.0, 14.0, 6.0], [388.0, 826.0, 16.0, 6.0],
      [346.0, 838.0, 13.0, 5.0], [302.0, 848.0, 17.0, 6.0], [256.0, 856.0, 22.0, 8.0],
    ];
    final overseas = Path()..moveTo(500, 752);
    for (final k in keys) {
      overseas.lineTo(k[0], k[1]);
    }
    canvas.drawPath(overseas, Paint()
      ..color = const Color(0xCCF6EED3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2);
    final keyLand = Paint()..color = land;
    final keySand = Paint()
      ..color = sand
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4;
    for (final k in keys) {
      final r = Rect.fromCenter(center: Offset(k[0], k[1]), width: k[2] * 2, height: k[3] * 2);
      canvas.drawOval(r, keySand);
      canvas.drawOval(r, keyLand);
    }

    // Nomi.
    _label(canvas, 'LEONARD COUNTY', const Offset(40, 160), 9);
    _label(canvas, 'KELLY COUNTY', const Offset(360, 250), 9);
    _label(canvas, 'Ambrosia', const Offset(306, 214), 11, weight: FontWeight.w800, spacing: .2);
    _label(canvas, 'Port Gellhorn', const Offset(86, 290), 11, weight: FontWeight.w800, spacing: .2);
    _label(canvas, 'MOUNT KALAGA', const Offset(428, 104), 9);
    _label(canvas, 'GRASSRIVERS', const Offset(410, 660), 9);
    _label(canvas, 'LEONIDA KEYS', const Offset(300, 870), 9);
    _label(canvas, 'Vice City', const Offset(500, 586), 15, weight: FontWeight.w800, spacing: 0);
    canvas.save();
    canvas.translate(616, 560);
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
