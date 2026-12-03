import 'dart:convert';
import 'dart:ui' show Color;

import 'package:flutter/services.dart' show rootBundle;
import 'package:shared_preferences/shared_preferences.dart';

import 'api_client.dart';
import 'models.dart';

/// Il catalogo delle carte (serie → carte, ogni carta = personaggio + colore).
///
/// Da dove arriva:
/// 1. una copia è inclusa nell'app (assets/data/catalog.json), così
///    funziona anche offline al primo avvio;
/// 2. il server ha sempre l'ultima versione (`GET /catalog`): l'app la
///    scarica in background e la salva; dal prossimo avvio usa quella,
///    se è più recente. Così nomi e colori scoperti dalla community
///    arrivano a tutti senza una nuova versione dell'app.
class Catalog {
  final int version;
  final List<CardSet> sets;
  const Catalog(this.version, this.sets);

  static const _cacheKey = 'catalog_cache';

  int get totalCards => sets.fold(0, (sum, s) => sum + s.size);

  /// Id di tutte le carte documentate.
  Set<String> get allIds => {for (final s in sets) for (final c in s.cards) c.id};

  CardSet setById(String id) => sets.firstWhere((s) => s.id == id, orElse: () => sets.first);

  /// Ricerca per nome su tutte le serie (senza distinzione maiuscole/accenti base).
  List<CardEntry> search(String query) {
    final q = _norm(query);
    if (q.isEmpty) return const [];
    return [
      for (final s in sets)
        for (final c in s.cards)
          if (_norm(c.name).contains(q) || _norm(s.name).contains(q)) c,
    ];
  }

  static String _norm(String v) => v
      .toLowerCase()
      .replaceAll(RegExp('[áàâä]'), 'a')
      .replaceAll(RegExp('[éèêë]'), 'e')
      .replaceAll(RegExp('[íìîï]'), 'i')
      .replaceAll(RegExp('[óòôö]'), 'o')
      .replaceAll(RegExp('[úùûü]'), 'u')
      .trim();

  /// Catalogo da usare a questo avvio: quello scaricato se più recente,
  /// altrimenti quello incluso nell'app.
  static Future<Catalog> load(SharedPreferences prefs) async {
    final bundled = fromJson(jsonDecode(await rootBundle.loadString('assets/data/catalog.json')) as Map<String, dynamic>);
    final cached = prefs.getString(_cacheKey);
    if (cached != null) {
      try {
        final c = fromJson(jsonDecode(cached) as Map<String, dynamic>);
        if (c.version > bundled.version) return c;
      } catch (_) {
        await prefs.remove(_cacheKey); // copia rovinata: si torna a quella dell'app
      }
    }
    return bundled;
  }

  /// Chiede al server se c'è un catalogo più nuovo e, se sì, lo salva
  /// per il prossimo avvio. Silenzioso: senza rete non succede niente.
  Future<bool> fetchUpdate(ApiClient api, SharedPreferences prefs) async {
    try {
      final res = await api.get('/catalog?v=$version');
      if (res['upToDate'] == true || res['sets'] == null) return false;
      final fresh = fromJson(res); // valida prima di salvare
      if (fresh.version <= version) return false;
      await prefs.setString(_cacheKey, jsonEncode(res));
      return true;
    } catch (_) {
      return false;
    }
  }

  static Catalog fromJson(Map<String, dynamic> json) {
    final sets = <CardSet>[];
    for (final s in json['sets'] as List) {
      final m = s as Map<String, dynamic>;
      final id = m['id'] as String;
      sets.add(CardSet(
        id: id,
        name: m['name'] as String,
        team: m['team'] as String,
        size: m['size'] as int,
        color: _hex(m['color'] as String),
        cards: [
          for (final c in m['cards'] as List)
            CardEntry(
              id: c['id'] as String,
              number: c['number'] as int,
              name: c['name'] as String,
              colour: CardColour.parse(c['colour'] as String),
              setId: id,
            ),
        ],
      ));
    }
    return Catalog(json['version'] as int, sets);
  }

  static Color _hex(String v) => Color(int.parse('FF${v.replaceFirst('#', '')}', radix: 16));
}
