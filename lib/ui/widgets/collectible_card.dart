import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../data/models.dart';

/// Proporzione delle carte (larghezza / altezza).
const kCardRatio = 0.71;

/// La figurina: cornice metallica del colore della variante, illustrazione
/// della collezione (una per serie, in `assets/cards/<id>.webp`), barra in
/// vetro con il nome della carta, riflesso lucido ed effetti (olografico
/// per le Gold, riflesso che passa per le metallizzate).
///
/// Le carte della stessa serie condividono l'immagine: è la barra col nome
/// a renderle riconoscibili. Sotto i 60 px di larghezza (miniature) la
/// barra non si mostra, perché il testo non sarebbe leggibile.
class CollectibleCard extends StatelessWidget {
  const CollectibleCard({
    super.key,
    required this.card,
    required this.set,
    required this.width,
    this.large = false,
    this.tilt = Offset.zero,
    this.subtitle,
  });

  final CardEntry card;
  final CardSet set;
  final double width;
  final bool large;

  /// Inclinazione (-1..1) usata nella vista ingrandita per muovere l'olografico.
  final Offset tilt;

  /// Riga sotto il nome nella carta grande (es. "N. 02 · Vice City Flamingos").
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final style = FrameStyle.of(card.colour);
    final h = width / kCardRatio;
    final pad = large ? 6.0 : (width < 60 ? 2.0 : 3.0);
    final radius = large ? 14.0 : (width < 60 ? 5.0 : 8.0);
    final inner = radius - pad;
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
        child: ClipRRect(
          borderRadius: BorderRadius.circular(inner),
          child: Stack(
            fit: StackFit.expand,
            children: [
              CardArt(set: set, width: width - pad * 2),
              if (width >= 60)
                Positioned(
                  left: large ? 12 : 5,
                  right: large ? 12 : 5,
                  bottom: large ? 14 : 6,
                  child: _NameBar(name: card.name, subtitle: large ? subtitle : null, large: large),
                ),
              if (style.finish == Finish.holo) Positioned.fill(child: _Holo(radius: inner, tilt: large ? tilt : null)),
              if (style.finish == Finish.sheen) Positioned.fill(child: _Sheen(radius: inner)),
              // Riflesso lucido fisso in alto a sinistra.
              IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: const Alignment(0.2, -0.2),
                      colors: [Colors.white.withValues(alpha: .32), Colors.white.withValues(alpha: 0)],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Illustrazione della serie, decodificata alla dimensione a schermo
/// (le immagini sono 1000×1400: così le miniature non pesano in memoria).
/// Finché carica, o se manca, si vede il colore della serie.
class CardArt extends StatelessWidget {
  const CardArt({super.key, required this.set, required this.width, this.fit = BoxFit.cover});
  final CardSet set;
  final double width;
  final BoxFit fit;

  static String path(String setId) => 'assets/cards/$setId.webp';

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return ColoredBox(
      color: set.color,
      child: Image.asset(
        path(set.id),
        fit: fit,
        cacheWidth: (width * dpr).clamp(48, 1000).round(),
        filterQuality: FilterQuality.medium,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => const SizedBox.expand(),
      ),
    );
  }
}

/// Barra in vetro con il nome della carta, centrata e sempre leggibile
/// qualunque sia l'immagine sotto. Nella carta grande lo sfondo è sfocato;
/// nelle piccole (molte a schermo) solo velato, per non pesare sullo scorrimento.
class _NameBar extends StatelessWidget {
  const _NameBar({required this.name, required this.subtitle, required this.large});
  final String name;
  final String? subtitle;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(large ? 12 : 5);
    final text = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            name,
            maxLines: 1,
            textAlign: TextAlign.center,
            style: T.card(large ? 22 : 11, color: SC.white).copyWith(
              shadows: const [Shadow(color: Color(0x99000000), blurRadius: 4, offset: Offset(0, 1))],
            ),
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 3),
          Text(subtitle!.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: T.ui(9, weight: 700, color: SC.goldLight, spacing: 1.3)),
        ],
      ],
    );
    final box = Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: large ? 12 : 4, vertical: large ? 9 : 3),
      decoration: BoxDecoration(
        borderRadius: r,
        color: Colors.black.withValues(alpha: large ? .38 : .55),
        border: Border.all(color: Colors.white.withValues(alpha: .22), width: large ? 1 : .6),
      ),
      child: text,
    );
    if (!large) return box;
    return ClipRRect(
      borderRadius: r,
      child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10), child: box),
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
