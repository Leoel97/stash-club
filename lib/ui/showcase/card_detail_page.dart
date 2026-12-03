import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../app/app_scope.dart';
import '../../app/theme.dart';
import '../../data/models.dart';
import '../widgets/collectible_card.dart';
import '../widgets/glass.dart';

/// Apre la carta ingrandita sopra la vetrina, con sfondo sfocato.
Future<void> openCardDetail(BuildContext context, CardEntry card, CardSet set) {
  return Navigator.of(context).push(PageRouteBuilder(
    opaque: false,
    barrierDismissible: true,
    transitionDuration: const Duration(milliseconds: 320),
    reverseTransitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (_, __, ___) => CardDetailPage(card: card, set: set),
    transitionsBuilder: (_, anim, __, child) => FadeTransition(opacity: anim, child: child),
  ));
}

class CardDetailPage extends StatefulWidget {
  const CardDetailPage({super.key, required this.card, required this.set});
  final CardEntry card;
  final CardSet set;

  @override
  State<CardDetailPage> createState() => _CardDetailPageState();
}

class _CardDetailPageState extends State<CardDetailPage> with TickerProviderStateMixin {
  // Entrata: la carta sale dal basso ruotando.
  late final AnimationController _enter =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 650))..forward();
  // Giro della carta (fronte/retro).
  late final AnimationController _flip = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));
  // Ritorno morbido in posizione quando si alza il dito.
  late final AnimationController _settle = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));

  Offset _tilt = Offset.zero;
  Offset _settleFrom = Offset.zero;

  static const _cardW = 240.0;

  @override
  void initState() {
    super.initState();
    _settle.addListener(() {
      final t = Curves.easeOutBack.transform(_settle.value);
      setState(() => _tilt = Offset.lerp(_settleFrom, Offset.zero, t)!);
    });
  }

  @override
  void dispose() {
    _enter.dispose();
    _flip.dispose();
    _settle.dispose();
    super.dispose();
  }

  void _onPan(Offset local) {
    _settle.stop();
    const h = _cardW / kCardRatio;
    setState(() => _tilt = Offset(
          ((local.dx / _cardW) - .5).clamp(-.5, .5) * 2,
          ((local.dy / h) - .5).clamp(-.5, .5) * 2,
        ));
  }

  void _release() {
    _settleFrom = _tilt;
    _settle.forward(from: 0);
  }

  void _toggleFlip() {
    HapticFeedback.selectionClick();
    _flip.isCompleted || _flip.velocity > 0 ? _flip.reverse() : _flip.forward();
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final s = scope.lang.s;
    final store = scope.collection;
    final card = widget.card;
    final pad = MediaQuery.paddingOf(context);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          color: const Color(0xAD080405),
          padding: EdgeInsets.fromLTRB(18, pad.top + 12, 18, pad.bottom + 18),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Glass(
                    radius: 14,
                    width: 44,
                    height: 44,
                    child: Semantics(label: s.close, button: true, child: const Icon(Icons.close_rounded, color: SC.white)),
                  ),
                ),
              ),
              Expanded(
                child: Center(
                  child: AnimatedBuilder(
                    animation: Listenable.merge([_enter, _flip]),
                    builder: (context, _) {
                      final e = Curves.easeOutBack.transform(_enter.value.clamp(0.0, 1.0));
                      final flipAngle = Curves.easeInOutCubic.transform(_flip.value) * math.pi;
                      final showBack = flipAngle > math.pi / 2;
                      final m = Matrix4.identity()
                        ..setEntry(3, 2, 0.0012)
                        ..rotateX(-_tilt.dy * 0.28)
                        ..rotateY(_tilt.dx * 0.35 + flipAngle);
                      return Transform.translate(
                        offset: Offset(0, (1 - e) * 120),
                        child: Transform.rotate(
                          angle: (1 - e) * -0.14,
                          child: Transform.scale(
                            scale: .55 + .45 * e,
                            child: GestureDetector(
                              onPanStart: (d) => _onPan(d.localPosition),
                              onPanUpdate: (d) => _onPan(d.localPosition),
                              onPanEnd: (_) => _release(),
                              onPanCancel: _release,
                              onTap: _toggleFlip,
                              child: Transform(
                                alignment: Alignment.center,
                                transform: m,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(14),
                                    boxShadow: [
                                      BoxShadow(
                                        color: const Color(0xA6000000),
                                        blurRadius: 30,
                                        offset: Offset(-_tilt.dx * 16, 30),
                                      ),
                                    ],
                                  ),
                                  child: showBack
                                      ? Transform(
                                          alignment: Alignment.center,
                                          transform: Matrix4.rotationY(math.pi),
                                          child: _CardBack(card: card, set: widget.set),
                                        )
                                      : CollectibleCard(card: card, set: widget.set, width: _cardW, large: true, tilt: _tilt),
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              ListenableBuilder(
                listenable: store,
                builder: (context, _) {
                  final spares = store.sparesOf(card.id);
                  return Glass(
                    radius: 24,
                    tint: const Color(0xBF181213),
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${widget.set.name} · ${s.no} ${card.numberLabel}'.toUpperCase(), style: T.eyebrow()),
                        const SizedBox(height: 4),
                        Text(card.name, style: T.ui(20, weight: 700)),
                        const SizedBox(height: 2),
                        Text('${s.colours[card.colour]} · $spares ${spares == 1 ? s.spare : s.spares2}',
                            style: T.ui(12, color: SC.muted)),
                        const SizedBox(height: 4),
                        Text(s.sellSpares, style: T.ui(11, color: SC.mutedDark)),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: _Btn(
                                onTap: _toggleFlip,
                                primary: true,
                                child: Text(s.flip, style: T.ui(14, weight: 700)),
                              ),
                            ),
                            const SizedBox(width: 8),
                            _Btn(
                              label: '+',
                              onTap: () {
                                HapticFeedback.lightImpact();
                                store.addSpare(card.id);
                              },
                              child: const Icon(Icons.add_rounded, color: SC.goldLight),
                            ),
                            const SizedBox(width: 8),
                            _Btn(
                              label: '−',
                              onTap: spares == 0 ? null : () => store.removeSpare(card.id),
                              child: Icon(Icons.remove_rounded, color: spares == 0 ? SC.mutedDark : SC.white),
                            ),
                            const SizedBox(width: 8),
                            _Btn(
                              label: s.unstash,
                              onTap: () {
                                HapticFeedback.mediumImpact();
                                store.unstash(card.id);
                                Navigator.pop(context);
                              },
                              child: const Icon(Icons.delete_outline_rounded, color: Color(0xFFF08A97)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 80),
            ],
          ),
        ),
      ),
    );
  }
}

class _Btn extends StatelessWidget {
  const _Btn({required this.child, this.onTap, this.primary = false, this.label});
  final Widget child;
  final VoidCallback? onTap;
  final bool primary;
  final String? label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 48,
          width: primary ? null : 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            gradient: primary ? SC.bordeauxGradient : null,
            color: primary ? null : Colors.white.withValues(alpha: .05),
            border: Border.all(color: primary ? SC.gold.withValues(alpha: .5) : Colors.white.withValues(alpha: .12)),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Retro della carta: pelle bordeaux con doppio filetto dorato.
class _CardBack extends StatelessWidget {
  const _CardBack({required this.card, required this.set});
  final CardEntry card;
  final CardSet set;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context).lang.s;
    final style = FrameStyle.of(card.colour);
    return Container(
      width: 240,
      height: 240 / kCardRatio,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(gradient: style.gradient, borderRadius: BorderRadius.circular(14)),
      child: Container(
        decoration: BoxDecoration(
          color: SC.bordeauxDark,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: SC.gold.withValues(alpha: .55), width: 1.5),
        ),
        padding: const EdgeInsets.all(18),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: SC.gold.withValues(alpha: .3)),
          ),
          alignment: Alignment.center,
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('Stash Club', style: T.display(24, color: SC.goldLight)),
              const SizedBox(height: 14),
              Text(card.name, textAlign: TextAlign.center, style: T.card(20)),
              const SizedBox(height: 10),
              Text('${s.no} ${card.numberLabel} / ${set.size}\n${s.colours[card.colour]}',
                  textAlign: TextAlign.center, style: T.ui(11, color: const Color(0xFFE2D2CB), height: 1.5)),
            ],
          ),
        ),
      ),
    );
  }
}
