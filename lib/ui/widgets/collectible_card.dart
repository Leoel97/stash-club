import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../data/models.dart';

/// Proporzione delle carte (larghezza / altezza).
const kCardRatio = 0.71;

/// La figurina disegnata interamente da noi: cornice metallica del colore
/// della variante, illustrazione retinata con il colore della squadra,
/// silhouette, targhetta col nome squadra, riflesso lucido ed effetti
/// (olografico per le Gold, riflesso che passa per le metallizzate).
class CollectibleCard extends StatelessWidget {
  const CollectibleCard({
    super.key,
    required this.card,
    required this.set,
    required this.width,
    this.large = false,
    this.tilt = Offset.zero,
  });

  final CardEntry card;
  final CardSet set;
  final double width;
  final bool large;

  /// Inclinazione (-1..1) usata nella vista ingrandita per muovere l'olografico.
  final Offset tilt;

  @override
  Widget build(BuildContext context) {
    final style = FrameStyle.of(card.colour);
    final h = width / kCardRatio;
    final pad = large ? 6.0 : 3.0;
    final radius = large ? 14.0 : 8.0;
    return SizedBox(
      width: width,
      height: h,
      child: Container(
        padding: EdgeInsets.all(pad),
        decoration: BoxDecoration(
          gradient: style.gradient,
          borderRadius: BorderRadius.circular(radius),
          boxShadow: const [BoxShadow(color: Color(0x8C000000), blurRadius: 18, offset: Offset(0, 10))],
        ),
        child: Stack(
          children: [
            Column(
              children: [
                Expanded(child: _Artwork(color: set.color, large: large)),
                SizedBox(height: large ? 4 : 2),
                _NamePlate(card: card, set: set, ink: style.ink, large: large),
              ],
            ),
            if (style.finish == Finish.holo)
              Positioned.fill(child: _Holo(radius: radius - pad, tilt: large ? tilt : null)),
            if (style.finish == Finish.sheen) Positioned.fill(child: _Sheen(radius: radius - pad)),
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(radius - pad),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: const Alignment(0.2, -0.2),
                      colors: [Colors.white.withValues(alpha: .4), Colors.white.withValues(alpha: 0)],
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
}

class _Artwork extends StatelessWidget {
  const _Artwork({required this.color, required this.large});
  final Color color;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final r = large ? 9.0 : 5.0;
    return ClipRRect(
      borderRadius: BorderRadius.vertical(top: Radius.circular(r), bottom: const Radius.circular(2)),
      child: CustomPaint(
        painter: _ArtworkPainter(color),
        child: const SizedBox.expand(),
      ),
    );
  }
}

/// Sfondo retinato + fascia diagonale + silhouette del giocatore.
class _ArtworkPainter extends CustomPainter {
  _ArtworkPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = color);

    // Fascia diagonale chiara.
    canvas.save();
    canvas.translate(size.width / 2, size.height * .57);
    canvas.rotate(-14 * math.pi / 180);
    canvas.drawRect(
      Rect.fromCenter(center: Offset.zero, width: size.width * 1.6, height: size.height * .3),
      Paint()..color = const Color(0x73FFD678),
    );
    canvas.restore();

    // Retinatura a puntini, come la stampa delle figurine.
    final dot = Paint()..color = Colors.white.withValues(alpha: .22);
    final step = size.width < 120 ? 6.0 : 9.0;
    for (var y = step / 2; y < size.height; y += step) {
      for (var x = step / 2; x < size.width; x += step) {
        canvas.drawCircle(Offset(x, y), step * .17, dot);
      }
    }

    // Silhouette (disegno originale, viewBox 60x80, ancorata in basso).
    final scale = size.height * .9 / 80;
    final dx = (size.width - 60 * scale) / 2;
    final dy = size.height - 80 * scale;
    canvas.save();
    canvas.translate(dx, dy);
    canvas.scale(scale);
    const ink = Color(0xFF2A0A14);
    canvas.drawLine(const Offset(41, 27), const Offset(56, 3),
        Paint()..color = ink..strokeWidth = 4..strokeCap = StrokeCap.round);
    canvas.drawCircle(const Offset(30, 14), 7.5, Paint()..color = ink);
    final body = Path()
      ..moveTo(22, 23)
      ..quadraticBezierTo(30, 18, 39, 23)
      ..lineTo(42, 46)
      ..lineTo(36, 47)
      ..lineTo(38, 80)
      ..lineTo(31, 80)
      ..lineTo(30, 55)
      ..lineTo(28, 80)
      ..lineTo(21, 80)
      ..lineTo(23, 47)
      ..lineTo(17, 46)
      ..close();
    canvas.drawPath(body, Paint()..color = ink);
    canvas.drawLine(const Offset(24, 29), const Offset(41, 26),
        Paint()..color = ink..strokeWidth = 3..strokeCap = StrokeCap.round);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ArtworkPainter old) => old.color != color;
}

class _NamePlate extends StatelessWidget {
  const _NamePlate({required this.card, required this.set, required this.ink, required this.large});
  final CardEntry card;
  final CardSet set;
  final Color ink;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final r = large ? 9.0 : 5.0;
    return Container(
      height: large ? 52 : 15,
      padding: EdgeInsets.symmetric(horizontal: large ? 12 : 4),
      decoration: BoxDecoration(
        color: SC.ink,
        borderRadius: BorderRadius.vertical(top: const Radius.circular(2), bottom: Radius.circular(r)),
      ),
      alignment: Alignment.center,
      child: large
          ? Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(card.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.card(20)),
                      const SizedBox(height: 3),
                      Text(set.team, maxLines: 1, style: T.ui(9, weight: 600, color: SC.muted, spacing: 1.4)),
                    ],
                  ),
                ),
              ],
            )
          : Text(set.team,
              maxLines: 1,
              overflow: TextOverflow.clip,
              style: T.card(9, color: ink, spacing: .8)),
    );
  }
}

