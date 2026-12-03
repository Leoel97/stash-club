import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

/// Piccoli mattoncini dell'interfaccia riusati da Profilo e pannelli:
/// pulsanti, campo di testo, pannello dal basso, conferme, avvisi.

/// [overlay]: secondario ma quasi opaco, per i pulsanti sopra la mappa
/// (il secondario trasparente lì non si legge).
enum ScButtonKind { primary, secondary, danger, overlay }

class ScButton extends StatelessWidget {
  const ScButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.kind = ScButtonKind.primary,
    this.loading = false,
    this.height = 50,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final ScButtonKind kind;
  final bool loading;
  final double height;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null && !loading;
    final (Gradient? gradient, Color? color, Color border, Color text) = switch (kind) {
      ScButtonKind.primary => (SC.bordeauxGradient, null, SC.gold.withValues(alpha: .5), SC.white),
      ScButtonKind.secondary => (null, Colors.white.withValues(alpha: .06), Colors.white.withValues(alpha: .14), SC.white),
      ScButtonKind.danger => (null, const Color(0x26D04257), SC.bordeauxIcon.withValues(alpha: .6), const Color(0xFFFF8A9A)),
      ScButtonKind.overlay => (null, const Color(0xE0241C1E), Colors.white.withValues(alpha: .22), SC.white),
    };
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: enabled ? onTap : null,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 200),
          opacity: enabled || loading ? 1 : .45,
          child: Container(
            height: height,
            width: expand ? double.infinity : null,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            decoration: BoxDecoration(
              gradient: gradient,
              color: color,
              borderRadius: BorderRadius.circular(height / 2.8),
              border: Border.all(color: border),
            ),
            child: Row(
              mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (loading)
                  SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: text))
                else if (icon != null)
                  Icon(icon, size: 19, color: text),
                if (loading || icon != null) const SizedBox(width: 10),
                Flexible(child: Text(label, overflow: TextOverflow.ellipsis, style: T.ui(14.5, weight: 700, color: text))),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Pulsante "Continua con Google" (bianco, come da linee guida Google).
class GoogleButton extends StatelessWidget {
  const GoogleButton({super.key, required this.label, required this.onTap, this.loading = false});
  final String label;
  final VoidCallback? onTap;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: loading ? null : onTap,
        child: Container(
          height: 52,
          decoration: BoxDecoration(color: SC.white, borderRadius: BorderRadius.circular(18)),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (loading)
                const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: SC.bordeaux))
              else
                const CustomPaint(size: Size(20, 20), painter: _GoogleG()),
              const SizedBox(width: 12),
              Text(label, style: T.ui(15, weight: 700, color: const Color(0xFF1F1F1F))),
            ],
          ),
        ),
      ),
    );
  }
}

