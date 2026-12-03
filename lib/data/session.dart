import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app/config.dart';
import 'api_client.dart';

/// Profilo pubblico dell'utente (quello che vedono gli amici).
class Profile {
  const Profile({this.username, this.platform, this.gamertag});
  final String? username;
  final String? platform; // 'ps' | 'xbox' | null
  final String? gamertag;

  factory Profile.fromJson(Map<String, dynamic>? j) => Profile(
        username: j?['username'] as String?,
        platform: j?['platform'] as String?,
        gamertag: j?['gamertag'] as String?,
      );

  Map<String, dynamic> toJson() => {'username': username, 'platform': platform, 'gamertag': gamertag};

  static Profile? tryParse(String? raw) {
    if (raw == null) return null;
    try {
      return Profile.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }
}

/// Stato dell'account. L'account è facoltativo: senza, l'app funziona
/// in locale come prima.
///
/// - Il token di sessione (rilasciato dal nostro backend) sta nel
///   portachiavi cifrato del telefono (Android Keystore / iOS Keychain).
/// - Il profilo è anche in cache nelle preferenze, così l'app si apre
///   collegata anche senza rete.
class Session extends ChangeNotifier {
  Session._(this.api, this._prefs, this._storage);

  static const _tokenKey = 'session_token';
  static const _userKey = 'session_user';
  static const _profileKey = 'session_profile';

  final ApiClient api;
  final SharedPreferences _prefs;
  final FlutterSecureStorage _storage;

  String? _userId;
  Profile? _profile;
  bool _busy = false;
  bool _googleReady = false;

  bool get signedIn => api.token != null;
  bool get busy => _busy;
  String? get userId => _userId;
  Profile? get profile => _profile;
  bool get needsUsername => signedIn && (_profile?.username == null);

  static Future<Session> load(ApiClient api, SharedPreferences prefs) async {
    const storage = FlutterSecureStorage();
    final s = Session._(api, prefs, storage);
    api.onUnauthorized = s._expired;
    String? token;
    try {
      token = await storage.read(key: _tokenKey);
    } catch (_) {
      token = null; // portachiavi illeggibile (es. backup ripristinato): si riaccede
    }
    if (token != null) {
      api.token = token;
      s._userId = prefs.getString(_userKey);
      s._profile = Profile.tryParse(prefs.getString(_profileKey));
      s.refresh(); // in background: aggiorna il profilo se c'è rete
    }
    return s;
  }

  Future<void> _initGoogle() async {
    if (_googleReady) return;
    await GoogleSignIn.instance.initialize(serverClientId: AppConfig.googleServerClientId);
    _googleReady = true;
  }

  void _setBusy(bool v) {
    _busy = v;
    notifyListeners();
  }

  /// Accesso con Google. Restituisce false se l'utente annulla.
  Future<bool> signInWithGoogle() async {
    if (_busy) return false;
    _setBusy(true);
    try {
      await _initGoogle();
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null) throw const ApiException(0, 'google_no_token');
      final res = await api.post('/auth/google', {'idToken': idToken});
      await _save(
        res['token'] as String,
        res['userId'] as String,
        Profile.fromJson(res['profile'] as Map<String, dynamic>?),
      );
      return true;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return false;
      debugPrint('Google sign-in: ${e.code} ${e.description}');
      throw ApiException(0, 'google_${e.code.name}');
    } finally {
      _setBusy(false);
    }
  }

  /// Rilegge il profilo dal server. Gli errori di rete si ignorano (offline).
  Future<void> refresh() async {
    if (!signedIn) return;
    try {
      final res = await api.get('/me');
      _userId = res['userId'] as String?;
      _setProfile(Profile.fromJson(res['profile'] as Map<String, dynamic>?));
    } on ApiException {
      // 401 è già gestito da _expired; il resto (offline) non è un problema
    }
  }

  /// Aggiorna username, piattaforma e gamertag. Passare `clearPlatform`
  /// per togliere la piattaforma.
  Future<void> updateProfile({String? username, String? platform, bool clearPlatform = false, String? gamertag}) async {
    final body = <String, dynamic>{};
    if (username != null) body['username'] = username.trim();
    if (platform != null || clearPlatform) body['platform'] = platform;
    if (gamertag != null) body['gamertag'] = gamertag.trim().isEmpty ? null : gamertag.trim();
    final res = await api.put('/me/profile', body);
    _setProfile(Profile.fromJson(res['profile'] as Map<String, dynamic>?));
  }

  /// Esce dall'account. La collezione resta sul telefono.
  Future<void> signOut() async {
    try {
      await _initGoogle();
      await GoogleSignIn.instance.signOut();
    } catch (_) {}
    await _clear();
  }

  /// Cancella l'account e TUTTI i dati sul server. Irreversibile.
  Future<void> deleteAccount() async {
    _setBusy(true);
    try {
      await api.delete('/me');
      try {
        await _initGoogle();
        await GoogleSignIn.instance.disconnect();
      } catch (_) {}
      await _clear();
    } finally {
      _setBusy(false);
    }
  }

  Future<void> _save(String token, String userId, Profile profile) async {
    api.token = token;
    _userId = userId;
    await _storage.write(key: _tokenKey, value: token);
    await _prefs.setString(_userKey, userId);
    _setProfile(profile);
  }

  void _setProfile(Profile p) {
    _profile = p;
    _prefs.setString(_profileKey, jsonEncode(p.toJson()));
    notifyListeners();
  }

  void _expired() => _clear();

  Future<void> _clear() async {
    api.token = null;
    _userId = null;
    _profile = null;
    try {
      await _storage.delete(key: _tokenKey);
    } catch (_) {}
    await _prefs.remove(_userKey);
    await _prefs.remove(_profileKey);
    notifyListeners();
  }
}
