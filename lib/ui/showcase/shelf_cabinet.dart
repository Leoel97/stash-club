import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../app/theme.dart';
import '../../data/models.dart';
import '../widgets/collectible_card.dart';
import '../widgets/gold_plaque.dart';

/// Una posizione sulla mensola: carta posseduta, mancante o non documentata.
class ShelfSlot {
  final CardEntry? card;
  final CardSet set;
  final int number;
  final bool owned;
  final int spares;
  final bool dropIn;
  final String plaqueSubtitle;
  final String plaqueTitle;

  const ShelfSlot({
    required this.card,
    required this.set,
    required this.number,
    required this.owned,
    required this.spares,
    required this.dropIn,
    required this.plaqueTitle,
    required this.plaqueSubtitle,
  });

  bool get undocumented => card == null;
}

/// Il mobile espositore: cornice bordeaux, fondo in legno continuo,
/// ripiano di testa e di base speculari, 3 carte per mensola con
/// targhetta dorata sul bordo del ripiano.
class ShelfCabinet extends StatelessWidget {
  const ShelfCabinet({super.key, required this.slots, required this.onTap});

  final List<ShelfSlot> slots;
  final ValueChanged<ShelfSlot> onTap;

  @override
  Widget build(BuildContext context) {
    final rows = <List<ShelfSlot>>[];
    for (var i = 0; i < slots.length; i += 3) {
      rows.add(slots.sublist(i, i + 3 > slots.length ? slots.length : i + 3));
    }
    return Container(
      padding: const EdgeInsets.all(7),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF3E0B16), Color(0xFF2A0810)],
        ),
        border: Border.all(color: SC.gold.withValues(alpha: .35)),
        boxShadow: const [BoxShadow(color: Color(0x99000000), blurRadius: 60, offset: Offset(0, 30))],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: DecoratedBox(
          // Colore del legno sotto, venature sopra (in BoxDecoration il
          // gradiente coprirebbe il colore, quindi sono due livelli).
          decoration: const BoxDecoration(color: SC.wood),
          child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment(-1, 0),
              end: Alignment(-0.86, 0),
              tileMode: TileMode.repeated,
              colors: [Color(0x2E000000), Color(0x00000000), Color(0x06FFFFFF), Color(0x00000000)],
              stops: [0, .1, .42, .48],
            ),
          ),
          child: Column(
            children: [
              const _Cap(top: true),
              for (final row in rows) _ShelfRow(slots: row, onTap: onTap),
              const _Cap(top: false),
            ],
          ),
        ),
        ),
      ),
    );
  }
}

class _Cap extends StatelessWidget {
  const _Cap({required this.top});
  final bool top;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 14,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: top ? Alignment.topCenter : Alignment.bottomCenter,
          end: top ? Alignment.bottomCenter : Alignment.topCenter,
          colors: const [Color(0xFF4A1420), Color(0xFF2A0810)],
        ),
        border: Border(
          top: top ? BorderSide.none : BorderSide(color: SC.gold.withValues(alpha: .5), width: 1),
          bottom: top ? BorderSide(color: SC.gold.withValues(alpha: .5), width: 1) : BorderSide.none,
        ),
      ),
    );
  }
}

class _ShelfRow extends StatelessWidget {
  const _ShelfRow({required this.slots, required this.onTap});
  final List<ShelfSlot> slots;
  final ValueChanged<ShelfSlot> onTap;

