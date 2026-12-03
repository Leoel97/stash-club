/// Indirizzi e chiavi PUBBLICHE dell'app (non sono segreti: finiscono
/// comunque dentro l'APK). I segreti veri stanno solo su Cloudflare.
class AppConfig {
  /// API Stash Club (Cloudflare Worker).
  static const apiBaseUrl = 'https://stash-club-api.stash-club.workers.dev';

  /// ID client OAuth "Applicazione web": Google lo mette come destinatario
  /// del token di accesso, e il backend lo verifica.
  static const googleServerClientId =
      '277046605706-meq0gfh17r37ce9fgr67l3kqvm96g666.apps.googleusercontent.com';

  /// Pagina pubblica dell'informativa privacy.
  static const privacyUrl = '$apiBaseUrl/privacy';
}
