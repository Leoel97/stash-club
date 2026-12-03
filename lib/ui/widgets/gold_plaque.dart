import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

/// Targhetta placcata oro fissata sul ripiano, con scritta nera incisa
/// e due viti ai lati (stile cartellino da scaffale).
class GoldPlaque extends StatelessWidget {
  const GoldPlaque({super.key, required this.title, required this.subtitle, this.dimmed = false, this.blank = false});

  final String title;
  final String subtitle;

  /// Carta mancante: placca opaca.
  final bool dimmed;

  /// Carta non documentata: placca spenta.
  final bool blank;

  @override
  Widget build(BuildContext context) {
    const engraved = [Shadow(color: Color(0x8CFFF0C8), offset: Offset(0, 1))];
    Widget plate = Container(
      width: 98,
      height: 29,
      padding: const EdgeInsets.symmetric(horizontal: 9),
      decoration: BoxDecoration(
        gradient: SC.plaqueGradient,
        borderRadius: BorderRadius.circular(4),
        boxShadow: const [BoxShadow(color: Color(0x99000000), blurRadius: 4, offset: Offset(0, 2))],
        // Niente bordo con colori diversi: con gli angoli arrotondati Flutter
        // non riesce a disegnarlo e saltava anche il testo della targhetta.
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          const Positioned(left: -5, child: _Screw()),
          const Positioned(right: -5, child: _Screw()),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: T.card(12, color: const Color(0xFF1A1210), weight: 700, italic: false).copyWith(shadows: engraved)),
              const SizedBox(height: 1),
              Text(subtitle.toUpperCase(),
                  maxLines: 1,
                  style: T.ui(7.5, weight: 700, color: const Color(0xD91A1210), spacing: .9).copyWith(shadows: engraved)),
            ],
          ),
        ],
      ),
    );
    if (blank) {
      plate = Opacity(opacity: .4, child: ColorFiltered(colorFilter: _grey, child: plate));
    } else if (dimmed) {
      plate = Opacity(opacity: .55, child: plate);
    }
    return plate;
  }

  static const _grey = ColorFilter.matrix([
    .33, .33, .33, 0, 0,
    .33, .33, .33, 0, 0,
    .33, .33, .33, 0, 0,
    0, 0, 0, 1, 0,
  ]);
}

class _Screw extends StatelessWidget {
  const _Screw();
  @override
  Widget build(BuildContext context) => Container(
        width: 3,
        height: 3,
        decoration: const BoxDecoration(color: Color(0xA63C280A), shape: BoxShape.circle),
      );
}
