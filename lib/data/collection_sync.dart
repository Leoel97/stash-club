import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api_client.dart';
import 'collection_store.dart';
import 'session.dart';

enum SyncStatus { off, syncing, synced, pending }

/// Sincronizza la collezione col server quando c'è un account.
///
/// Regole (semplici e prevedibili):
/// - Primo accesso: la collezione locale e quella online vengono UNITE.
/// - Ogni modifica locale viene inviata dopo 2 secondi (le modifiche
///   ravvicinate partono insieme). Se si è offline resta "in attesa"
///   e riparte al prossimo avvio o alla prossima modifica.
/// - Avvio dell'app senza modifiche in sospeso: vince la copia online
///   (così si vedono le modifiche fatte su un altro telefono).
class CollectionSync {
  CollectionSync(this._session, this._collection, this._prefs) {
    _collection.addListener(_onLocalChange);
    _session.addListener(_onSessionChange);
    _wasSignedIn = _session.signedIn;
    if (_session.signedIn) _startup();
  }

  static const _dirtyKey = 'sync_dirty';

  final Session _session;
  final CollectionStore _collection;
  final SharedPreferences _prefs;

  final status = ValueNotifier<SyncStatus>(SyncStatus.off);
  Timer? _debounce;
  bool _applyingRemote = false;
  bool _wasSignedIn = false;
  int _localVersion = 0;

  bool get _dirty => _prefs.getBool(_dirtyKey) ?? false;
  set _dirty(bool v) => _prefs.setBool(_dirtyKey, v);

  void _onSessionChange() {
    final now = _session.signedIn;
    if (now && !_wasSignedIn) {
      _pull(merge: true);
    } else if (!now && _wasSignedIn) {
      _debounce?.cancel();
      _dirty = false;
      status.value = SyncStatus.off;
    }
    _wasSignedIn = now;
  }

  void _startup() {
    if (_dirty) {
      _push();
    } else {
      _pull(merge: false);
    }
  }

  void _onLocalChange() {
    if (_applyingRemote || !_session.signedIn) return;
    _localVersion++;
    _dirty = true;
    status.value = SyncStatus.pending;
    _debounce?.cancel();
    _debounce = Timer(const Duration(seconds: 2), _push);
  }

  Future<void> _pull({required bool merge}) async {
    status.value = SyncStatus.syncing;
    try {
      final res = await _session.api.get('/me/collection');
      final owned = (res['owned'] as List? ?? const []).cast<String>();
      final spares = (res['spares'] as Map<String, dynamic>? ?? const {}).map((k, v) => MapEntry(k, (v as num).toInt()));
      _applyingRemote = true;
      try {
        if (merge) {
          _collection.mergeFrom(owned, spares);
        } else {
          _collection.replaceWith(owned, spares);
        }
      } finally {
        _applyingRemote = false;
      }
      // Dopo un'unione la copia online va aggiornata con il risultato.
      if (merge) {
        await _push();
      } else {
        status.value = SyncStatus.synced;
      }
    } on ApiException {
      status.value = _session.signedIn ? SyncStatus.pending : SyncStatus.off;
      if (merge && _session.signedIn) _dirty = true; // riproverà al prossimo avvio
    }
  }

  Future<void> _push() async {
    if (!_session.signedIn) return;
    final version = _localVersion;
    status.value = SyncStatus.syncing;
    try {
      await _session.api.put('/me/collection', _collection.toJson());
      if (version == _localVersion) {
        _dirty = false;
        status.value = SyncStatus.synced;
      }
    } on ApiException {
      if (_session.signedIn) {
        _dirty = true;
        status.value = SyncStatus.pending;
      }
    }
  }

  /// Riprova subito (pulsante nel profilo, trascina giù per aggiornare).
  Future<void> retry() async {
    if (!_session.signedIn) return;
    return _dirty ? _push() : _pull(merge: false);
  }
}
