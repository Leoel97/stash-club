import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// La collezione dell'utente, salvata solo sul telefono (local-first).
/// `owned`: id delle carte possedute. `spares`: numero di doppie per carta.
/// Con un account collegato, [CollectionSync] lo sincronizza col server.
class CollectionStore extends ChangeNotifier {
  CollectionStore._(this._prefs, this._owned, this._spares);

  static const _key = 'collection_v1';
  final SharedPreferences _prefs;
  final Set<String> _owned;
  final Map<String, int> _spares;

  /// L'ultima carta aggiunta: la vetrina la usa per l'animazione di caduta.
  String? lastStashed;

  static Future<CollectionStore> load(SharedPreferences prefs) async {
    final raw = prefs.getString(_key);
    if (raw == null) return CollectionStore._(prefs, <String>{}, <String, int>{});
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      final owned = (m['owned'] as List).cast<String>().toSet();
      final spares = (m['spares'] as Map<String, dynamic>).map((k, v) => MapEntry(k, v as int));
      return CollectionStore._(prefs, owned, spares);
    } catch (_) {
      // Dato corrotto: si riparte da zero invece di bloccare l'app.
      return CollectionStore._(prefs, <String>{}, <String, int>{});
    }
  }

  bool owns(String id) => _owned.contains(id);
  int sparesOf(String id) => _spares[id] ?? 0;
  int get ownedCount => _owned.length;
  int get totalSpares => _spares.values.fold(0, (a, b) => a + b);
  int ownedInSet(String setId) => _owned.where((id) => id.startsWith('$setId-')).length;

  void stash(String id) {
    if (_owned.add(id)) {
      lastStashed = id;
      _save();
    }
  }

  void unstash(String id) {
    _owned.remove(id);
    _spares.remove(id);
    if (lastStashed == id) lastStashed = null;
    _save();
  }

  void addSpare(String id) {
    if (!_owned.contains(id)) return;
    _spares[id] = sparesOf(id) + 1;
    _save();
  }

  void removeSpare(String id) {
    final n = sparesOf(id) - 1;
    if (n <= 0) {
      _spares.remove(id);
    } else {
      _spares[id] = n;
    }
    _save();
  }

  /// Stato completo, nel formato dell'API (`PUT /me/collection`).
  Map<String, dynamic> toJson() => {'owned': _owned.toList(), 'spares': Map<String, int>.of(_spares)};

  /// Unisce la collezione online a quella locale (primo accesso):
  /// nessuna carta va persa, per le doppie vince il numero più alto.
  void mergeFrom(Iterable<String> owned, Map<String, int> spares) {
    _owned.addAll(owned);
    spares.forEach((id, n) {
      if (_owned.contains(id) && n > sparesOf(id)) _spares[id] = n;
    });
    _save();
  }

  /// Sostituisce la collezione locale con quella online (avvii successivi:
  /// così anche le carte tolte da un altro telefono spariscono qui).
  void replaceWith(Iterable<String> owned, Map<String, int> spares) {
    _owned
      ..clear()
      ..addAll(owned);
    _spares
      ..clear()
      ..addAll({for (final e in spares.entries) if (_owned.contains(e.key) && e.value > 0) e.key: e.value});
    if (lastStashed != null && !_owned.contains(lastStashed)) lastStashed = null;
    _save();
  }

  void _save() {
    notifyListeners();
    _prefs.setString(_key, jsonEncode({'owned': _owned.toList(), 'spares': _spares}));
  }
}
