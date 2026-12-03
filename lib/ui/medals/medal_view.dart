import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../data/medals.dart';
import '../../data/tilt.dart';

/// Icona incisa al centro di ogni medaglia.
const medalIcons = <String, IconData>{
  'first': Icons.style_rounded,
  'collector': Icons.layers_rounded,
  'set': Icons.verified_rounded,
  'goldrush': Icons.diamond_rounded,
  'rainbow': Icons.palette_rounded,
  'city': Icons.key_rounded,
  'mapper': Icons.place_rounded,
  'hawk': Icons.visibility_rounded,
  'witness': Icons.done_all_rounded,
  'crew': Icons.groups_rounded,
  'founder': Icons.star_rounded,
  'legend': Icons.emoji_events_rounded,
};

/// Colori del metallo: scuro, medio, chiaro e inchiostro dell'incisione.
class MedalPalette {
  const MedalPalette(this.a, this.b, this.c, this.ink);
  final Color a, b, c, ink;

  static const bronze = MedalPalette(Color(0xFF4A2A12), Color(0xFFB9773E), Color(0xFFF2C08C), Color(0xFF5A3216));
  static const silver = MedalPalette(Color(0xFF5B636D), Color(0xFFC9D1D9), Color(0xFFFFFFFF), Color(0xFF4B535C));
  static const gold = MedalPalette(Color(0xFF7A5210), Color(0xFFE2B54E), Color(0xFFFFF0B5), Color(0xFF6E4A0E));
  static const plat = MedalPalette(Color(0xFF7E6BB8), Color(0xFF9FE6EE), Color(0xFFFFF6D6), Color(0xFF3E3670));
  static const locked = MedalPalette(Color(0xFF151314), Color(0xFF2E2A2C), Color(0xFF4A4547), Color(0xFF1A1718));

  static MedalPalette of(MedalTier? t) => switch (t) {
        MedalTier.bronze => bronze,
        MedalTier.silver => silver,
        MedalTier.gold => gold,
        MedalTier.plat => plat,
        null => locked,
      };
}

/// Medaglia in finto 3D: bordo zigrinato, spessore, faccia bombata,
/// icona in rilievo e riflesso che segue l'inclinazione del telefono.
///
/// [tier] null = bloccata (canna di fucile). Con [interactive] il dito
/// sulla medaglia la inclina (ha la precedenza sul sensore).
class MedalView extends StatefulWidget {
  const MedalView({
    super.key,
    required this.icon,
    required this.tier,
    required this.size,
    this.sheen = false,
    this.interactive = false,
    this.tiltAmount = 1,
    this.live = true,
  });

  final IconData icon;
  final MedalTier? tier;
  final double size;

  /// Lama di luce che attraversa la medaglia ogni qualche secondo.
  final bool sheen;
  final bool interactive;

  /// Quanto ruota con l'inclinazione (1 = ±26°).
  final double tiltAmount;

  /// false = medaglia ferma, senza sensore (es. anteprime nel Profilo, che
  /// resta in memoria anche quando la scheda non si vede).
  final bool live;

  @override
  State<MedalView> createState() => _MedalViewState();
}

class _MedalViewState extends State<MedalView> with SingleTickerProviderStateMixin {
  AnimationController? _sheen;

  @override
  void initState() {
    super.initState();
    if (widget.live) Tilt.instance.acquire();
    _syncSheen();
  }

  @override
  void didUpdateWidget(MedalView old) {
    super.didUpdateWidget(old);
    _syncSheen();
  }

  void _syncSheen() {
    final on = widget.sheen && widget.tier != null;
    if (on && _sheen == null) {
      _sheen = AnimationController(vsync: this, duration: const Duration(milliseconds: 4500))..repeat();
    } else if (!on && _sheen != null) {
      _sheen!.dispose();
      _sheen = null;
    }
  }

  @override
  void dispose() {
    _sheen?.dispose();
    if (widget.live) Tilt.instance.release();
    super.dispose();
  }

  void _drag(Offset local) {
    final s = widget.size;
    Tilt.instance.touch(Offset(((local.dx / s) - .5) * 2, ((local.dy / s) - .5) * 2).clamp11());
  }

  @override
  Widget build(BuildContext context) {
    final listen = Listenable.merge([if (widget.live) Tilt.instance, if (_sheen != null) _sheen!]);
    Widget w = AnimatedBuilder(
      animation: listen,
      builder: (context, _) {
        final t = widget.live ? Tilt.instance.value : Offset.zero;
        final k = .45 * widget.tiltAmount; // ~26° a inclinazione piena
        final m = Matrix4.identity()
          ..setEntry(3, 2, .0016)
          ..rotateX(-t.dy * k)
          ..rotateY(t.dx * k);
        return Transform(
          alignment: Alignment.center,
          transform: m,
          child: CustomPaint(
            size: Size.square(widget.size),
            painter: MedalPainter(
              icon: widget.icon,
              palette: MedalPalette.of(widget.tier),
              platinum: widget.tier == MedalTier.plat,
              tilt: t,
              sheen: _sheen?.value,
            ),
          ),
        );
      },
    );
    if (widget.interactive && widget.live) {
      w = GestureDetector(
        onPanStart: (d) => _drag(d.localPosition),
        onPanUpdate: (d) => _drag(d.localPosition),
        onPanEnd: (_) => Tilt.instance.touch(null),
        onPanCancel: () => Tilt.instance.touch(null),
        child: w,
      );
    }
    return SizedBox.square(dimension: widget.size, child: w);
  }
}

extension on Offset {
  Offset clamp11() => Offset(dx.clamp(-1.0, 1.0), dy.clamp(-1.0, 1.0));
}

