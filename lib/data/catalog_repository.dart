import 'dart:convert';
import 'dart:ui' show Color;

import 'package:flutter/services.dart' show rootBundle;

import 'models.dart';

/// Carica il catalogo delle carte dal JSON incluso nell'app
/// (assets/data/catalog.json). Nessuna chiamata di rete: in futuro
/// potremo scaricare una versione più recente solo se cambia `version`.
class Catalog {
  final int version;
  final List<CardSet> sets;
  const Catalog(this.version, this.sets);

  int get totalCards => sets.fold(0, (sum, s) => sum + s.size);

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

  static Future<Catalog> load() async {
    final raw = await rootBundle.loadString('assets/data/catalog.json');
    final json = jsonDecode(raw) as Map<String, dynamic>;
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
