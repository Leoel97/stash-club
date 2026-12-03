import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'catalog_repository.dart';
import 'collection_store.dart';
import 'models.dart';
import 'session.dart';

/// Metallo di una medaglia, dal più basso al più alto.
enum MedalTier { bronze, silver, gold, plat }

enum MedalGroup { collection, community, special }

/// Definizione di una medaglia: livelli (metallo + soglia) e da dove
/// prende il valore. I testi sono in `strings.dart` (classe MD).
class MedalDef {
  const MedalDef(this.id, this.group, this.levels, {this.needsAccount = false});
  final String id;
  final MedalGroup group;

  /// Livelli in ordine crescente: (metallo, soglia). Le soglie a 0 vengono
  /// calcolate dal catalogo (es. "tutte le carte").
  final List<(MedalTier, int)> levels;

  /// Medaglie della community: servono l'account e i numeri del server.
  final bool needsAccount;
}

/// Stato calcolato di una medaglia.
class MedalState {
  const MedalState(this.def, this.value, this.thresholds, this.level);
  final MedalDef def;
  final int value;

  /// Soglie effettive (quelle a 0 risolte dal catalogo).
  final List<int> thresholds;

  /// Indice del livello raggiunto, -1 = bloccata.
  final int level;

  bool get unlocked => level >= 0;
  bool get maxed => level == thresholds.length - 1;
  MedalTier? get tier => unlocked ? def.levels[level].$1 : null;

  /// Metallo mostrato: quello raggiunto, oppure (se bloccata) il primo.
  MedalTier get shownTier => tier ?? def.levels.first.$1;

  /// Prossima soglia (o l'ultima se al massimo).
  int get target => thresholds[maxed ? level : level + 1];
  double get progress => maxed ? 1 : (value / target).clamp(0, 1).toDouble();
}

/// Numeri del server per le medaglie della community (GET /me/stats).
class CommunityStats {
  const CommunityStats({this.spots = 0, this.verifiedSpots = 0, this.confirmations = 0, this.friends = 0, this.founder = false});
  final int spots, verifiedSpots, confirmations, friends;
  final bool founder;

  factory CommunityStats.fromJson(Map<String, dynamic> j) => CommunityStats(
        spots: ((j['spots'] as num?) ?? 0).toInt(),
        verifiedSpots: ((j['verifiedSpots'] as num?) ?? 0).toInt(),
        confirmations: ((j['confirmations'] as num?) ?? 0).toInt(),
        friends: ((j['friends'] as num?) ?? 0).toInt(),
        founder: j['founder'] == true,
      );

  Map<String, dynamic> toJson() =>
      {'spots': spots, 'verifiedSpots': verifiedSpots, 'confirmations': confirmations, 'friends': friends, 'founder': founder};
}

/// Calcola le medaglie dai dati dell'app e ricorda quali sono già state
/// mostrate, per far partire l'animazione di sblocco solo una volta.
class MedalsController extends ChangeNotifier {
  MedalsController(this._catalog, this._collection, this._session, this._prefs) {
    _seen = _readSeen();
    _firstRun = !_prefs.containsKey(_seenKey);
    final cached = _prefs.getString(_statsKey);
    if (cached != null && _session.signedIn) {
      try {
        _stats = CommunityStats.fromJson(jsonDecode(cached) as Map<String, dynamic>);
      } catch (_) {}
    }
    _collection.addListener(_recompute);
    _session.addListener(_onSession);
    _recompute();
  }

  static const _seenKey = 'medals_seen';
  static const _statsKey = 'medals_stats';

  /// Città e relative serie (per "Chiavi della città").
  static const cities = {
    'vice': ['fla', 'nar', 'man', 'cdf'],
    'liberty': ['swi', 'pen', 'wra'],
    'santos': ['cor', 'pan', 'pou'],
  };

  static const defs = [
    MedalDef('first', MedalGroup.collection, [(MedalTier.bronze, 1)]),
    MedalDef('collector', MedalGroup.collection,
        [(MedalTier.bronze, 25), (MedalTier.silver, 100), (MedalTier.gold, 250), (MedalTier.plat, 0)]),
    MedalDef('set', MedalGroup.collection,
        [(MedalTier.bronze, 1), (MedalTier.silver, 5), (MedalTier.gold, 10), (MedalTier.plat, 0)]),
    MedalDef('goldrush', MedalGroup.collection, [(MedalTier.bronze, 1), (MedalTier.silver, 10), (MedalTier.gold, 0)]),
    MedalDef('rainbow', MedalGroup.collection, [(MedalTier.gold, 0)]),
    MedalDef('city', MedalGroup.collection, [(MedalTier.bronze, 1), (MedalTier.silver, 2), (MedalTier.gold, 3)]),
    MedalDef('mapper', MedalGroup.community, [(MedalTier.bronze, 1), (MedalTier.silver, 10), (MedalTier.gold, 50)], needsAccount: true),
    MedalDef('hawk', MedalGroup.community, [(MedalTier.bronze, 1), (MedalTier.silver, 5), (MedalTier.gold, 20)], needsAccount: true),
    MedalDef('witness', MedalGroup.community, [(MedalTier.bronze, 1), (MedalTier.silver, 25), (MedalTier.gold, 100)], needsAccount: true),
    MedalDef('crew', MedalGroup.community, [(MedalTier.bronze, 1), (MedalTier.silver, 5), (MedalTier.gold, 15)], needsAccount: true),
    MedalDef('founder', MedalGroup.special, [(MedalTier.plat, 1)], needsAccount: true),
    MedalDef('legend', MedalGroup.special, [(MedalTier.plat, 0)]),
  ];

