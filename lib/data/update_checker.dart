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
/// a ogni apertura (e quando torna in primo piano, se è passata almeno
/// un'ora) chiediamo al nostro backend l'ultima release e, se è più
/// recente, lo diciamo all'utente.
/// "Più tardi" nasconde l'avviso di quella versione per 24 ore, poi
/// ricompare: chi non aggiorna viene ricordato, senza insistere troppo.
class UpdateChecker {
  UpdateChecker(this._api, this._prefs);

  final ApiClient _api;
  final SharedPreferences _prefs;

  static const _lastKey = 'update_last_check';
  static const _dismissedKey = 'update_dismissed';
  static const _dismissedAtKey = 'update_dismissed_at';
  static const _snooze = Duration(hours: 24);

  /// Ultimo controllo di questa sessione: all'avvio si controlla sempre,
  /// al ritorno in primo piano solo se è passato [minGap].
  DateTime? _lastThisRun;

  /// [force] = controllo manuale (pagina Info): ignora "Più tardi".
  /// [minGap] = salta il controllo se l'ultimo è più recente di così.
  /// Restituisce l'aggiornamento da proporre, oppure null.
  Future<UpdateInfo?> check({bool force = false, Duration? minGap}) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final last = _lastThisRun;
    if (!force && minGap != null && last != null && DateTime.now().difference(last) < minGap) return null;
    _lastThisRun = DateTime.now();
    final res = await _api.get('/app/latest'); // gli errori arrivano al chiamante
    await _prefs.setInt(_lastKey, now);
    final info = UpdateInfo(
      version: res['version'] as String,
      apkUrl: res['apkUrl'] as String,
      pageUrl: res['pageUrl'] as String,
      notes: (res['notes'] as String?) ?? '',
    );
    if (!isNewer(info.version, appVersion)) return null;
    if (!force && _prefs.getString(_dismissedKey) == info.version) {
      final at = _prefs.getInt(_dismissedAtKey) ?? 0;
      if (now - at < _snooze.inMilliseconds) return null;
    }
    return info;
  }

  Future<void> dismiss(UpdateInfo info) async {
    await _prefs.setString(_dismissedKey, info.version);
    await _prefs.setInt(_dismissedAtKey, DateTime.now().millisecondsSinceEpoch);
  }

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
