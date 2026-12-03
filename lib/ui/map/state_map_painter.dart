import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';

/// Mappa di Leonida disegnata da noi (stile Stash Club), con la geografia
/// del gioco: costa, isole, laghi, città, spiagge, rilievi, strade.
///
/// I contorni sono in `assets/data/leonida_map.json`, in coordinate
/// 1060×1403: sono le stesse coordinate degli spot salvati sul server.
/// Non cambiarle senza migrare gli spot.
class StateMapPainter extends CustomPainter {
  const StateMapPainter();

  static const baseSize = Size(1060, 1403);

  /// Centro di Vice City (vista iniziale della mappa).
  static const viceCity = Offset(720, 700);

  static _MapData? _data;

  /// Da chiamare una volta all'avvio (main.dart) prima di mostrare la mappa.
  static Future<void> load() async {
    final j = jsonDecode(await rootBundle.loadString('assets/data/leonida_map.json')) as Map<String, dynamic>;
    _data = _MapData.fromJson(j);
  }

  // ───────────── luoghi e regioni ─────────────

  /// Etichette della mappa (contee, regioni, luoghi), con la loro contea.
  static List<MapLabel> get labels => _data?.labels ?? const [];

  /// Etichetta del punto [p]: "Luogo · Contea", oppure solo la contea.
  /// La contea è quella del nome più vicino (ogni luogo sa in che contea
  /// si trova); il luogo compare solo se il punto è abbastanza vicino.
  static String regionAt(Offset p) {
    final all = labels;
    if (all.isEmpty) return 'Leonida';
    MapLabel? nearest;
    MapLabel? nearestPlace;
    var best = double.infinity, bestPlace = double.infinity;
    for (final l in all) {
      final d = (l.pos - p).distance;
      if (d < best) {
        best = d;
        nearest = l;
      }
      if (l.kind != MapLabelKind.county && d < bestPlace) {
        bestPlace = d;
        nearestPlace = l;
      }
    }
    final county = nearest!.county;
    final placeRadius = nearestPlace?.kind == MapLabelKind.region ? 90.0 : 45.0;
    if (nearestPlace != null && bestPlace <= placeRadius && nearestPlace.name != county) {
      return '${nearestPlace.name} · $county';
    }
    return county;
  }

  // ───────────── disegno ─────────────

  @override
  void paint(Canvas canvas, Size size) {
    final data = _data;
    canvas.save();
    canvas.scale(size.width / baseSize.width, size.height / baseSize.height);

    const water = Color(0xFF3F8DA8);
    const shallows = Color(0xFF68B4C5);
    const land = Color(0xFF86AD8F);
    const hills = Color(0xFF769E80);
    const urban = Color(0xFFAEB3BA);
    const sand = Color(0xFFE0D6AE);
    const lake = Color(0xFF4E9DB6);
    const coast = Color(0xFFD9CFA6);

    canvas.drawRect(Offset.zero & baseSize, Paint()..color = water);

    // Onde leggere sul mare.
    final wave = Paint()
      ..color = Colors.white.withValues(alpha: .05)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    for (double y = 24; y < baseSize.height; y += 40) {
      for (double x = (y ~/ 40).isEven ? 12 : 32; x < baseSize.width; x += 52) {
        canvas.drawArc(Rect.fromLTWH(x, y, 14, 8), math.pi, math.pi, false, wave);
      }
    }
    if (data == null) {
      canvas.restore();
      return;
    }

    // Acque basse attorno alla costa (alone sfumato).
    canvas.drawPath(
      data.land,
      Paint()
        ..color = shallows
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14
        ..strokeJoin = StrokeJoin.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.drawPath(data.land, Paint()..color = land);
    canvas.drawPath(data.hills, Paint()..color = hills);
    canvas.drawPath(data.sand, Paint()..color = sand);
    canvas.drawPath(data.urban, Paint()..color = urban);

    // Trama dei quartieri: griglia leggera dentro le città.
    canvas.save();
    canvas.clipPath(data.urban);
    final grid = Paint()
      ..color = Colors.white.withValues(alpha: .16)
      ..strokeWidth = .6;
    final b = data.urban.getBounds();
    for (var x = b.left; x < b.right; x += 7) {
      canvas.drawLine(Offset(x, b.top), Offset(x, b.bottom), grid);
    }
    for (var y = b.top; y < b.bottom; y += 7) {
      canvas.drawLine(Offset(b.left, y), Offset(b.right, y), grid);
    }
    canvas.restore();

    canvas.drawPath(data.lakes, Paint()..color = lake);
    canvas.drawPath(
      data.land,
      Paint()
        ..color = coast
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1,
    );

    // Strade e ponti (aree sottili già con la loro larghezza).
    canvas.drawPath(data.roads, Paint()..color = const Color(0xFFF6EED3));

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _MapData {
  _MapData({
    required this.land,
    required this.lakes,
    required this.urban,
    required this.sand,
    required this.hills,
    required this.roads,
    required this.labels,
  });

  final Path land, lakes, urban, sand, hills, roads;
  final List<MapLabel> labels;

  /// Poligoni (con eventuali buchi, regola pari-dispari).
  static Path _polys(dynamic list, {bool closed = true, dynamic holes}) {
    final path = Path()..fillType = PathFillType.evenOdd;
    for (final raw in (holes as List? ?? const [])) {
      final p = (raw as List).cast<num>();
      if (p.length < 6) continue;
      path.moveTo(p[0].toDouble(), p[1].toDouble());
      for (var i = 2; i + 1 < p.length; i += 2) {
        path.lineTo(p[i].toDouble(), p[i + 1].toDouble());
      }
      path.close();
    }
    for (final raw in (list as List? ?? const [])) {
      final p = (raw as List).cast<num>();
      if (p.length < 4) continue;
      path.moveTo(p[0].toDouble(), p[1].toDouble());
      for (var i = 2; i + 1 < p.length; i += 2) {
        path.lineTo(p[i].toDouble(), p[i + 1].toDouble());
      }
      if (closed) path.close();
    }
    return path;
  }

  factory _MapData.fromJson(Map<String, dynamic> j) => _MapData(
        land: _polys(j['land']),
        lakes: _polys(j['lakes']),
        urban: _polys(j['urban'], holes: j['urbanHoles']),
        sand: _polys(j['sand']),
        hills: _polys(j['hills']),
        roads: _polys(j['roads'], holes: j['roadHoles']),
        labels: [
          for (final l in (j['labels'] as List? ?? const []))
            MapLabel(
              name: l['name'] as String,
              county: l['county'] as String,
              pos: Offset((l['x'] as num).toDouble(), (l['y'] as num).toDouble()),
              kind: switch (l['kind']) {
                'county' => MapLabelKind.county,
                'region' => MapLabelKind.region,
                _ => MapLabelKind.place,
              },
            ),
        ],
      );
}

enum MapLabelKind { county, region, place }

/// Un nome sulla mappa: contea, regione ufficiale o luogo (quartiere, isola…).
class MapLabel {
  const MapLabel({required this.name, required this.county, required this.pos, required this.kind});
  final String name;
  final String county;
  final Offset pos;
  final MapLabelKind kind;
}
