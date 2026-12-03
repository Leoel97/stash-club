import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/app_scope.dart';
import '../../app/config.dart';
import '../../data/models.dart';
import '../../data/spots.dart';
import '../widgets/sc_ui.dart';

/// Link pubblico di uno spot: pagina con anteprima (Open Graph) e pulsante
/// "Apri in Stash Club" che apre l'app direttamente sullo spot.
String spotLink(Spot spot) => '${AppConfig.apiBaseUrl}/s/${spot.id}';

/// Condivide uno spot con il pannello di condivisione di Android:
/// WhatsApp, Instagram (Direct e Storie), Telegram, Messenger, email…
///
/// Se lo spot ha uno screenshot lo allega (WhatsApp lo mostra con il testo
/// come didascalia, Instagram lo accetta in Direct e nelle Storie);
/// altrimenti condivide solo il testo con il link, di cui WhatsApp e
/// Telegram mostrano l'anteprima.
Future<void> shareSpot(BuildContext context, Spot spot, CardEntry? card, CardSet set) async {
  final scope = AppScope.read(context);
  final s = scope.lang.s;
  final sh = scope.lang.sh;
  final lines = <String>[
    '📍 ${card?.name ?? set.name} · ${set.name}',
    if (card != null && card.colour != CardColour.unknown) '${s.colours[card.colour]}${spot.area != null ? ' · ${spot.area}' : ''}'
    else if (spot.area != null) spot.area!,
    '“${spot.text}”',
    '',
    '${sh.openIn} ${spotLink(spot)}',
  ];
  final text = lines.join('\n');

  XFile? photo;
  if (spot.photoIds.isNotEmpty) {
    try {
      final res = await http.get(Uri.parse(spot.photoUrl(spot.photoIds.first))).timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        final mime = res.headers['content-type'] ?? 'image/jpeg';
        final ext = mime.contains('png') ? 'png' : (mime.contains('webp') ? 'webp' : 'jpg');
        photo = XFile.fromData(res.bodyBytes, mimeType: mime, name: 'stash-club-spot.$ext');
      }
    } catch (_) {
      // Niente foto (offline o lenta): si condivide solo il testo.
    }
  }

  try {
    await SharePlus.instance.share(ShareParams(
      text: text,
      subject: '${card?.name ?? set.name} — Stash Club',
      title: sh.title,
      files: photo == null ? null : [photo],
    ));
  } catch (_) {
    if (context.mounted) toastSc(context, sh.failed);
  }
}
