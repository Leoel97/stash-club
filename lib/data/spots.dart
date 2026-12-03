import 'dart:ui' show Offset;

import 'package:flutter/foundation.dart';

import '../app/config.dart';
import 'api_client.dart';
import 'session.dart';

/// Una segnalazione della community: dove si trova una carta.
/// [pos] è in coordinate della mappa (0..1060 × 0..1403).
class Spot {
  const Spot({
    required this.id,
    required this.cardId,
    required this.pos,
    required this.area,
    required this.text,
    required this.lang,
    required this.author,
    required this.createdAt,
    required this.found,
    required this.foundByMe,
    required this.photoIds,
  });

  /// Con almeno questo numero di conferme "Trovata" lo spot è "Verificato".
  static const verifiedAt = 3;

  final String id;
  final String cardId;
  final Offset pos;
  final String? area;
  final String text;
  final String lang; // 'en' | 'it': lingua in cui è stato scritto
  final String? author;
  final DateTime createdAt;
  final int found;
  final bool foundByMe;
  final List<String> photoIds;

  bool get verified => found >= verifiedAt;

  String photoUrl(String photoId) => '${AppConfig.apiBaseUrl}/photos/$photoId';

  /// "ora", "5m", "3h", "2g" … (abbreviazioni neutre per EN/IT).
  String ago({bool it = false}) {
    final d = DateTime.now().difference(createdAt);
    if (d.inMinutes < 1) return it ? 'ora' : 'now';
    if (d.inHours < 1) return '${d.inMinutes}m';
    if (d.inDays < 1) return '${d.inHours}h';
    return it ? '${d.inDays}g' : '${d.inDays}d';
  }

  Spot copyWith({int? found, bool? foundByMe}) => Spot(
        id: id,
        cardId: cardId,
        pos: pos,
        area: area,
        text: text,
        lang: lang,
        author: author,
        createdAt: createdAt,
        found: found ?? this.found,
        foundByMe: foundByMe ?? this.foundByMe,
        photoIds: photoIds,
      );

  factory Spot.fromJson(Map<String, dynamic> j) => Spot(
        id: j['id'] as String,
        cardId: j['cardId'] as String,
        pos: Offset((j['x'] as num).toDouble(), (j['y'] as num).toDouble()),
        area: j['area'] as String?,
        text: j['text'] as String,
        lang: (j['lang'] as String?) ?? 'en',
        author: j['author'] as String?,
        createdAt: DateTime.fromMillisecondsSinceEpoch(((j['createdAt'] as num?) ?? 0).toInt() * 1000),
        found: ((j['found'] as num?) ?? 0).toInt(),
        foundByMe: j['foundByMe'] == true,
        photoIds: ((j['photoIds'] as List?) ?? const []).cast<String>(),
      );
}

/// Errore "spot già presente qui": contiene lo spot esistente.
class DuplicateSpot implements Exception {
  const DuplicateSpot(this.existing);
  final Spot existing;
}

/// Una foto pronta da inviare (già compressa dal selettore).
class SpotPhoto {
  const SpotPhoto(this.bytes, this.mime);
  final Uint8List bytes;
  final String mime;
}

/// Gli spot della mappa: lettura (anche senza account), "Trovata",
/// segnalazione, cancellazione e pubblicazione.
class SpotsController extends ChangeNotifier {
  SpotsController(this._session) {
    // Al cambio di account cambia "Trovata da me": si ricarica.
    _session.addListener(_onSession);
    _wasSignedIn = _session.signedIn;
  }

  final Session _session;
  bool _wasSignedIn = false;

  List<Spot> _spots = const [];
  bool loading = false;
  bool loadedOnce = false;
  ApiException? error;
  DateTime? _lastLoad;

  List<Spot> get spots => _spots;

  void _onSession() {
    if (_session.signedIn != _wasSignedIn) {
      _wasSignedIn = _session.signedIn;
      load(force: true);
    }
  }

  /// true se lo spot è stato pubblicato dall'utente collegato.
  bool isMine(Spot s) {
    final me = _session.profile?.username;
    return me != null && s.author != null && s.author!.toLowerCase() == me.toLowerCase();
  }

