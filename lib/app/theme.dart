import 'package:material_ui/material_ui.dart';

/// Palette Stash Club: nero opaco, bordeaux, bianco caldo, dettagli oro.
class SC {
  static const black = Color(0xFF0B0A0A);
  static const blackDeep = Color(0xFF050404);
  static const ink = Color(0xFF140A0D);
  static const bordeaux = Color(0xFF7A1A2C);
  static const bordeauxDark = Color(0xFF5C1221);
  static const bordeauxLight = Color(0xFF8E1F33);
  static const bordeauxIcon = Color(0xFFD04257);
  static const white = Color(0xFFF7F3EE);
  static const muted = Color(0xFFA79E9A);
  static const mutedDark = Color(0xFF8F8682);
  static const gold = Color(0xFFD4AF5A);
  static const goldLight = Color(0xFFF3D58A);
  static const goldDeep = Color(0xFF9E7A2E);
  static const wood = Color(0xFF2A0A12);
  static const plank = Color(0xFF3A0C16);

  static const goldGradient = LinearGradient(colors: [goldDeep, goldLight]);
  static const plaqueGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFF6E3A6), Color(0xFFD9B45E), Color(0xFFB88A2C), Color(0xFFE8CB7C)],
    stops: [0, .38, .62, 1],
  );
  static const bordeauxGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [bordeauxLight, bordeauxDark],
  );

  /// Colore degli amici sulla mappa (verde acqua: si distingue da oro e bordeaux).
  static const friend = Color(0xFF5ED3C4);
  static const friendGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF8BEADF), Color(0xFF34A99B)],
  );
}

/// Helper per i font. I font variabili (Inter, JetBrains Mono) ricevono
/// anche l'asse 'wght' così il peso è corretto su ogni piattaforma.
class T {
  static TextStyle _v(String family, double size, int weight, Color color,
          {double? height, double spacing = 0, FontStyle? style}) =>
      TextStyle(
        fontFamily: family,
        fontSize: size,
        fontWeight: FontWeight.values[(weight ~/ 100) - 1],
        fontVariations: [FontVariation('wght', weight.toDouble())],
        color: color,
        height: height,
        letterSpacing: spacing,
        fontStyle: style,
      );

  /// Titoli eleganti (Playfair Display corsivo).
  static TextStyle display(double size, {Color color = SC.white}) => _v(
      'Playfair', size, 800, color,
      height: 1.05, style: FontStyle.italic);

  /// Testo dell'interfaccia (Inter).
  static TextStyle ui(double size,
          {int weight = 500, Color color = SC.white, double spacing = 0, double? height}) =>
      _v('Inter', size, weight, color, spacing: spacing, height: height);

  /// Titoletti in maiuscolo dorati.
  static TextStyle eyebrow({Color color = SC.gold}) =>
      _v('Inter', 10, 700, color, spacing: 2);

  /// Numeri (JetBrains Mono).
  static TextStyle mono(double size, {Color color = SC.white, int weight = 700}) =>
      _v('Mono', size, weight, color);

  /// Scritte sportive sulle carte (Barlow Condensed).
  static TextStyle card(double size,
          {Color color = Colors.white, int weight = 800, bool italic = true, double spacing = 0}) =>
      TextStyle(
        fontFamily: 'Barlow',
        fontSize: size,
        fontWeight: FontWeight.values[(weight ~/ 100) - 1],
        fontStyle: italic ? FontStyle.italic : FontStyle.normal,
        color: color,
        letterSpacing: spacing,
        height: 1.05,
      );
}

ThemeData buildTheme() {
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: SC.black,
    fontFamily: 'Inter',
    colorScheme: const ColorScheme.dark(
      primary: SC.bordeauxLight,
      secondary: SC.gold,
      surface: SC.black,
      onSurface: SC.white,
    ),
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
  );
}