class MedalPainter extends CustomPainter {
  MedalPainter({required this.icon, required this.palette, required this.platinum, required this.tilt, this.sheen});

  final IconData icon;
  final MedalPalette palette;
  final bool platinum;
  final Offset tilt;

  /// 0..1 posizione della lama di luce (null = nessuna).
  final double? sheen;

  static const _deg = math.pi / 180;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final r = s / 2;
    final c = Offset(r, r * .96); // un filo in alto: sotto c'è lo spessore
    final p = palette;
    final rimColors = [p.a, p.c, p.b, p.a, p.c, p.b, p.a];
    // Il metallo del bordo "gira" con l'inclinazione: riflesso che scorre.
    final spin = GradientRotation(210 * _deg + tilt.dx * .9 + tilt.dy * .5);

    // 1. Ombra e spessore.
    canvas.drawCircle(
      c + Offset(0, s * .09),
      r * .93,
      Paint()
        ..color = const Color(0xA6000000)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * .06),
    );
    final edgeRect = Rect.fromCircle(center: c + Offset(0, s * .045), radius: r * .96);
    canvas.drawCircle(
      edgeRect.center,
      r * .96,
      Paint()..shader = SweepGradient(colors: [for (final x in rimColors) Color.lerp(x, Colors.black, .62)!], transform: spin).createShader(edgeRect),
    );

    // 2. Bordo metallico.
    final rimRect = Rect.fromCircle(center: c, radius: r * .96);
    canvas.drawCircle(c, r * .96, Paint()..shader = SweepGradient(colors: rimColors, transform: spin).createShader(rimRect));

    // 3. Zigrinatura.
    final ridge = Paint()
      ..strokeWidth = math.max(.8, s * .007)
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 180; i++) {
      final a = i * 2 * _deg;
      final dir = Offset(math.cos(a), math.sin(a));
      ridge.color = i.isEven ? const Color(0x38000000) : const Color(0x1FFFFFFF);
      canvas.drawLine(c + dir * (r * .80), c + dir * (r * .925), ridge);
    }

    // 4. Smusso del bordo: luce in alto, ombra in basso.
    canvas.drawCircle(
      c,
      r * .945,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * .018
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x99FFFFFF), Color(0x00FFFFFF), Color(0x73000000)],
        ).createShader(rimRect),
    );

    // 5. Faccia bombata.
    final fr = r * .70;
    final faceRect = Rect.fromCircle(center: c, radius: fr);
    final face = Paint();
    if (platinum) {
      face.shader = SweepGradient(
        colors: const [Color(0xFFC9F6FF), Color(0xFFF1CCFF), Color(0xFFFFF0C2), Color(0xFFC8FFE6), Color(0xFFC9F6FF)],
        transform: GradientRotation(tilt.dx * 1.6 - tilt.dy * 1.2),
      ).createShader(faceRect);
    } else {
      face.shader = RadialGradient(
        center: Alignment(-.3 + tilt.dx * .35, -.45 + tilt.dy * .35),
        radius: 1.05,
        colors: [p.c, p.b, p.a],
        stops: const [0, .55, 1],
      ).createShader(faceRect);
    }
    canvas.drawCircle(c, fr, face);
    // Bordo incassato della faccia.
    canvas.drawCircle(
      c,
      fr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * .022
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x66000000), Color(0x00000000), Color(0x80FFFFFF)],
        ).createShader(faceRect),
    );

    // 6. Icona in rilievo (luce in alto a sinistra, ombra in basso a destra).
    final iconSize = fr * 1.02;
    final u = s / 150;
    _icon(canvas, c + Offset(-1.2 * u, -1.2 * u), iconSize, const Color(0xB3FFFFFF));
    _icon(canvas, c + Offset(1.8 * u, 2.4 * u), iconSize, const Color(0x73000000));
    _icon(canvas, c, iconSize, p.ink);

    // 7. Riflesso che segue l'inclinazione.
    final glareCenter = c + Offset((tilt.dx * .9 - .3) * r, (tilt.dy * .9 - .4) * r);
    canvas.drawCircle(
      c,
      r * .96,
      Paint()
        ..shader = RadialGradient(
          colors: const [Color(0x73FFFFFF), Color(0x00FFFFFF)],
        ).createShader(Rect.fromCircle(center: glareCenter, radius: r * .9)),
    );

    // 8. Lama di luce (solo medaglia grande / sbloccata).
    final sh = sheen;
    if (sh != null && sh > .55) {
      final t = (sh - .55) / .45; // passa nell'ultimo 45% del ciclo
      final x = -s * .4 + t * s * 1.8;
      canvas.save();
      canvas.clipPath(Path()..addOval(rimRect));
      final band = Rect.fromLTWH(x - s * .14, 0, s * .28, s);
      canvas.translate(band.center.dx, band.center.dy);
      canvas.rotate(14 * _deg);
      canvas.translate(-band.center.dx, -band.center.dy);
      canvas.drawRect(
        band.inflate(s * .2),
        Paint()
          ..shader = const LinearGradient(
            colors: [Color(0x00FFFFFF), Color(0x8CFFFFFF), Color(0x00FFFFFF)],
          ).createShader(band),
      );
      canvas.restore();
    }
  }

  void _icon(Canvas canvas, Offset center, double size, Color color) {
    final tp = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(fontFamily: icon.fontFamily, package: icon.fontPackage, fontSize: size, color: color, height: 1),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(MedalPainter old) =>
      old.tilt != tilt || old.sheen != sheen || old.palette != palette || old.icon != icon || old.platinum != platinum;
}
