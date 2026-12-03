import 'package:flutter/foundation.dart';

import 'api_client.dart';
import 'session.dart';

/// Una riga della lista amici: amicizia accettata, richiesta ricevuta
/// (`incoming`) o richiesta inviata (`outgoing`).
class Friend {
  const Friend({required this.userId, required this.username, this.platform, required this.accepted, required this.incoming});
  final String userId;
  final String username;
  final String? platform;
  final bool accepted;
  final bool incoming;

  factory Friend.fromJson(Map<String, dynamic> j) => Friend(
        userId: j['userId'] as String,
        username: (j['username'] as String?) ?? '?',
        platform: j['platform'] as String?,
        accepted: j['status'] == 'accepted',
        incoming: j['direction'] == 'in',
      );
}

/// Risultato della ricerca utenti.
class UserHit {
  const UserHit(this.username, this.platform);
  final String username;
  final String? platform;
}

/// Amici e richieste d'amicizia (solo con account).
class FriendsController extends ChangeNotifier {
  FriendsController(this._session) {
    _session.addListener(_onSession);
  }

  final Session _session;
  List<Friend> _items = const [];
  bool loading = false;
  bool loadedOnce = false;

  /// Amico di cui mostrare gli spot sulla mappa (scelto dal Profilo).
  /// La Shell passa alla scheda Mappa, la mappa filtra e inquadra i suoi spot.
  final mapFocus = ValueNotifier<Friend?>(null);
  ApiException? error;

  List<Friend> get accepted => _items.where((f) => f.accepted).toList();
  List<Friend> get incoming => _items.where((f) => !f.accepted && f.incoming).toList();
  List<Friend> get outgoing => _items.where((f) => !f.accepted && !f.incoming).toList();
  /// true se [username] è un amico (amicizia accettata).
  bool isFriend(String? username) =>
      username != null && _items.any((f) => f.accepted && f.username.toLowerCase() == username.toLowerCase());

  void showOnMap(Friend f) {
    // Prima a null: così anche toccando di nuovo lo stesso amico la mappa
    // si riapre e lo inquadra.
    mapFocus.value = null;
    mapFocus.value = f;
  }

  bool isKnown(String username) => _items.any((f) => f.username.toLowerCase() == username.toLowerCase());

  void _onSession() {
    if (!_session.signedIn && (_items.isNotEmpty || loadedOnce)) {
      _items = const [];
      loadedOnce = false;
      mapFocus.value = null;
      notifyListeners();
    }
  }

  Future<void> load() async {
    if (!_session.signedIn || loading) return;
    loading = true;
    error = null;
    notifyListeners();
    try {
      final res = await _session.api.get('/friends');
      _items = (res['friends'] as List).map((e) => Friend.fromJson(e as Map<String, dynamic>)).toList();
      loadedOnce = true;
      // Se l'amico mostrato sulla mappa è stato rimosso, si torna a tutti.
      final focus = mapFocus.value;
      if (focus != null && !isFriend(focus.username)) mapFocus.value = null;
    } on ApiException catch (e) {
      error = e;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<List<UserHit>> search(String q) async {
    if (q.trim().length < 2) return const [];
    final res = await _session.api.get('/users/search?q=${Uri.encodeQueryComponent(q.trim())}');
    final me = _session.profile?.username?.toLowerCase();
    return (res['users'] as List)
        .map((e) => UserHit((e as Map<String, dynamic>)['username'] as String, e['platform'] as String?))
        .where((u) => u.username.toLowerCase() != me)
        .toList();
  }

  /// Invia la richiesta. Restituisce true se siete diventati subito amici
  /// (l'altro ti aveva già chiesto l'amicizia).
  Future<bool> request(String username) async {
    final res = await _session.api.post('/friends/request', {'username': username});
    await load();
    return res['status'] == 'accepted';
  }

  Future<void> accept(Friend f) async {
    await _session.api.post('/friends/${f.userId}/accept');
    await load();
  }

  /// Rifiuta, annulla o rimuove.
  Future<void> remove(Friend f) async {
    await _session.api.delete('/friends/${f.userId}');
    await load();
  }
}
