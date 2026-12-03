import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;
import 'package:google_mlkit_language_id/google_mlkit_language_id.dart';
import 'package:google_mlkit_translation/google_mlkit_translation.dart';

/// Lingue e traduzione dei testi degli spot, tutto sul telefono
/// (Google ML Kit, offline): nessun testo esce dal telefono.
///
/// - Alla pubblicazione si riconosce la lingua reale del testo
///   (olandese, francese, …) e la si salva con lo spot.
/// - Alla lettura, se è diversa da quella dell'app, si può tradurre
///   verso inglese o italiano.
/// - I pacchetti lingua (circa 30 MB l'uno) si scaricano solo quando
///   servono, dopo conferma. L'inglese è sempre incluso.
class SpotTranslator {
  final _models = OnDeviceTranslatorModelManager();
  final _cache = <String, String>{};
  final _translators = <String, OnDeviceTranslator>{};
  final _identifier = LanguageIdentifier(confidenceThreshold: 0.6);

  /// Lingua del codice BCP-47 se ML Kit sa tradurla, altrimenti null.
  static TranslateLanguage? languageOf(String code) {
    final base = code.split('-').first.toLowerCase();
    for (final l in TranslateLanguage.values) {
      if (l.bcpCode == base) return l;
    }
    return null;
  }

  /// Codice "base" ("zh-Latn" → "zh") per confrontare le lingue.
  static String base(String code) => code.split('-').first.toLowerCase();

  /// Riconosce la lingua di [text]. Se non è abbastanza sicuro
  /// (testi molto corti) restituisce [fallback], la lingua dell'app.
  Future<String> detect(String text, {required String fallback}) async {
    try {
      final code = await _identifier.identifyLanguage(text);
      if (code == _identifier.undeterminedLanguageCode) return fallback;
      return code;
    } catch (e, st) {
      if (kDebugMode) debugPrint('[StashClub] riconoscimento lingua fallito: $e\n$st');
      return fallback;
    }
  }

  /// true se si può tradurre da [from] a [to].
  static bool canTranslate(String from, String to) =>
      base(from) != base(to) && languageOf(from) != null && languageOf(to) != null;

  String? cached(String spotId, String to) => _cache['$spotId>$to'];

  /// Codici dei pacchetti lingua mancanti per tradurre da [from] a [to]
  /// (es. ["nl", "it"]).
  Future<List<String>> missingModels(String from, String to) async {
    final out = <String>[];
    for (final l in {languageOf(from)!, languageOf(to)!}) {
      if (l == TranslateLanguage.english) continue; // sempre presente
      if (!await _models.isModelDownloaded(l.bcpCode)) out.add(l.bcpCode);
    }
    return out;
  }

  /// Scarica i pacchetti (anche con dati mobili: l'utente ha confermato).
  Future<bool> download(List<String> codes) async {
    for (final c in codes) {
      if (!await _models.downloadModel(c, isWifiRequired: false)) return false;
    }
    return true;
  }

  Future<String> translate({required String spotId, required String text, required String from, required String to}) async {
    final key = '$spotId>$to';
    final hit = _cache[key];
    if (hit != null) return hit;
    final src = languageOf(from)!, dst = languageOf(to)!;
    final t = _translators.putIfAbsent(
      '${src.bcpCode}>${dst.bcpCode}',
      () => OnDeviceTranslator(sourceLanguage: src, targetLanguage: dst),
    );
    final out = await t.translateText(text);
    _cache[key] = out;
    return out;
  }
}

/// Nome di una lingua, in inglese o in italiano (le più comuni;
/// per le altre si mostra il codice).
String languageName(String code, {required bool italian}) {
  const en = {
    'en': 'English', 'it': 'Italian', 'es': 'Spanish', 'fr': 'French', 'de': 'German', 'pt': 'Portuguese',
    'nl': 'Dutch', 'pl': 'Polish', 'ro': 'Romanian', 'ru': 'Russian', 'uk': 'Ukrainian', 'tr': 'Turkish',
    'ar': 'Arabic', 'zh': 'Chinese', 'ja': 'Japanese', 'ko': 'Korean', 'sv': 'Swedish', 'no': 'Norwegian',
    'da': 'Danish', 'fi': 'Finnish', 'cs': 'Czech', 'el': 'Greek', 'hu': 'Hungarian', 'he': 'Hebrew',
    'hi': 'Hindi', 'id': 'Indonesian', 'vi': 'Vietnamese', 'th': 'Thai', 'hr': 'Croatian', 'sk': 'Slovak',
  };
  const it = {
    'en': 'inglese', 'it': 'italiano', 'es': 'spagnolo', 'fr': 'francese', 'de': 'tedesco', 'pt': 'portoghese',
    'nl': 'olandese', 'pl': 'polacco', 'ro': 'rumeno', 'ru': 'russo', 'uk': 'ucraino', 'tr': 'turco',
    'ar': 'arabo', 'zh': 'cinese', 'ja': 'giapponese', 'ko': 'coreano', 'sv': 'svedese', 'no': 'norvegese',
    'da': 'danese', 'fi': 'finlandese', 'cs': 'ceco', 'el': 'greco', 'hu': 'ungherese', 'he': 'ebraico',
    'hi': 'hindi', 'id': 'indonesiano', 'vi': 'vietnamita', 'th': 'thailandese', 'hr': 'croato', 'sk': 'slovacco',
  };
  final b = SpotTranslator.base(code);
  return (italian ? it[b] : en[b]) ?? b.toUpperCase();
}