/// Olografico: arcobaleno in "color dodge" che scorre da solo,
/// oppure segue l'inclinazione quando la carta è ingrandita.
class _Holo extends StatefulWidget {
  const _Holo({required this.radius, this.tilt});
  final double radius;
  final Offset? tilt;

  @override
  State<_Holo> createState() => _HoloState();
}

class _HoloState extends State<_Holo> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 4500))..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(widget.radius),
        child: CustomPaint(
          painter: _HoloPainter(_c, widget.tilt),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

/// Disegna l'arcobaleno con fusione "color dodge" sopra la carta già
/// disegnata (stesso layer), come il foil olografico vero.
class _HoloPainter extends CustomPainter {
  _HoloPainter(this.anim, this.tilt) : super(repaint: anim);
  final Animation<double> anim;
  final Offset? tilt;

  @override
  void paint(Canvas canvas, Size size) {
    final t = tilt;
    final shift = t != null ? (t.dx + t.dy) / 2 : (anim.value * 2 - 1);
    final rect = Offset.zero & size;
    final shader = LinearGradient(
      begin: Alignment(-1 + shift, -1),
      end: Alignment(1 + shift, 1),
      colors: const [
        Color(0x00000000),
        Color(0x80FF3CC8),
        Color(0x803CFFEB),
        Color(0x80FFEB46),
        Color(0x00000000),
      ],
      stops: const [.22, .36, .46, .56, .72],
    ).createShader(rect);
    canvas.drawRect(rect, Paint()..shader = shader..blendMode = BlendMode.colorDodge);
  }

  @override
  bool shouldRepaint(_HoloPainter old) => old.tilt != tilt;
}

/// Riflesso di luce che attraversa la carta ogni pochi secondi.
class _Sheen extends StatefulWidget {
  const _Sheen({required this.radius});
  final double radius;

  @override
  State<_Sheen> createState() => _SheenState();
}

class _SheenState extends State<_Sheen> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 5500))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(widget.radius),
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            // Fermo per il 62% del tempo, poi passa da sinistra a destra.
            final v = _c.value < .62 ? 0.0 : (_c.value - .62) / .38;
            final x = -1.6 + v * 3.2;
            return DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment(x - .5, -1),
                  end: Alignment(x + .5, 1),
                  colors: [Colors.white.withValues(alpha: 0), Colors.white.withValues(alpha: .5), Colors.white.withValues(alpha: 0)],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
