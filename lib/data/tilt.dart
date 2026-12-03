import 'dart:async';
import 'dart:ui' show Offset;

import 'package:flutter/foundation.dart';
import 'package:sensors_plus/sensors_plus.dart';

/// Inclinazione del telefono, da -1 a 1 su entrambi gli assi, per far
/// muovere riflessi e rotazione delle medaglie.
///
/// Usa l'accelerometro (la gravità) rispetto a una posizione "di riposo"
/// che si adatta piano piano a come tieni il telefono: così la medaglia
/// sta dritta in mano e reagisce solo ai movimenti.
/// Si accende solo mentre qualche medaglia è a schermo ([acquire]/[release]).
class Tilt extends ValueNotifier<Offset> {
  Tilt._() : super(Offset.zero);
  static final Tilt instance = Tilt._();

  StreamSubscription<AccelerometerEvent>? _sub;
  int _users = 0;
  double? _baseX, _baseY;
  double _x = 0, _y = 0;

  /// Un dito sulla medaglia ha la precedenza sul sensore.
  Offset? _touch;

  void acquire() {
    _users++;
    if (_sub != null) return;
    try {
      _sub = accelerometerEventStream(samplingPeriod: SensorInterval.gameInterval).listen(
        _onEvent,
        onError: (Object e) {
          if (kDebugMode) debugPrint('tilt: sensore non disponibile ($e)');
          _sub?.cancel();
          _sub = null;
        },
        cancelOnError: true,
      );
    } catch (e) {
      if (kDebugMode) debugPrint('tilt: sensore non disponibile ($e)');
    }
  }

  void release() {
    _users = (_users - 1).clamp(0, 1 << 20);
    if (_users == 0) {
      _sub?.cancel();
      _sub = null;
      _baseX = _baseY = null;
      _touch = null;
      value = Offset.zero;
    }
  }

  void _onEvent(AccelerometerEvent e) {
    // Posizione di riposo: segue lentamente l'impugnatura.
    _baseX = _baseX == null ? e.x : _baseX! + (e.x - _baseX!) * .02;
    _baseY = _baseY == null ? e.y : _baseY! + (e.y - _baseY!) * .02;
    // ±3.5 m/s² (circa ±20°) = inclinazione piena.
    final tx = (-(e.x - _baseX!) / 3.5).clamp(-1.0, 1.0);
    final ty = ((e.y - _baseY!) / 3.5).clamp(-1.0, 1.0);
    // Smorzamento: niente tremolii.
    _x += (tx - _x) * .18;
    _y += (ty - _y) * .18;
    if (_touch == null) value = Offset(_x, _y);
  }

  /// Inclinazione col dito (da -1 a 1), null quando il dito si alza.
  void touch(Offset? t) {
    _touch = t;
    value = t ?? Offset(_x, _y);
  }
}