/// La "G" multicolore di Google, disegnata a quattro archi.
class _GoogleG extends CustomPainter {
  const _GoogleG();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width * .2;
    final r = Rect.fromLTWH(w / 2, w / 2, size.width - w, size.height - w);
    Paint p(Color c) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = w;
    const d = 3.14159 / 180;
    canvas.drawArc(r, -40 * d, -95 * d, false, p(const Color(0xFFEA4335))); // rosso, in alto
    canvas.drawArc(r, -135 * d, -95 * d, false, p(const Color(0xFFFBBC05))); // giallo, a sinistra
    canvas.drawArc(r, 130 * d, -100 * d, false, p(const Color(0xFF34A853))); // verde, in basso
    canvas.drawArc(r, 30 * d, -30 * d, false, p(const Color(0xFF4285F4))); // blu, a destra
    canvas.drawLine(
      Offset(size.width / 2, size.height / 2),
      Offset(size.width - w / 2, size.height / 2),
      p(const Color(0xFF4285F4))..strokeCap = StrokeCap.square,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Campo di testo in stile vetro.
class ScTextField extends StatelessWidget {
  const ScTextField({
    super.key,
    required this.controller,
    this.hint,
    this.label,
    this.errorText,
    this.prefix,
    this.autofocus = false,
    this.maxLength,
    this.onChanged,
    this.onSubmitted,
    this.textInputAction,
    this.maxLines = 1,
  });

  final TextEditingController controller;
  final int maxLines;
  final String? hint;
  final String? label;
  final String? errorText;
  final IconData? prefix;
  final bool autofocus;
  final int? maxLength;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final TextInputAction? textInputAction;

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder b(Color c) =>
        OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: c));
    return TextField(
      controller: controller,
      autofocus: autofocus,
      maxLength: maxLength,
      maxLines: maxLines,
      minLines: 1,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      textInputAction: textInputAction,
      autocorrect: false,
      enableSuggestions: false,
      cursorColor: SC.gold,
      style: T.ui(15, weight: 600),
      decoration: InputDecoration(
        hintText: hint,
        labelText: label,
        errorText: errorText,
        errorMaxLines: 2,
        counterText: '',
        hintStyle: T.ui(15, color: SC.mutedDark),
        labelStyle: T.ui(13, color: SC.muted),
        floatingLabelStyle: T.ui(13, color: SC.gold),
        errorStyle: T.ui(12, color: const Color(0xFFFF8A9A)),
        prefixIcon: prefix == null ? null : Icon(prefix, color: SC.muted, size: 20),
        filled: true,
        fillColor: Colors.white.withValues(alpha: .05),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        enabledBorder: b(Colors.white.withValues(alpha: .12)),
        focusedBorder: b(SC.gold.withValues(alpha: .7)),
        errorBorder: b(const Color(0xFFFF8A9A)),
        focusedErrorBorder: b(const Color(0xFFFF8A9A)),
      ),
    );
  }
}

/// Pannello dal basso in vetro scuro, stesso stile della scelta album.
Future<R?> showScSheet<R>(BuildContext context, {required String title, required Widget child}) {
  return showModalBottomSheet<R>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: const Color(0x99080405),
    builder: (ctx) => Padding(
      // Sale sopra la tastiera.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * .85),
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xF2161011),
                border: Border(top: BorderSide(color: Colors.white.withValues(alpha: .12))),
              ),
              padding: EdgeInsets.fromLTRB(18, 10, 18, 20 + MediaQuery.paddingOf(ctx).bottom),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 5,
                      decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(99)),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(title, style: T.display(24)),
                  const SizedBox(height: 16),
                  Flexible(child: child),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Finestra di conferma. Restituisce true se l'utente conferma.
Future<bool> confirmSc(
  BuildContext context, {
  required String title,
  required String text,
  required String confirm,
  required String cancel,
  bool danger = false,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    barrierColor: const Color(0xB3080405),
    builder: (ctx) => Dialog(
      backgroundColor: const Color(0xFF1A1214),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(26),
        side: BorderSide(color: Colors.white.withValues(alpha: .1)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: T.display(22)),
            const SizedBox(height: 10),
            Text(text, style: T.ui(14, color: SC.muted, height: 1.45)),
            const SizedBox(height: 20),
            ScButton(
              label: confirm,
              kind: danger ? ScButtonKind.danger : ScButtonKind.primary,
              onTap: () => Navigator.pop(ctx, true),
            ),
            const SizedBox(height: 8),
            ScButton(label: cancel, kind: ScButtonKind.secondary, onTap: () => Navigator.pop(ctx, false)),
          ],
        ),
      ),
    ),
  );
  return ok ?? false;
}

/// Avviso breve in basso, sopra la barra di navigazione.
void toastSc(BuildContext context, String message) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(message, style: T.ui(14, weight: 600)),
      behavior: SnackBarBehavior.floating,
      backgroundColor: const Color(0xF0241A1C),
      margin: EdgeInsets.fromLTRB(16, 0, 16, 96 + MediaQuery.paddingOf(context).bottom),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: SC.gold.withValues(alpha: .35)),
      ),
    ));
}
