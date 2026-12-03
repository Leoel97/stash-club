import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

class NavItem {
  final IconData icon;
  final String label;
  const NavItem(this.icon, this.label);
}

/// Barra di navigazione flottante in vetro: capsula molto arrotondata,
/// voce attiva con pastiglia di vetro chiaro che arriva quasi ai bordi
/// e icona in bordeaux. Icona sopra, testo sotto.
class GlassNavBar extends StatelessWidget {
  const GlassNavBar({super.key, required this.items, required this.index, required this.onTap});

  final List<NavItem> items;
  final int index;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(34),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
        child: Container(
          height: 68,
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            // Vetro: velo scuro leggero + riflesso chiaro, leggibile su fondi chiari e scuri.
            // (in BoxDecoration il gradiente sostituisce il colore, quindi il velo è nei colori stessi)
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x73403236), Color(0x66161012)],
            ),
            borderRadius: BorderRadius.circular(34),
            border: Border.all(color: Colors.white.withValues(alpha: .14)),
          ),
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(child: _Item(item: items[i], active: i == index, onTap: () => onTap(i))),
            ],
          ),
        ),
      ),
    );
  }
}

class _Item extends StatelessWidget {
  const _Item({required this.item, required this.active, required this.onTap});
  final NavItem item;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: active,
      label: item.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
          margin: const EdgeInsets.symmetric(horizontal: 1),
          decoration: BoxDecoration(
            color: active ? Colors.white.withValues(alpha: .12) : Colors.transparent,
            borderRadius: BorderRadius.circular(29),
            border: Border.all(color: active ? Colors.white.withValues(alpha: .14) : Colors.transparent),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(item.icon, size: 21, color: active ? SC.bordeauxIcon : Colors.white70),
              const SizedBox(height: 3),
              Text(item.label, style: T.ui(10, weight: active ? 700 : 600, color: active ? SC.white : Colors.white70)),
            ],
          ),
        ),
      ),
    );
  }
}