  @override
  Widget build(BuildContext context) {
    final cells = [...slots, ...List<ShelfSlot?>.filled(3 - slots.length, null)];
    return Column(
      children: [
        // Vano con luce calda dall'alto.
        Container(
          height: 170,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              center: Alignment.topCenter,
              radius: 1.1,
              colors: [Color(0x21FFD696), Color(0x00FFD696)],
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final c in cells)
                c == null ? const SizedBox(width: 98) : _Stand(slot: c, onTap: () => onTap(c)),
            ],
          ),
        ),
        // Ripiano con le targhette.
        Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF5A1828), Color(0xFF3A0C16), Color(0xFF2A0810)],
              stops: [0, .08, 1],
            ),
            border: Border(top: BorderSide(color: SC.gold.withValues(alpha: .55), width: 1)),
            boxShadow: const [BoxShadow(color: Color(0x8C000000), blurRadius: 14, offset: Offset(0, 8))],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              for (final c in cells)
                c == null
                    ? const SizedBox(width: 98)
                    : GoldPlaque(
                        title: c.plaqueTitle,
                        subtitle: c.plaqueSubtitle,
                        dimmed: !c.owned && !c.undocumented,
                        blank: c.undocumented,
                      ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Supporto sulla mensola: carta, slot vuoto con "+" o "?" se non documentata.
class _Stand extends StatefulWidget {
  const _Stand({required this.slot, required this.onTap});
  final ShelfSlot slot;
  final VoidCallback onTap;

  @override
  State<_Stand> createState() => _StandState();
}

class _StandState extends State<_Stand> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final s = widget.slot;
    Widget content;
    if (s.undocumented) {
      content = _EmptySlot(label: '?', dashed: true);
    } else if (!s.owned) {
      content = _EmptySlot(label: s.card!.numberLabel, plus: true);
    } else {
      content = Stack(
        clipBehavior: Clip.none,
        children: [
          CollectibleCard(card: s.card!, set: s.set, width: 98),
          if (s.spares > 0)
            Positioned(
              top: 6,
              right: 6,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(color: SC.gold, borderRadius: BorderRadius.circular(6)),
                child: Text('x${s.spares + 1}', style: T.mono(9, color: SC.ink)),
              ),
            ),
        ],
      );
      if (s.dropIn) content = _DropIn(child: content);
    }

    return Semantics(
      button: true,
      label: s.undocumented ? null : '${s.card!.name}${s.owned ? '' : ' +'}',
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapCancel: () => setState(() => _pressed = false),
        onTapUp: (_) => setState(() => _pressed = false),
        onTap: s.undocumented
            ? null
            : () {
                HapticFeedback.mediumImpact();
                widget.onTap();
              },
        child: AnimatedScale(
          scale: _pressed ? .95 : 1,
          duration: const Duration(milliseconds: 160),
          child: SizedBox(
            width: 98,
            height: 138,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // Ombra sul ripiano.
                Positioned(
                  left: 10,
                  right: 10,
                  bottom: -4,
                  child: Container(
                    height: 8,
                    decoration: const BoxDecoration(
                      borderRadius: BorderRadius.all(Radius.elliptical(50, 6)),
                      boxShadow: [BoxShadow(color: Color(0xB3000000), blurRadius: 6)],
                    ),
                  ),
                ),
                Positioned.fill(child: content),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptySlot extends StatelessWidget {
  const _EmptySlot({required this.label, this.plus = false, this.dashed = false});
  final String label;
  final bool plus;
  final bool dashed;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: dashed ? const Color(0x40000000) : Colors.white.withValues(alpha: .035),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white.withValues(alpha: dashed ? .08 : .12)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(label, style: T.card(30, color: dashed ? Colors.white.withValues(alpha: .12) : SC.gold.withValues(alpha: .35))),
          if (plus) ...[
            const SizedBox(height: 4),
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: SC.gold.withValues(alpha: .55), width: 1.5)),
              alignment: Alignment.center,
              child: const Icon(Icons.add_rounded, size: 14, color: SC.gold),
            ),
          ],
        ],
      ),
    );
  }
}

/// Animazione della carta che cade sul supporto e rimbalza.
class _DropIn extends StatefulWidget {
  const _DropIn({required this.child});
  final Widget child;

  @override
  State<_DropIn> createState() => _DropInState();
}

class _DropInState extends State<_DropIn> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 850))..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final y = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: -140.0, end: 5.0).chain(CurveTween(curve: Curves.easeIn)), weight: 70),
      TweenSequenceItem(tween: Tween(begin: 5.0, end: -3.0), weight: 15),
      TweenSequenceItem(tween: Tween(begin: -3.0, end: 0.0), weight: 15),
    ]).animate(_c);
    final rot = Tween(begin: -0.24, end: 0.0).chain(CurveTween(curve: Curves.easeOutBack)).animate(_c);
    final scale = Tween(begin: 1.3, end: 1.0).chain(CurveTween(curve: Curves.easeOut)).animate(_c);
    final fade = CurveTween(curve: const Interval(0, .5)).animate(_c);
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) => Opacity(
        opacity: fade.value,
        child: Transform.translate(
          offset: Offset(0, y.value),
          child: Transform.rotate(angle: rot.value, child: Transform.scale(scale: scale.value, child: child)),
        ),
      ),
      child: widget.child,
    );
  }
}
