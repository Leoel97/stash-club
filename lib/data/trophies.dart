import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'session.dart';
import 'trophy_list.dart';

enum TrophyGrade { plat, gold, silver, bronze }

/// Un trofeo PlayStation / achievement Xbox di GTA VI.
class Trophy {
  const Trophy(this.id, this.name, this.grade, this.gamerscore,
      {required this.hidden, required this.target, required this.en, required this.it});

  final String id;

  /// Nome ufficiale (uguale in tutte le lingue).
  final String name;
  final TrophyGrade grade;
  final int gamerscore;

  /// Nascosto nel gioco (spoiler della storia).
  final bool hidden;

  /// Contatore del gioco (es. 250 acrobazie), 0 se non c'è.
  final int target;
  final String en, it;

  String description(bool italian) => italian ? it : en;
}

/// Trofei spuntati a mano. Salvati sul telefono e, con l'account,
/// sincronizzati sul server (GET/PUT /me/trophies, unione dei due elenchi).
/// Il platino si spunta da solo quando ci sono tutti gli altri.
class TrophiesController extends ChangeNotifier {
  TrophiesController(this._session, this._prefs) {
    _done.addAll(_prefs.getStringList(_key) ?? const []);
    _done.retainWhere(_ids.contains);
    _session.addListener(_onSession);
    _wasSignedIn = _session.signedIn;
    if (_wasSignedIn) pull();
  }

  static const _key = 'trophies_v1';
  static final _ids = {for (final t in trophyList) t.id};
  static final platinum = trophyList.firstWhere((t) => t.grade == TrophyGrade.plat);

  final Session _session;
  final SharedPreferences _prefs;
  final Set<String> _done = {};
  bool _wasSignedIn = false;
  Timer? _pushTimer;

  List<Trophy> get all => trophyList;
  bool has(Trophy t) => _done.contains(t.id);
  int get count => _done.length;
  int get gamerscore => trophyList.where(has).fold(0, (a, t) => a + t.gamerscore);
  static int get totalGamerscore => trophyList.fold(0, (a, t) => a + t.gamerscore);
  int countOf(TrophyGrade g) => trophyList.where((t) => t.grade == g && has(t)).length;
  static int totalOf(TrophyGrade g) => trophyList.where((t) => t.grade == g).length;

  void _onSession() {
    final now = _session.signedIn;
    if (now && !_wasSignedIn) pull();
    _wasSignedIn = now;
  }

  /// Spunta o toglie un trofeo. Restituisce true se così è arrivato il platino.
  bool toggle(Trophy t) {
    if (t.grade == TrophyGrade.plat) return false; // si spunta da solo
    final hadPlat = _done.contains(platinum.id);
    if (!_done.remove(t.id)) _done.add(t.id);
    _syncPlatinum();
    _save();
    _schedulePush();
    notifyListeners();
    return !hadPlat && _done.contains(platinum.id);
  }

  void _syncPlatinum() {
    final others = trophyList.where((t) => t.grade != TrophyGrade.plat).every((t) => _done.contains(t.id));
    if (others) {
      _done.add(platinum.id);
    } else {
      _done.remove(platinum.id);
    }
  }

  void _save() => _prefs.setStringList(_key, _done.toList()..sort());

  /// Unisce i trofei del server con quelli del telefono.
  Future<void> pull() async {
    if (!_session.signedIn) return;
    try {
      final res = await _session.api.get('/me/trophies');
      final remote = ((res['trophies'] as List?) ?? const []).cast<String>().where(_ids.contains).toSet();
      final before = {..._done};
      _done.addAll(remote);
      _syncPlatinum();
      if (!setEquals(before, _done)) {
        _save();
        notifyListeners();
      }
      if (!setEquals(remote, _done)) await _push();
    } catch (e) {
      if (kDebugMode) debugPrint('trofei: sincronizzazione non riuscita ($e)');
    }
  }

  /// Tocchi ravvicinati = un solo invio.
  void _schedulePush() {
    if (!_session.signedIn) return;
    _pushTimer?.cancel();
    _pushTimer = Timer(const Duration(milliseconds: 900), _push);
  }

  Future<void> _push() async {
    if (!_session.signedIn) return;
    try {
      await _session.api.put('/me/trophies', {'trophies': _done.toList()});
    } catch (e) {
      // Riprova al prossimo avvio/accesso (pull unisce e reinvia).
      if (kDebugMode) debugPrint('trofei: invio non riuscito ($e)');
    }
  }

  @override
  void dispose() {
    _pushTimer?.cancel();
    _session.removeListener(_onSession);
    super.dispose();
  }
}
