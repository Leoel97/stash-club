import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_scope.dart';
import '../../app/theme.dart';
import '../../data/models.dart';
import '../../data/tilt.dart';
import '../widgets/collectible_card.dart';

/// Festeggia una carta appena aggiunta, come lo sblocco delle medaglie:
/// arriva girando su sé stessa, lampo dorato, scintille.
/// Si chiude da sola dopo un paio di secondi, oppure con un tocco ovunque,
/// così aggiungere tante carte di fila resta veloce.
Future<void> showCardReveal(BuildContext context, CardEntry card, CardSet set) {
  HapticFeedback.heavyImpact();
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: const Color(0x00000000),
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (ctx, _, _) => _Reveal(card: card, set: set),
    transitionBuilder: (ctx, a, _, child) => FadeTransition(opacity: a, child: child),
  );
}

class _Reveal extends StatefulWidget {
  const _Reveal({required this.card, required this.set});
  final CardEntry card;
  final CardSet set;

  @override
  State<_Reveal> createState() => _RevealState();
}

class _RevealState extends State<_Reveal> with TickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500))..forward();
  late final AnimationController _float = AnimationController(vsync: this, duration: const Duration(milliseconds: 3200))..repeat(reverse: true);
  Timer? _auto;
  bool _closing = false;

  // Scintille: direzione e velocità casuali ma fisse per tutta l'animazione.
  late final _sparks = List.generate(20, (i) {
    final r = math.Random(widget.card.id.hashCode + i);
    return (angle: i / 20 * math.pi * 2 + r.nextDouble() * .3, speed: .7 + r.nextDouble() * .6, size: 3 + r.nextDouble() * 4);
  });

  @override
  void initState() {
    super.initState();
    Tilt.instance.acquire();
    Future.delayed(const Duration(milliseconds: 1000), () {
      if (mounted) HapticFeedback.mediumImpact();
    });
    _auto = Timer(const Duration(milliseconds: 2700), _close);
  }

  void _close() {
    if (_closing || !mounted) return;
    _closing = true;
    Navigator.of(context).pop();
  }

  @override
  void dispose() {
    _auto?.cancel();
    _c.dispose();
    _float.dispose();
    Tilt.instance.release();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final s = scope.lang.s;
    final cr = scope.lang.cr;
    final card = widget.card;
    final set = widget.set;
    final gold = card.colour == CardColour.gold;
    final w = math.min(MediaQuery.sizeOf(context).width * .62, 260.0);
    final h = w / kCardRatio;
    final sparkColor = gold ? SC.goldLight : const Color(0xFFFFF3D6);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _close,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Material(
          color: const Color(0xE60B0A0A),
          child: SafeArea(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(cr.newCard.toUpperCase(), style: T.eyebrow()),
                  const SizedBox(height: 22),
                  SizedBox(
                    width: w * 1.7,
                    height: h * 1.25,
                    child: AnimatedBuilder(
                      animation: Listenable.merge([_c, _float, Tilt.instance]),
                      builder: (context, _) {
                        final v = _c.value;
                        // 0 → 0.7: entra girando due volte e crescendo.
                        final p = (v / .7).clamp(0.0, 1.0);
                        final angle = -4 * math.pi * (1 - Curves.easeOutCubic.transform(p));
                        final scale = .3 + .7 * Curves.easeOutBack.transform(p);
                        // Lampo tra 0.35 e 1.
                        final f = ((v - .35) / .65).clamp(0.0, 1.0);
                        final flash = f < .2 ? f / .2 : 1 - (f - .2) / .8;
                        // Finita l'entrata: ondeggia piano e segue l'inclinazione del telefono.
                        final t = Tilt.instance.value;
                        final settle = ((v - .7) / .3).clamp(0.0, 1.0);
                        final sway = (_float.value - .5) * .16 * settle;
                        final m = Matrix4.identity()
                          ..setEntry(3, 2, .0012)
                          ..rotateX(-t.dy * .3 * settle)
                          ..rotateY(angle + sway + t.dx * .35 * settle);
                        return Stack(
                          alignment: Alignment.center,
                          clipBehavior: Clip.none,
                          children: [
                            Transform.scale(
                              scale: .5 + f,
                              child: Opacity(
                                opacity: flash.clamp(0.0, 1.0),
                                child: Container(
                                  width: w * 1.6,
                                  height: w * 1.6,
                                  decoration: const BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: RadialGradient(
                                      colors: [Color(0xBFFFECAA), Color(0x40D4AF5A), Color(0x00D4AF5A)],
                                      stops: [0, .4, .7],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            for (final sp in _sparks)
                              if (f > 0)
                                Transform.translate(
                                  offset: Offset(math.cos(sp.angle), math.sin(sp.angle)) *
                                      (w * .5 + w * .55 * sp.speed * Curves.easeOut.transform(f)),
                                  child: Opacity(
                                    opacity: (1 - f).clamp(0.0, 1.0),
                                    child: Container(
                                      width: sp.size,
                                      height: sp.size,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: sparkColor,
                                        boxShadow: const [BoxShadow(color: SC.gold, blurRadius: 8)],
                                      ),
                                    ),
                                  ),
                                ),
                            Transform.scale(
                              scale: scale,
                              child: Transform(
                                alignment: Alignment.center,
                                transform: m,
                                child: CollectibleCard(
                                  card: card,
                                  set: set,
                                  width: w,
                                  large: true,
                                  tilt: t,
                                  subtitle: '${s.no} ${card.numberLabel} · ${set.name}',
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(s.colours[card.colour]!.toUpperCase(), style: T.eyebrow(color: SC.goldLight)),
                  const SizedBox(height: 14),
                  Text(cr.tapToContinue, style: T.ui(12.5, color: SC.muted)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
