import 'package:shared_preferences/shared_preferences.dart';

import '../app/version.dart';
import 'api_client.dart';

/// Una versione pubblicata su GitHub Releases.
class UpdateInfo {
  const UpdateInfo({required this.version, required this.apkUrl, required this.pageUrl, required this.notes});
  final String version;
  final String apkUrl;
  final String pageUrl;
  final String notes;
}

/// Controlla se esiste una versione più nuova dell'app.
///
/// L'app non arriva dal Play Store, quindi nessuno la aggiorna da solo:
/// all'avvio (al massimo ogni 12 ore) chiediamo al nostro backend
/// l'ultima release e, se è più recente, lo diciamo all'utente.
/// "Più tardi" nasconde l'avviso per quella versione.
class UpdateChecker {
  UpdateChecker(this._api, this._prefs);

  final ApiClient _api;
  final SharedPreferences _prefs;

  static const _lastKey = 'update_last_check';
  static const _dismissedKey = 'update_dismissed';
  static const _interval = Duration(hours: 12);

  /// [force] = controllo manuale (pagina Info): ignora intervallo e "Più tardi".
  /// Restituisce l'aggiornamento da proporre, oppure null.
  Future<UpdateInfo?> check({bool force = false}) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    if (!force) {
      final last = _prefs.getInt(_lastKey) ?? 0;
      if (now - last < _interval.inMilliseconds) return null;
    }
    final res = await _api.get('/app/latest'); // gli errori arrivano al chiamante
    await _prefs.setInt(_lastKey, now);
    final info = UpdateInfo(
      version: res['version'] as String,
      apkUrl: res['apkUrl'] as String,
      pageUrl: res['pageUrl'] as String,
      notes: (res['notes'] as String?) ?? '',
    );
    if (!isNewer(info.version, appVersion)) return null;
    if (!force && _prefs.getString(_dismissedKey) == info.version) return null;
    return info;
  }

  Future<void> dismiss(UpdateInfo info) => _prefs.setString(_dismissedKey, info.version);

  /// Confronto semantico "1.2.10" > "1.2.9" (ignora prefissi e suffissi).
  static bool isNewer(String candidate, String current) {
    List<int> parts(String v) => v
        .replaceFirst(RegExp(r'^v'), '')
        .split(RegExp(r'[.+-]'))
        .take(3)
        .map((p) => int.tryParse(p) ?? 0)
        .toList();
    final a = parts(candidate), b = parts(current);
    for (var i = 0; i < 3; i++) {
      final x = i < a.length ? a[i] : 0, y = i < b.length ? b[i] : 0;
      if (x != y) return x > y;
    }
    return false;
  }
}
