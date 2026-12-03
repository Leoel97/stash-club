import 'package:material_ui/material_ui.dart';

/// Colore/variante di una carta, come riportato dalle guide della community.
enum CardColour {
  standard, bronze, silver, gold, white, pink, dustyPink, red, deepRed,
  blue, navyBlue, purple, green, yellow, orange, brightOrange, teal, maroon, unknown;

  static CardColour parse(String raw) {
    switch (raw.toUpperCase()) {
      case 'STANDARD': return standard;
      case 'BRONZE': return bronze;
      case 'SILVER': return silver;
      case 'GOLD': return gold;
      case 'WHITE': return white;
      case 'PINK': return pink;
      case 'DUSTY_PINK': return dustyPink;
      case 'RED': return red;
      case 'DEEP_RED': return deepRed;
      case 'BLUE': return blue;
      case 'NAVY_BLUE': return navyBlue;
      case 'PURPLE': return purple;
      case 'GREEN': return green;
      case 'YELLOW': return yellow;
      case 'ORANGE': return orange;
      case 'BRIGHT_ORANGE': return brightOrange;
      case 'TEAL': return teal;
      case 'MAROON': return maroon;
      default: return unknown;
    }
  }
}

/// Effetto di superficie della cornice.
enum Finish { matte, sheen, holo }

/// Aspetto della cornice per ogni colore: gradiente metallico,
/// colore dell'inchiostro sulla targhetta della carta, effetto.
class FrameStyle {
  final Gradient gradient;
  final Color ink;
  final Finish finish;
  const FrameStyle(this.gradient, this.ink, this.finish);

  static LinearGradient _metal(int dark, int light, int mid) => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(dark), Color(light), Color(mid), Color(light), Color(dark)],
        stops: const [0, .28, .52, .74, 1],
      );

  static FrameStyle of(CardColour c) {
    switch (c) {
      case CardColour.gold: return FrameStyle(_metal(0xFF7A5510, 0xFFFFE7A0, 0xFFB8860B), const Color(0xFFF3D58A), Finish.holo);
      case CardColour.silver: return FrameStyle(_metal(0xFF5F6670, 0xFFF7F8FA, 0xFF8D94A1), const Color(0xFFE6E9EF), Finish.sheen);
      case CardColour.bronze: return FrameStyle(_metal(0xFF6A3A1E, 0xFFF0B585, 0xFF8C5530), const Color(0xFFEDAE7E), Finish.sheen);
      case CardColour.white: return FrameStyle(_metal(0xFFB9B9BF, 0xFFFFFFFF, 0xFFE2E2E6), Colors.white, Finish.sheen);
      case CardColour.pink: return FrameStyle(_metal(0xFF8A2150, 0xFFFFB3D6, 0xFFC23C78), const Color(0xFFFFB3D6), Finish.sheen);
      case CardColour.dustyPink: return FrameStyle(_metal(0xFF7E4C58, 0xFFEBC0CA, 0xFFA87582), const Color(0xFFEBC0CA), Finish.sheen);
      case CardColour.red: return FrameStyle(_metal(0xFF6E0C12, 0xFFFF7070, 0xFFB3161D), const Color(0xFFFF8A8A), Finish.sheen);
      case CardColour.deepRed: return FrameStyle(_metal(0xFF3E0610, 0xFFC9384A, 0xFF7A0F1F), const Color(0xFFE06A78), Finish.sheen);
      case CardColour.blue: return FrameStyle(_metal(0xFF123A8A, 0xFF9CC2FF, 0xFF2456C2), const Color(0xFF9CC2FF), Finish.sheen);
      case CardColour.navyBlue: return FrameStyle(_metal(0xFF0A163A, 0xFF6F8BD8, 0xFF16285E), const Color(0xFF9AB0EE), Finish.sheen);
      case CardColour.purple: return FrameStyle(_metal(0xFF36125F, 0xFFCDAEFF, 0xFF6A2BB8), const Color(0xFFCDAEFF), Finish.sheen);
      case CardColour.green: return FrameStyle(_metal(0xFF0C4F2D, 0xFF8DE8B4, 0xFF1E8A52), const Color(0xFF8DE8B4), Finish.sheen);
      case CardColour.yellow: return FrameStyle(_metal(0xFF7A5E00, 0xFFFFF08C, 0xFFC9A400), const Color(0xFFFFF08C), Finish.sheen);
      case CardColour.orange: return FrameStyle(_metal(0xFF7A3300, 0xFFFFBC85, 0xFFD9661A), const Color(0xFFFFBC85), Finish.sheen);
      case CardColour.brightOrange: return FrameStyle(_metal(0xFF9A3A00, 0xFFFFD36B, 0xFFFF7A00), const Color(0xFFFFC266), Finish.holo);
      case CardColour.teal: return FrameStyle(_metal(0xFF0B4A4A, 0xFF8FF0E4, 0xFF15918A), const Color(0xFF8FF0E4), Finish.sheen);
      case CardColour.maroon: return FrameStyle(_metal(0xFF3A0A14, 0xFFB65A6E, 0xFF6B1426), const Color(0xFFD98A9A), Finish.sheen);
      case CardColour.standard:
        return const FrameStyle(
          LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
              colors: [Color(0xFFDCD6CC), Color(0xFFFFFFFF), Color(0xFFE6E0D6)], stops: [0, .45, 1]),
          Color(0xFFF7F3EE), Finish.matte);
      case CardColour.unknown:
        return const FrameStyle(
          LinearGradient(colors: [Color(0xFF3A3436), Color(0xFF5A5254)]),
          Color(0xFFA79E9A), Finish.matte);
    }
  }
}

/// Una carta del catalogo: un personaggio in una variante di colore.
/// Il numero è l'ordine nell'album dell'app (non ancora quello ufficiale,
/// tranne dove la community lo conosce).
class CardEntry {
  final String id;
  final int number;
  final String name;
  final CardColour colour;
  final String setId;
  const CardEntry({required this.id, required this.number, required this.name, required this.colour, required this.setId});

  String get numberLabel => number.toString().padLeft(2, '0');
}

/// Una serie (squadra/collezione). `size` è il numero totale di carte;
/// le carte non ancora documentate dalla community non sono in `cards`.
class CardSet {
  final String id;
  final String name;
  final String team;
  final int size;
  final Color color;
  final List<CardEntry> cards;
  const CardSet({required this.id, required this.name, required this.team, required this.size, required this.color, required this.cards});

  CardEntry? cardAt(int number) {
    for (final c in cards) {
      if (c.number == number) return c;
    }
    return null;
  }

  String get abbreviation {
    final initials = name
        .split(' ')
        .where((w) => w.isNotEmpty && RegExp(r'^[A-Z]').hasMatch(w))
        .map((w) => w[0])
        .join();
    return initials.length > 3 ? initials.substring(0, 3) : initials;
  }
}