  final Catalog _catalog;
  final CollectionStore _collection;
  final Session _session;
  final SharedPreferences _prefs;

  CommunityStats? _stats;
  bool _loading = false;
  late Map<String, int> _seen;
  late bool _firstRun;
  List<MedalState> _states = const [];

  /// Medaglie sbloccate (o salite di livello) da mostrare con l'animazione.
  final List<MedalState> pending = [];

  List<MedalState> get states => _states;
  bool get hasStats => _stats != null;
  int get unlockedCount => _states.where((m) => m.unlocked).length;
  MedalState byId(String id) => _states.firstWhere((m) => m.def.id == id);

  Map<String, int> _readSeen() {
    try {
      final raw = _prefs.getString(_seenKey);
      if (raw == null) return {};
      return (jsonDecode(raw) as Map<String, dynamic>).map((k, v) => MapEntry(k, (v as num).toInt()));
    } catch (_) {
      return {};
    }
  }

  void _onSession() {
    if (!_session.signedIn) {
      _stats = null;
      _prefs.remove(_statsKey);
      _recompute();
    } else {
      refreshStats();
    }
  }

  /// Legge dal server i numeri della community (spot, conferme, amici).
  Future<void> refreshStats() async {
    if (!_session.signedIn || _loading) return;
    _loading = true;
    try {
      final res = await _session.api.get('/me/stats');
      _stats = CommunityStats.fromJson(res);
      _prefs.setString(_statsKey, jsonEncode(_stats!.toJson()));
      _recompute();
    } catch (e) {
      // Offline o server non raggiungibile: restano gli ultimi numeri salvati.
      if (kDebugMode) debugPrint('medals: stats non disponibili ($e)');
    } finally {
      _loading = false;
    }
  }

  int _valueOf(String id) {
    final cat = _catalog;
    final col = _collection;
    final st = _stats;
    switch (id) {
      case 'first':
      case 'collector':
        return col.ownedCount;
      case 'set':
        return cat.sets.where((s) => col.ownedInSet(s.id) >= s.size).length;
      case 'goldrush':
        return [for (final s in cat.sets) ...s.cards].where((c) => c.colour == CardColour.gold && col.owns(c.id)).length;
      case 'rainbow':
        return {
          for (final s in cat.sets)
            for (final c in s.cards)
              if (c.colour != CardColour.unknown && col.owns(c.id)) c.colour
        }.length;
      case 'city':
        return cities.values
            .where((ids) => ids.every((id) {
                  final s = cat.sets.where((x) => x.id == id).firstOrNull;
                  return s != null && col.ownedInSet(id) >= s.size;
                }))
            .length;
      case 'mapper':
        return st?.spots ?? 0;
      case 'hawk':
        return st?.verifiedSpots ?? 0;
      case 'witness':
        return st?.confirmations ?? 0;
      case 'crew':
        return st?.friends ?? 0;
      case 'founder':
        return (st?.founder ?? false) ? 1 : 0;
    }
    return 0;
  }

  /// Soglie "0" = tutte quelle disponibili nel catalogo.
  int _all(String id) {
    final cat = _catalog;
    switch (id) {
      case 'collector':
        return cat.totalCards;
      case 'set':
        return cat.sets.length;
      case 'goldrush':
        return [for (final s in cat.sets) ...s.cards].where((c) => c.colour == CardColour.gold).length;
      case 'rainbow':
        return {
          for (final s in cat.sets)
            for (final c in s.cards)
              if (c.colour != CardColour.unknown) c.colour
        }.length;
      case 'legend':
        return defs.length - 1;
    }
    return 1;
  }

  MedalState _state(MedalDef d, int value) {
    final th = [for (final l in d.levels) l.$2 == 0 ? _all(d.id) : l.$2];
    var level = -1;
    for (var i = 0; i < th.length; i++) {
      if (value >= th[i]) level = i;
    }
    return MedalState(d, value, th, level);
  }

  void _recompute() {
    final list = <MedalState>[];
    for (final d in defs) {
      if (d.id == 'legend') continue;
      list.add(_state(d, _valueOf(d.id)));
    }
    final maxed = list.where((m) => m.maxed).length;
    list.add(_state(defs.last, maxed));
    _states = list;

    // Nuovi sblocchi / livelli rispetto a quelli già mostrati.
    final fresh = <MedalState>[];
    var changed = false;
    for (final m in list) {
      final seen = _seen[m.def.id] ?? -1;
      if (m.level > seen) {
        fresh.add(m);
        _seen[m.def.id] = m.level;
        changed = true;
      }
    }
    if (changed || _firstRun) {
      _prefs.setString(_seenKey, jsonEncode(_seen));
    }
    if (fresh.isNotEmpty) {
      // Al primo avvio (o dopo l'accesso) possono sbloccarsi molte medaglie
      // insieme: si mostrano le 3 di metallo più alto, le altre restano
      // comunque sbloccate nella bacheca.
      fresh.sort((a, b) => b.tier!.index.compareTo(a.tier!.index));
      pending.addAll(fresh.take(3));
    }
    _firstRun = false;
    notifyListeners();
  }

  /// La prossima medaglia da festeggiare (e la toglie dalla coda).
  MedalState? takePending() => pending.isEmpty ? null : pending.removeAt(0);
}
