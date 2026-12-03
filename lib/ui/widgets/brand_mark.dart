import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

/// Il simbolo di Stash Club disegnato via codice (proposta A):
/// carta bordeaux inclinata dietro, carta nera con bordo e "S" dorati davanti.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 96});
  final double size;

  @override
  Widget build(BuildContext context) =>
      SizedBox(width: size * 80 / 84, height: size, child: CustomPaint(painter: _MarkPainter()));
}

class _MarkPainter extends CustomPainter {
  static const _gold = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFF6E3A6), Color(0xFFD9B45E), Color(0xFFB88A2C), Color(0xFFE8CB7C)],
    stops: [0, .38, .62, 1],
  );

  @override
  void paint(Canvas canvas, Size size) {
    // Riferimento: viewBox 8.5 7.5 80 84 del logo.
    canvas.save();
    canvas.scale(size.width / 80, size.height / 84);
    canvas.translate(-8.5, -7.5);

    void card(double angleDeg, Offset pivot, Rect r, void Function(RRect rr) draw) {
      canvas.save();
      canvas.translate(pivot.dx, pivot.dy);
      canvas.rotate(angleDeg * math.pi / 180);
      canvas.translate(-pivot.dx, -pivot.dy);
      draw(RRect.fromRectAndRadius(r, const Radius.circular(6)));
      canvas.restore();
    }

    final shine = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0x61FFFFFF), Color(0x00FFFFFF)],
      stops: [0, .42],
    );

    card(-13, const Offset(50, 54), const Rect.fromLTWH(29, 22, 40, 56), (rr) {
      canvas.drawRRect(rr, Paint()..color = SC.bordeaux);
      canvas.drawRRect(rr, Paint()..shader = shine.createShader(rr.outerRect)..color = Colors.white.withValues(alpha: .5));
    });

    card(7, const Offset(50, 52), const Rect.fromLTWH(31, 20, 40, 56), (rr) {
      canvas.drawRRect(rr, Paint()..color = const Color(0xFF120E0F));
      canvas.drawRRect(
          rr,
          Paint()
            ..shader = _gold.createShader(rr.outerRect)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.6);
      final tp = TextPainter(
        text: TextSpan(
          text: 'S',
          style: TextStyle(
            fontFamily: 'Playfair',
            fontStyle: FontStyle.italic,
            fontWeight: FontWeight.w800,
            fontSize: 34,
            height: 1,
            foreground: Paint()..shader = _gold.createShader(rr.outerRect),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(51.5 - tp.width / 2, 48 - tp.height / 2));
      canvas.drawRRect(rr, Paint()..shader = shine.createShader(rr.outerRect));
    });

    canvas.restore();
  }

  @override
  bool shouldRepaint(_MarkPainter oldDelegate) => false;
}