  /// Ricarica dal server. Senza [force] non ricarica se l'ultima lettura
  /// è di meno di 30 secondi fa (si entra spesso nella scheda Mappa).
  Future<void> load({bool force = false}) async {
    if (loading) return;
    if (!force && _lastLoad != null && DateTime.now().difference(_lastLoad!) < const Duration(seconds: 30)) return;
    loading = true;
    notifyListeners();
    try {
      final res = await _session.api.get('/spots');
      _spots = (res['spots'] as List).map((e) => Spot.fromJson(e as Map<String, dynamic>)).toList();
      error = null;
      loadedOnce = true;
      _lastLoad = DateTime.now();
    } on ApiException catch (e) {
      error = e;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  /// Spot da mostrare sulla mappa perché aperto da un link condiviso.
  /// La Shell passa alla scheda Mappa, la mappa lo seleziona e lo inquadra.
  final focusSpot = ValueNotifier<Spot?>(null);

  /// Apre uno spot da un link (`stashclub://spot/<id>`): lo prende dalla lista
  /// o, se non c'è, dal server. Restituisce false se non esiste più.
  Future<bool> openFromLink(String id) async {
    var spot = _spots.where((s) => s.id == id).firstOrNull;
    if (spot == null) {
      try {
        final res = await _session.api.get('/spots/$id');
        spot = Spot.fromJson(res['spot'] as Map<String, dynamic>);
        _spots = [..._spots, spot];
        notifyListeners();
      } catch (_) {
        return false;
      }
    }
    focusSpot.value = null; // stesso spot due volte = si riapre comunque
    focusSpot.value = spot;
    return true;
  }

  /// Spot di un amico. La lista generale ha un limite di 2000 spot:
  /// qui si aggiungono quelli dell'amico che non c'erano.
  /// Restituisce gli spot dell'amico.
  Future<List<Spot>> loadFriend(String userId) async {
    final res = await _session.api.get('/friends/$userId/spots');
    final theirs = (res['spots'] as List).map((e) => Spot.fromJson(e as Map<String, dynamic>)).toList();
    final known = {for (final s in _spots) s.id};
    final extra = theirs.where((s) => !known.contains(s.id)).toList();
    if (extra.isNotEmpty) {
      _spots = [..._spots, ...extra];
      notifyListeners();
    }
    return theirs;
  }

  void _replace(Spot s) {
    _spots = [for (final x in _spots) x.id == s.id ? s : x];
    notifyListeners();
  }

  /// "Trovata": aggiunge o toglie la conferma. Aggiorna subito la UI
  /// e la riallinea con la risposta del server.
  Future<void> toggleFound(Spot s) async {
    _replace(s.copyWith(foundByMe: !s.foundByMe, found: s.found + (s.foundByMe ? -1 : 1)));
    try {
      final res = await _session.api.post('/spots/${s.id}/confirm');
      _replace(s.copyWith(foundByMe: res['foundByMe'] == true, found: (res['found'] as num).toInt()));
    } catch (_) {
      _replace(s); // torna com'era
      rethrow;
    }
  }

  /// Segnala uno spot sbagliato. Se il server lo nasconde, sparisce dalla mappa.
  Future<void> report(Spot s) async {
    final res = await _session.api.post('/spots/${s.id}/report', {'reason': 'wrong_spot'});
    if (res['hidden'] == true) {
      _spots = _spots.where((x) => x.id != s.id).toList();
      notifyListeners();
    }
  }

  Future<void> delete(Spot s) async {
    await _session.api.delete('/spots/${s.id}');
    _spots = _spots.where((x) => x.id != s.id).toList();
    notifyListeners();
  }

  /// Pubblica uno spot. Lancia [DuplicateSpot] se la stessa carta è già
  /// segnalata nello stesso punto.
  Future<Spot> create({
    required String cardId,
    required Offset pos,
    required String text,
    required String lang,
    String? area,
    List<SpotPhoto> photos = const [],
  }) async {
    final files = <ApiFile>[
      for (var i = 0; i < photos.length && i < 2; i++)
        ApiFile(
          field: 'photo$i',
          bytes: photos[i].bytes,
          mime: photos[i].mime,
          filename: 'photo$i.${photos[i].mime.split('/').last}',
        ),
    ];
    try {
      final res = await _session.api.postMultipart('/spots', {
        'cardId': cardId,
        'x': pos.dx.toStringAsFixed(1),
        'y': pos.dy.toStringAsFixed(1),
        'text': text.trim(),
        'lang': lang,
        if (area != null && area.trim().isNotEmpty) 'area': area.trim(),
      }, files);
      final spot = Spot.fromJson(res['spot'] as Map<String, dynamic>);
      _spots = [spot, ..._spots];
      notifyListeners();
      return spot;
    } on ApiException catch (e) {
      final existing = e.data?['existing'];
      if (e.code == 'duplicate_spot' && existing is Map<String, dynamic>) {
        throw DuplicateSpot(Spot.fromJson(existing));
      }
      rethrow;
    }
  }
}
