import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/services.dart';

import '../../app/app_scope.dart';
import '../../app/strings.dart';
import '../../app/theme.dart';
import '../../data/friends.dart';
import '../../data/models.dart';
import '../../data/spot_translator.dart';
import '../../data/spots.dart';
import '../profile/profile_screen.dart' show errorText;
import '../widgets/collectible_card.dart';
import '../widgets/glass.dart';
import '../widgets/sc_ui.dart';
import '../widgets/top_row.dart';
import 'new_spot_sheet.dart';
import 'spot_share.dart';
import 'state_map_painter.dart';

enum MapFilter { everything, missing, gold, verified, friends }

/// La Mappa: mappa disegnata da noi, navigabile con le dita (un dito per
/// spostarsi, due per lo zoom), spot della community, scheda di dettaglio
/// e pubblicazione di nuovi spot (segnaposto al centro dello schermo).
class MapScreen extends StatefulWidget {
  const MapScreen({super.key, required this.active, required this.onOpenProfile});

  /// true quando la scheda Mappa è visibile: si ricaricano gli spot.
  final bool active;
  final VoidCallback onOpenProfile;

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> with SingleTickerProviderStateMixin {
  /// Fattore tra coordinate della mappa (1060×1403) e area disegnata.
  static const _k = 1.2;
  static final _mapSize = Size(StateMapPainter.baseSize.width * _k, StateMapPainter.baseSize.height * _k);

  final _tc = TransformationController();
  late final AnimationController _anim = AnimationController(vsync: this, duration: const Duration(milliseconds: 380));
  // Animazione dei pulsanti: zoom e spostamento interpolati a mano
  // (scala + traslazione), senza scomporre matrici.
  double _fromS = 1, _fromX = 0, _fromY = 0, _toS = 1, _toX = 0, _toY = 0;
  final _search = TextEditingController();

  /// Area navigabile: la mappa al centro con un bordo di mare attorno,
  /// con le stesse proporzioni dello schermo. Così allo zoom minimo si vede
  /// TUTTA la mappa e l'area copre comunque lo schermo (necessario perché
  /// lo spostamento con le dita funzioni sempre).
  Size _canvas = _mapSize;
  Offset _offset = Offset.zero;
  double _minScale = 0.5;
  bool _initialised = false;
  String? _selected;
  MapFilter _filter = MapFilter.everything;

  /// Modalità "posiziona il segnaposto" per un nuovo spot.
  bool _placing = false;
  Size _viewport = Size.zero;

  @override
  void initState() {
    super.initState();
    _anim.addListener(() {
      final t = Curves.easeOutCubic.transform(_anim.value);
      _tc.value = _matrix(
        _fromS + (_toS - _fromS) * t,
        _fromX + (_toX - _fromX) * t,
        _fromY + (_toY - _fromY) * t,
      );
    });
  }

  FriendsController? _friends;
  SpotsController? _spotsCtl;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_friends == null) {
      _friends = AppScope.read(context).friends;
      _friends!.mapFocus.addListener(_onFocusFriend);
      _spotsCtl = AppScope.read(context).spots;
      _spotsCtl!.focusSpot.addListener(_onFocusSpot);
    }
    if (widget.active) _loadSpots();
  }

  @override
  void didUpdateWidget(MapScreen old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) _loadSpots();
  }

  /// Dopo il frame: caricare notifica i listener, non si può durante la build.
  void _loadSpots({bool force = false}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final scope = AppScope.read(context);
      scope.spots.load(force: force);
      // Serve la lista amici per riconoscere i loro spot sulla mappa.
      if (scope.session.signedIn && !scope.friends.loadedOnce) scope.friends.load();
    });
  }

  /// Dal Profilo è stato scelto "Vedi gli spot sulla mappa" di un amico:
  /// si caricano i suoi spot e si inquadrano tutti.
  Future<void> _onFocusFriend() async {
    final f = _friends?.mapFocus.value;
    if (f == null || !mounted) {
      if (mounted) setState(() {});
      return;
    }
    final scope = AppScope.read(context);
    setState(() {
      _selected = null;
      _filter = MapFilter.everything;
      _search.clear();
    });
    if (_placing) _stopPlacing();
    List<Spot> theirs;
    try {
      theirs = await scope.spots.loadFriend(f.userId);
    } catch (e) {
      if (mounted) toastSc(context, errorText(e, scope.lang.p));
      return;
    }
    if (!mounted || _friends?.mapFocus.value?.userId != f.userId) return;
    if (theirs.isEmpty) {
      toastSc(context, scope.lang.so.friendNoSpots.replaceAll('{name}', f.username));
      return;
    }
    // Aspetta che la Shell abbia mostrato la mappa (serve la misura dello schermo).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _viewport != Size.zero) _frame(theirs.map((x) => x.pos).toList(), _viewport);
    });
  }

  /// Inquadra un gruppo di punti (coordinate base della mappa).
  void _frame(List<Offset> pts, Size viewport) {
    var minX = double.infinity, minY = double.infinity, maxX = -double.infinity, maxY = -double.infinity;
    for (final p0 in pts) {
      final p = _offset + p0 * _k;
      minX = math.min(minX, p.dx);
      minY = math.min(minY, p.dy);
      maxX = math.max(maxX, p.dx);
      maxY = math.max(maxY, p.dy);
    }
    final w = maxX - minX, h = maxY - minY;
    // Margini: in alto ci sono ricerca e filtri, in basso la barra di navigazione.
    final fitW = (viewport.width * .7) / math.max(w, 1);
    final fitH = (viewport.height * .45) / math.max(h, 1);
    final s = math.min(math.min(fitW, fitH), _minScale * 5).clamp(_minScale, _maxScale);
    final cx = (minX + maxX) / 2, cy = (minY + maxY) / 2;
    final c = _clampXY(s, viewport.width / 2 - cx * s, viewport.height * .55 - cy * s, viewport);
    _animateTo(s, c.dx, c.dy);
  }

  void _clearFocus() => _friends?.mapFocus.value = null;

  /// Spot aperto da un link condiviso: tutti i filtri via, lo si seleziona
  /// e lo si inquadra (la Shell ha già portato alla scheda Mappa).
  void _onFocusSpot() {
    final spot = _spotsCtl?.focusSpot.value;
    if (spot == null || !mounted) return;
    if (_placing) _stopPlacing();
    _friends?.mapFocus.value = null;
    setState(() {
      _filter = MapFilter.everything;
      _search.clear();
      _selected = spot.id;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _viewport != Size.zero) _frame([spot.pos], _viewport);
    });
  }

  @override
  void dispose() {
    _friends?.mapFocus.removeListener(_onFocusFriend);
    _spotsCtl?.focusSpot.removeListener(_onFocusSpot);
    _tc.dispose();
    _anim.dispose();
    _search.dispose();
    super.dispose();
  }

  double get _maxScale => _minScale * 12;

  /// Matrice di sola scala + traslazione (colonne: scala x, scala y, z, traslazione).
  static Matrix4 _matrix(double s, double x, double y) =>
      Matrix4(s, 0, 0, 0, 0, s, 0, 0, 0, 0, 1, 0, x, y, 0, 1);

  double get _s => _tc.value.storage[0];
  double get _x => _tc.value.storage[12];
  double get _y => _tc.value.storage[13];

  void _fit(Size viewport) {
    final a = viewport.width / viewport.height;
    final baseW = _mapSize.width * 1.06, baseH = _mapSize.height * 1.06;
    final w = math.max(baseW, baseH * a);
    _canvas = Size(w, w / a);
    _offset = Offset((_canvas.width - _mapSize.width) / 2, (_canvas.height - _mapSize.height) / 2);
    // Un filo più grande del minimo esatto: con la scala precisa, per
    // arrotondamenti l'area poteva risultare di frazioni di pixel più
    // piccola dello schermo e InteractiveViewer bloccava il pinch.
    _minScale = viewport.width / _canvas.width * 1.002;
    if (!_initialised) {
      _initialised = true;
      // All'apertura: zoom su Vice City.
      final s = _minScale * 3;
      final p = _offset + StateMapPainter.viceCity * _k;
      final c = _clampXY(s, viewport.width / 2 - p.dx * s, viewport.height / 2 - p.dy * s, viewport);
      _tc.value = _matrix(s, c.dx, c.dy);
    }
  }

  /// Tiene l'area navigabile dentro lo schermo.
  /// Durante "Segnala uno spot" si concede mezzo schermo in più per lato:
  /// così il segnaposto al centro può raggiungere ogni punto della mappa,
  /// anche dalla vista d'insieme (dove altrimenti la mappa non si muove).
  Offset _clampXY(double s, double x, double y, Size viewport) {
    final mx = _placing ? viewport.width / 2 : 0.0;
    final my = _placing ? viewport.height / 2 : 0.0;
    return Offset(
      x.clamp(viewport.width - _canvas.width * s - mx, mx),
      y.clamp(viewport.height - _canvas.height * s - my, my),
    );
  }

  /// Fine di "Segnala uno spot": la mappa torna dentro i bordi normali.
  void _stopPlacing() {
    setState(() => _placing = false);
    final c = _clampXY(_s, _x, _y, _viewport);
    if (c.dx != _x || c.dy != _y) _animateTo(_s, c.dx, c.dy);
  }

  void _animateTo(double s, double x, double y) {
    _anim.stop();
    _fromS = _s;
    _fromX = _x;
    _fromY = _y;
    _toS = s;
    _toX = x;
    _toY = y;
    _anim.forward(from: 0);
  }

  /// Zoom di un fattore attorno a un punto dello schermo: il punto resta fermo.
  void _zoomAt(double factor, Offset focal, Size viewport) {
    final s0 = _s;
    final s1 = (s0 * factor).clamp(_minScale, _maxScale);
    // Punto della mappa sotto il dito/centro prima dello zoom.
    final sceneX = (focal.dx - _x) / s0;
    final sceneY = (focal.dy - _y) / s0;
    final c = _clampXY(s1, focal.dx - sceneX * s1, focal.dy - sceneY * s1, viewport);
    _animateTo(s1, c.dx, c.dy);
  }

  // ───────────── gesti ─────────────

  double _gStartS = 1;
  Offset _gSceneFocal = Offset.zero;
  int _gPointers = 0;

  void _onScaleStart(ScaleStartDetails d) {
    _anim.stop();
    _gStartS = _s;
    _gPointers = d.pointerCount;
    // Punto della mappa sotto le dita all'inizio del gesto.
    _gSceneFocal = Offset((d.localFocalPoint.dx - _x) / _s, (d.localFocalPoint.dy - _y) / _s);
  }

  void _onScaleUpdate(ScaleUpdateDetails d, Size viewport) {
    // Se si aggiunge o si toglie un dito, si riparte dalla posizione
    // attuale: niente salti della mappa.
    if (d.pointerCount != _gPointers) {
      _gPointers = d.pointerCount;
      _gStartS = _s / d.scale;
      _gSceneFocal = Offset((d.localFocalPoint.dx - _x) / _s, (d.localFocalPoint.dy - _y) / _s);
    }
    final s = (_gStartS * d.scale).clamp(_minScale, _maxScale);
    // Il punto della mappa resta sotto le dita (zoom) e le segue (spostamento).
    final c = _clampXY(s, d.localFocalPoint.dx - _gSceneFocal.dx * s, d.localFocalPoint.dy - _gSceneFocal.dy * s, viewport);
    _tc.value = _matrix(s, c.dx, c.dy);
  }

  /// Breve scivolata finale nella direzione del trascinamento.
  void _onScaleEnd(ScaleEndDetails d, Size viewport) {
    final v = d.velocity.pixelsPerSecond;
    if (d.pointerCount > 0 || v.distance < 200) return;
    final c = _clampXY(_s, _x + v.dx * .22, _y + v.dy * .22, viewport);
    _animateTo(_s, c.dx, c.dy);
  }

  /// Vista d'insieme: tutta la mappa, centrata.
  void _showAll(Size viewport) {
    final c = _clampXY(_minScale, (viewport.width - _canvas.width * _minScale) / 2, (viewport.height - _canvas.height * _minScale) / 2, viewport);
    _animateTo(_minScale, c.dx, c.dy);
  }

  List<Spot> _visibleSpots(CardLookup lookup) {
    final scope = AppScope.of(context);
    final store = scope.collection;
    final q = _search.text.trim().toLowerCase();
    final focus = scope.friends.mapFocus.value?.username.toLowerCase();
    return scope.spots.spots.where((sp) {
      if (focus != null) {
        // Solo gli spot dell'amico scelto (la ricerca resta attiva).
        if (sp.author?.toLowerCase() != focus) return false;
      }
      final card = lookup.card(sp.cardId);
      final mine = store.owns(sp.cardId) || sp.foundByMe;
      if (q.isNotEmpty &&
          !(card?.name.toLowerCase().contains(q) ?? false) &&
          !(sp.area?.toLowerCase().contains(q) ?? false)) {
        return false;
      }
      if (focus != null) return true;
      switch (_filter) {
        case MapFilter.everything:
          return true;
        case MapFilter.friends:
          return scope.friends.isFriend(sp.author);
        case MapFilter.missing:
          return !mine;
        case MapFilter.gold:
          return card?.colour == CardColour.gold;
        case MapFilter.verified:
          return sp.verified;
      }
    }).toList();
  }

  // ───────────── nuovo spot ─────────────

  void _startPlacing() {
    final scope = AppScope.of(context);
    final sp = scope.lang.sp;
    HapticFeedback.lightImpact();
    if (!scope.session.signedIn || scope.session.needsUsername) {
      toastSc(context, sp.signInToShare);
      widget.onOpenProfile();
      return;
    }
    setState(() {
      _placing = true;
      _selected = null;
    });
  }

  /// Punto della mappa (coordinate base 1060×1403) sotto il centro dello schermo.
  Offset _centerOnMap() {
    final c = _viewport.center(Offset.zero);
    final scene = Offset((c.dx - _x) / _s, (c.dy - _y) / _s);
    return (scene - _offset) / _k;
  }

  bool _insideMap(Offset p) =>
      p.dx >= 0 && p.dy >= 0 && p.dx <= StateMapPainter.baseSize.width && p.dy <= StateMapPainter.baseSize.height;

  Future<void> _confirmPlace() async {
    final scope = AppScope.of(context);
    final pos = _centerOnMap();
    if (!_insideMap(pos)) {
      toastSc(context, scope.lang.sp.outsideMap);
      return;
    }
    final result = await showNewSpotSheet(context, pos);
    if (!mounted || result == null) return;
    _stopPlacing();
    setState(() => _selected = result.spot.id);
    toastSc(context, result.duplicate ? scope.lang.sp.duplicate : scope.lang.sp.published);
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final lookup = CardLookup(scope);
    final pad = MediaQuery.paddingOf(context);
    return ListenableBuilder(
      listenable: Listenable.merge([scope.lang, scope.collection, scope.spots, scope.session, scope.friends, scope.friends.mapFocus]),
      builder: (context, _) {
        final s = scope.lang.s;
        final so = scope.lang.so;
        final focus = scope.friends.mapFocus.value;
        final hasFriends = scope.session.signedIn && scope.friends.accepted.isNotEmpty;
        final m = scope.lang.m;
        final sp = scope.lang.sp;
        final spots = _visibleSpots(lookup);
        final selected = _placing ? null : scope.spots.spots.where((x) => x.id == _selected).firstOrNull;
        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
          child: LayoutBuilder(builder: (context, box) {
            final viewport = box.biggest;
            _viewport = viewport;
            _fit(viewport);
            return Stack(
              children: [
                // Mappa navigabile.
                Positioned.fill(
                  child: ColoredBox(
                    color: const Color(0xFF3F8DA8),
                    // Gesti gestiti da noi (pinch + trascinamento) con gli stessi
                    // calcoli dei pulsanti: il pinch di InteractiveViewer si
                    // bloccava vicino allo zoom massimo. La mappa è spostata e
                    // ingrandita da un semplice Transform che segue _tc.
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onScaleStart: _onScaleStart,
                      onScaleUpdate: (d) => _onScaleUpdate(d, viewport),
                      onScaleEnd: (d) => _onScaleEnd(d, viewport),
                      child: ClipRect(
                      // OverflowBox fuori e Transform dentro: così il riquadro
                      // trasformato ha la dimensione della mappa e i tocchi sui
                      // segnaposto funzionano anche lontano dall'angolo in alto.
                      child: OverflowBox(
                      alignment: Alignment.topLeft,
                      minWidth: 0,
                      minHeight: 0,
                      maxWidth: double.infinity,
                      maxHeight: double.infinity,
                      child: ValueListenableBuilder<Matrix4>(
                      valueListenable: _tc,
                      builder: (context, matrix, child) => Transform(transform: matrix, child: child),
                      child: SizedBox(
                        width: _canvas.width,
                        height: _canvas.height,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Positioned(
                              left: _offset.dx,
                              top: _offset.dy,
                              width: _mapSize.width,
                              height: _mapSize.height,
                              child: const RepaintBoundary(child: CustomPaint(painter: StateMapPainter())),
                            ),
                            // Nomi di contee, regioni e luoghi: dimensione fissa a schermo,
                            // compaiono man mano che si ingrandisce.
                            for (final l in StateMapPainter.labels)
                              _MapLabelView(label: l, at: _offset + l.pos * _k, controller: _tc, minScale: _minScale),
                            for (final spot in spots)
                              _PinAnchor(
                                at: _offset + spot.pos * _k,
                                controller: _tc,
                                child: _SpotPin(
                                  card: lookup.card(spot.cardId),
                                  friend: scope.friends.isFriend(spot.author) ? spot.author : null,
                                  owned: scope.collection.owns(spot.cardId) || spot.foundByMe,
                                  selected: spot.id == _selected,
                                  onTap: () {
                                    if (_placing) return;
                                    HapticFeedback.selectionClick();
                                    setState(() => _selected = spot.id);
                                  },
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  ),
                  ),
                  ),
                ),

                // Intestazione: profilo + lingua, ricerca, filtri.
                if (!_placing)
                Positioned(
                  top: pad.top + 8,
                  left: 14,
                  right: 14,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TopRow(onOpenProfile: widget.onOpenProfile),
                      const SizedBox(height: 12),
                      Glass(
                        radius: 18,
                        height: 52,
                        tint: const Color(0xD9161011),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Row(
                          children: [
                            const Icon(Icons.search_rounded, color: SC.gold, size: 20),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextField(
                                controller: _search,
                                onChanged: (_) => setState(() {}),
                                style: T.ui(15, weight: 600),
                                cursorColor: SC.gold,
                                decoration: InputDecoration(
                                  isCollapsed: true,
                                  border: InputBorder.none,
                                  hintText: m.searchMap,
                                  hintStyle: T.ui(15, weight: 600, color: SC.mutedDark),
                                ),
                              ),
                            ),
                            if (scope.spots.loading)
                              const SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 1.6, color: SC.gold))
                            else
                              GestureDetector(
                                onTap: () => scope.spots.load(force: true),
                                child: Text(m.spotsShared.replaceAll('{n}', '${scope.spots.spots.length}'),
                                    style: T.ui(10, weight: 700, color: Colors.white70, spacing: .8)),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        clipBehavior: Clip.none,
                        child: Row(
                          children: [
                            // Amico scelto dal Profilo: chip attivo, la ✕ torna a tutti.
                            if (focus != null)
                              Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: _FilterChip(
                                  label: '@${focus.username}',
                                  active: true,
                                  friend: true,
                                  closeLabel: so.showEveryone,
                                  onTap: _clearFocus,
                                ),
                              ),
                            for (final f in MapFilter.values)
                              if (f != MapFilter.friends || hasFriends)
                                Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: _FilterChip(
                                    label: switch (f) {
                                      MapFilter.everything => m.everything,
                                      MapFilter.missing => m.missingForMe,
                                      MapFilter.gold => s.gold,
                                      MapFilter.verified => m.verifiedFilter,
                                      MapFilter.friends => so.friendsFilter,
                                    },
                                    active: focus == null && _filter == f,
                                    friend: f == MapFilter.friends,
                                    onTap: () {
                                      if (focus != null) _clearFocus();
                                      setState(() => _filter = f);
                                    },
                                  ),
                                ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Comandi di zoom.
                Positioned(
                  right: 14,
                  top: pad.top + 190,
                  child: Column(
                    children: [
                      _RoundBtn(icon: Icons.add_rounded, label: m.zoomIn, onTap: () => _zoomAt(1.6, viewport.center(Offset.zero), viewport)),
                      const SizedBox(height: 8),
                      _RoundBtn(icon: Icons.remove_rounded, label: m.zoomOut, onTap: () => _zoomAt(1 / 1.6, viewport.center(Offset.zero), viewport)),
                      const SizedBox(height: 8),
                      _RoundBtn(
                        icon: Icons.zoom_out_map_rounded,
                        label: m.recentre,
                        color: SC.gold,
                        // Mostra la mappa intera (zoom minimo, centrata).
                        onTap: () => _showAll(viewport),
                      ),
                    ],
                  ),
                ),

                // Nessuno spot ancora / errore di caricamento.
                if (!_placing && selected == null && scope.spots.loadedOnce && scope.spots.spots.isEmpty)
                  Positioned(
                    left: 24,
                    right: 24,
                    bottom: 166 + pad.bottom,
                    child: Center(
                      child: Glass(
                        radius: 16,
                        tint: const Color(0xD9161011),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        child: Text(sp.noSpotsYet, textAlign: TextAlign.center, style: T.ui(12.5, weight: 600)),
                      ),
                    ),
                  ),
                if (!_placing && selected == null && scope.spots.error != null && !scope.spots.loadedOnce)
                  Positioned(
                    left: 24,
                    right: 24,
                    bottom: 166 + pad.bottom,
                    child: Center(
                      child: GestureDetector(
                        onTap: () => scope.spots.load(force: true),
                        child: Glass(
                          radius: 16,
                          tint: const Color(0xD9161011),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          child: Text(sp.loadError, textAlign: TextAlign.center, style: T.ui(12.5, weight: 600, color: SC.gold)),
                        ),
                      ),
                    ),
                  ),

                // Pulsante "Segnala uno spot": visibile quando nessuno spot è aperto.
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 320),
                  curve: Curves.easeOutCubic,
                  left: 0,
                  right: 0,
                  bottom: selected == null && !_placing ? 100 + pad.bottom : -80,
                  child: Center(
                    child: Semantics(
                      button: true,
                      label: m.shareSpot,
                      child: GestureDetector(
                        onTap: _startPlacing,
                        child: Container(
                          height: 50,
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          decoration: BoxDecoration(
                            color: SC.white,
                            borderRadius: BorderRadius.circular(99),
                            boxShadow: const [BoxShadow(color: Color(0x8C000000), blurRadius: 24, offset: Offset(0, 12))],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.add_location_alt_rounded, color: SC.bordeaux, size: 20),
                              const SizedBox(width: 8),
                              Text(m.shareSpot, style: T.ui(14, weight: 700, color: SC.ink)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                // Scheda dello spot selezionato (sempre sopra ai ping).
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 380),
                  curve: Curves.easeOutCubic,
                  left: 12,
                  right: 12,
                  bottom: selected == null ? -420 : 96 + pad.bottom,
                  child: selected == null
                      ? const SizedBox.shrink()
                      : _SpotSheet(
                          spot: selected,
                          card: lookup.card(selected.cardId),
                          set: lookup.setOf(selected.cardId),
                          lang: scope.lang.value,
                          s: s,
                          m: m,
                          sp: sp,
                          mine: scope.spots.isMine(selected),
                          friend: scope.friends.isFriend(selected.author),
                          friendTag: so.friendTag,
                          onClose: () => setState(() => _selected = null),
                          onFound: () async {
                            if (!scope.session.signedIn) {
                              toastSc(context, sp.signInToConfirm);
                              return;
                            }
                            HapticFeedback.mediumImpact();
                            try {
                              await scope.spots.toggleFound(selected);
                            } catch (e) {
                              if (context.mounted) toastSc(context, errorText(e, scope.lang.p));
                            }
                          },
                          onShare: () => shareSpot(context, selected, lookup.card(selected.cardId), lookup.setOf(selected.cardId)),
                          onReport: () async {
                            if (!scope.session.signedIn) {
                              toastSc(context, sp.signInToReport);
                              return;
                            }
                            final p = scope.lang.p;
                            final ok = await confirmSc(context,
                                title: sp.reportTitle, text: sp.reportText, confirm: sp.reportConfirm, cancel: p.cancel, danger: true);
                            if (!ok) return;
                            try {
                              await scope.spots.report(selected);
                              if (context.mounted) toastSc(context, sp.reported);
                            } catch (e) {
                              if (context.mounted) toastSc(context, errorText(e, p));
                            }
                          },
                          onDelete: () async {
                            final p = scope.lang.p;
                            final ok = await confirmSc(context,
                                title: sp.deleteSpot, text: sp.deleteSpotText, confirm: sp.deleteSpot, cancel: p.cancel, danger: true);
                            if (!ok) return;
                            try {
                              await scope.spots.delete(selected);
                              if (!context.mounted) return;
                              setState(() => _selected = null);
                              toastSc(context, sp.spotDeleted);
                            } catch (e) {
                              if (context.mounted) toastSc(context, errorText(e, p));
                            }
                          },
                        ),
                ),

                // Modalità "posiziona il segnaposto": mirino al centro,
                // istruzioni in alto, Annulla / Avanti in basso.
                if (_placing) ...[
                  IgnorePointer(
                    child: Center(
                      child: Transform.translate(
                        offset: const Offset(0, -31),
                        child: const _PlacingPin(),
                      ),
                    ),
                  ),
                  Positioned(
                    top: pad.top + 8,
                    left: 14,
                    right: 14,
                    child: Glass(
                      radius: 20,
                      tint: const Color(0xF0161011),
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                      child: Row(
                        children: [
                          const Icon(Icons.add_location_alt_rounded, color: SC.gold, size: 26),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(sp.placeTitle, style: T.ui(15, weight: 700)),
                                const SizedBox(height: 2),
                                Text(sp.placeHint, style: T.ui(12, color: SC.muted, height: 1.35)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 14,
                    right: 14,
                    bottom: 100 + pad.bottom,
                    child: Row(
                      children: [
                        Expanded(
                          child: ScButton(
                            label: scope.lang.p.cancel,
                            kind: ScButtonKind.overlay,
                            onTap: _stopPlacing,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(child: ScButton(label: sp.next, icon: Icons.arrow_forward_rounded, onTap: _confirmPlace)),
                      ],
                    ),
                  ),
                ],
              ],
            );
          }),
        );
      },
    );
  }
}

/// Cerca carte e serie per id.
class CardLookup {
  CardLookup(this.scope);
  final AppScope scope;

  CardEntry? card(String id) {
    final set = setOf(id);
    for (final c in set.cards) {
      if (c.id == id) return c;
    }
    return null;
  }

  CardSet setOf(String cardId) => scope.catalog.setById(cardId.split('-').first);
}

/// Tiene un ping sempre della stessa dimensione a schermo, qualunque sia lo zoom.
class _PinAnchor extends StatelessWidget {
  const _PinAnchor({required this.at, required this.controller, required this.child});
  final Offset at;
  final TransformationController controller;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: at.dx - 22,
      top: at.dy - 22,
      width: 44,
      height: 44,
      child: ValueListenableBuilder<Matrix4>(
        valueListenable: controller,
        builder: (context, m, child) => Transform.scale(scale: 1 / m.getMaxScaleOnAxis(), child: child),
        child: child,
      ),
    );
  }
}

class _SpotPin extends StatefulWidget {
  const _SpotPin({required this.card, required this.owned, required this.selected, required this.onTap, this.friend});
  final CardEntry? card;

  /// Username dell'amico che l'ha segnalato (null se non è di un amico).
  final String? friend;
  final bool owned;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_SpotPin> createState() => _SpotPinState();
}

class _SpotPinState extends State<_SpotPin> with SingleTickerProviderStateMixin {
  late final AnimationController _ping = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));

  @override
  void didUpdateWidget(_SpotPin old) {
    super.didUpdateWidget(old);
    _sync();
  }

  @override
  void initState() {
    super.initState();
    _sync();
  }

  void _sync() {
    if (widget.selected && !_ping.isAnimating) {
      _ping.repeat();
    } else if (!widget.selected && _ping.isAnimating) {
      _ping.stop();
      _ping.value = 0;
    }
  }

  @override
  void dispose() {
    _ping.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final frame = widget.card == null ? FrameStyle.of(CardColour.unknown) : FrameStyle.of(widget.card!.colour);
    return Semantics(
      button: true,
      selected: widget.selected,
      label: widget.card?.name,
      child: GestureDetector(
        onTap: widget.onTap,
        child: Center(
          child: AnimatedScale(
            scale: widget.selected ? 1.18 : 1,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutBack,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                if (widget.selected)
                  AnimatedBuilder(
                    animation: _ping,
                    builder: (context, _) => Transform.scale(
                      scale: .8 + _ping.value * .8,
                      child: Opacity(
                        opacity: (1 - _ping.value) * .9,
                        child: Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: SC.gold, width: 2),
                          ),
                        ),
                      ),
                    ),
                  ),
                Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: widget.owned ? SC.white : const Color(0xFF1A0E10),
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(color: widget.owned ? SC.white : SC.gold, width: 1.5),
                    boxShadow: const [BoxShadow(color: Color(0x99000000), blurRadius: 14, offset: Offset(0, 6))],
                  ),
                  child: Container(
                    width: 14,
                    height: 19,
                    decoration: BoxDecoration(
                      gradient: frame.gradient,
                      borderRadius: BorderRadius.circular(3),
                      boxShadow: const [BoxShadow(color: Color(0x80000000), blurRadius: 3, offset: Offset(0, 1))],
                    ),
                  ),
                ),
                // Spot di un amico: bollino con l'iniziale.
                if (widget.friend != null && widget.friend!.isNotEmpty)
                  Positioned(
                    right: -7,
                    top: -7,
                    child: Container(
                      width: 18,
                      height: 18,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: SC.friendGradient,
                        border: Border.all(color: const Color(0xFF0E1A19), width: 1.5),
                        boxShadow: const [BoxShadow(color: Color(0x99000000), blurRadius: 6, offset: Offset(0, 2))],
                      ),
                      child: Text(widget.friend!.substring(0, 1).toUpperCase(),
                          style: T.ui(9.5, weight: 800, color: const Color(0xFF07211E), height: 1)),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SpotSheet extends StatelessWidget {
  const _SpotSheet({
    required this.spot,
    required this.card,
    required this.set,
    required this.lang,
    required this.s,
    required this.m,
    required this.sp,
    required this.mine,
    required this.friend,
    required this.friendTag,
    required this.onClose,
    required this.onFound,
    required this.onShare,
    required this.onReport,
    required this.onDelete,
  });

  final Spot spot;
  final CardEntry? card;
  final CardSet set;
  final AppLang lang;
  final S s;
  final M m;
  final SP sp;
  final bool mine;
  final bool friend;
  final String friendTag;
  final VoidCallback onClose, onFound, onShare, onReport, onDelete;

  @override
  Widget build(BuildContext context) {
    final verified = spot.verified;
    final it = lang == AppLang.it;
    final done = spot.foundByMe;
    // Testo originale; se è scritto nell'altra lingua lo indichiamo
    // (la traduzione automatica sul telefono arriverà in un blocco successivo).
    final who = mine ? sp.yours : '@${spot.author ?? '—'}${friend ? ' · $friendTag' : ''}';
    final details = [
      set.name,
      card == null ? s.colourUnknown : s.colours[card!.colour]!,
      if (spot.area != null) spot.area!,
    ].join(' · ');
    return Glass.nav(
      radius: 26,
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (card != null) CollectibleCard(card: card!, set: set, width: 46),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${m.community} · ${verified ? m.verified : m.needsChecks}'.toUpperCase(),
                      style: T.eyebrow(color: verified ? SC.gold : const Color(0xFFF08A97)),
                    ),
                    const SizedBox(height: 3),
                    Text(card?.name ?? '—', style: T.ui(20, weight: 700, height: 1.15)),
                    const SizedBox(height: 2),
                    Text(details, style: T.ui(12, weight: 600, color: Colors.white.withValues(alpha: .85))),
                  ],
                ),
              ),
              Semantics(
                button: true,
                label: s.close,
                child: GestureDetector(
                  onTap: onClose,
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: .07), borderRadius: BorderRadius.circular(12)),
                    child: const Icon(Icons.close_rounded, size: 18, color: SC.white),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: onFound,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(15),
                      gradient: done ? null : SC.bordeauxGradient,
                      color: done ? SC.gold.withValues(alpha: .14) : null,
                      border: Border.all(color: SC.gold.withValues(alpha: .5)),
                    ),
                    child: Text(done ? m.found : m.foundHere,
                        style: T.ui(14, weight: 700, color: done ? SC.goldLight : SC.white)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _SquareBtn(icon: Icons.ios_share_rounded, label: m.share, onTap: onShare),
              const SizedBox(width: 8),
              if (mine)
                _SquareBtn(icon: Icons.delete_outline_rounded, label: sp.deleteSpot, onTap: onDelete, color: const Color(0xFFF08A97))
              else
                _SquareBtn(icon: Icons.flag_outlined, label: m.reportWrong, onTap: onReport, color: const Color(0xFFF08A97)),
            ],
          ),
          const SizedBox(height: 12),
          // Testo dello spot; se è nell'altra lingua si può tradurre sul telefono.
          _SpotText(key: ValueKey('${spot.id}-${lang.name}'), spot: spot, lang: lang, sp: sp),
          if (spot.photoIds.isNotEmpty) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                for (var i = 0; i < spot.photoIds.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(child: _Photo(url: spot.photoUrl(spot.photoIds[i]), label: m.playerPhoto)),
                ],
                if (spot.photoIds.length == 1) const Expanded(child: SizedBox()),
              ],
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Flexible(
                child: Text(
                  '$who · ${spot.ago(it: it)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: T.ui(11, weight: 600, color: mine ? SC.gold : (friend ? SC.friend : Colors.white70)),
                ),
              ),
              const Spacer(),
              Text('${spot.found} ', style: T.mono(11, color: SC.goldLight)),
              Text(m.confirmations, style: T.ui(11, weight: 600, color: Colors.white70)),
            ],
          ),
        ],
      ),
    );
  }
}

/// Miniatura di uno screenshot; tocca per vederlo a tutto schermo.
class _Photo extends StatelessWidget {
  const _Photo({required this.url, required this.label});
  final String url;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: () => showDialog<void>(
          context: context,
          barrierColor: const Color(0xF2000000),
          builder: (ctx) => GestureDetector(
            onTap: () => Navigator.pop(ctx),
            child: InteractiveViewer(
              maxScale: 5,
              child: Center(child: Image.network(url, fit: BoxFit.contain)),
            ),
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Container(
            height: 78,
            color: const Color(0xFF141112),
            child: Image.network(
              url,
              fit: BoxFit.cover,
              width: double.infinity,
              loadingBuilder: (context, child, progress) => progress == null
                  ? child
                  : const Center(child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 1.6, color: SC.gold))),
              errorBuilder: (context, _, __) => const Center(child: Icon(Icons.broken_image_outlined, color: Colors.white38)),
            ),
          ),
        ),
      ),
    );
  }
}

/// Segnaposto al centro dello schermo durante la scelta del punto.
class _PlacingPin extends StatelessWidget {
  const _PlacingPin();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: SC.bordeauxGradient,
            border: Border.all(color: SC.goldLight, width: 2),
            boxShadow: const [BoxShadow(color: Color(0x99000000), blurRadius: 16, offset: Offset(0, 8))],
          ),
          child: const Icon(Icons.style_rounded, color: SC.goldLight, size: 22),
        ),
        Container(width: 3, height: 14, color: SC.goldLight),
        Container(
          width: 10,
          height: 5,
          decoration: BoxDecoration(color: Colors.black.withValues(alpha: .5), borderRadius: BorderRadius.circular(99)),
        ),
      ],
    );
  }
}

class _SquareBtn extends StatelessWidget {
  const _SquareBtn({required this.icon, required this.label, required this.onTap, this.color = SC.white});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .05),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: Colors.white.withValues(alpha: .12)),
          ),
          child: Icon(icon, size: 19, color: color),
        ),
      ),
    );
  }
}

class _RoundBtn extends StatelessWidget {
  const _RoundBtn({required this.icon, required this.label, required this.onTap, this.color = SC.white});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        child: Glass(
          radius: 14,
          width: 44,
          height: 44,
          tint: const Color(0xD9161011),
          child: Icon(icon, color: color, size: 22),
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({required this.label, required this.active, required this.onTap, this.friend = false, this.closeLabel});
  final String label;
  final bool active;
  final VoidCallback onTap;

  /// Chip degli amici: colore verde acqua invece del bordeaux.
  final bool friend;

  /// Se presente il chip mostra una ✕ (e questo è il testo per l'accessibilità).
  final String? closeLabel;

  @override
  Widget build(BuildContext context) {
    final activeText = friend ? const Color(0xFF07211E) : SC.white;
    return Semantics(
      button: true,
      selected: active,
      label: closeLabel,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          height: 36,
          padding: EdgeInsets.only(left: 14, right: closeLabel == null ? 14 : 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: active ? (friend ? SC.friendGradient : SC.bordeauxGradient) : null,
            color: active ? null : const Color(0xE0161011),
            border: Border.all(
              color: active
                  ? (friend ? SC.friend.withValues(alpha: .8) : SC.gold.withValues(alpha: .6))
                  : (friend ? SC.friend.withValues(alpha: .35) : Colors.white.withValues(alpha: .12)),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (friend && closeLabel == null) ...[
                Icon(Icons.group_rounded, size: 15, color: active ? activeText : SC.friend),
                const SizedBox(width: 6),
              ],
              Text(label, style: T.ui(12, weight: 700, color: active ? activeText : const Color(0xFFE2DAD5))),
              if (closeLabel != null) ...[
                const SizedBox(width: 6),
                Icon(Icons.close_rounded, size: 16, color: active ? activeText : SC.white),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Etichetta della mappa che non cresce con lo zoom.
/// Contee: visibili da lontano. Regioni: da un primo ingrandimento.
/// Luoghi (quartieri, isole…): solo da vicino.
class _MapLabelView extends StatelessWidget {
  const _MapLabelView({required this.label, required this.at, required this.controller, required this.minScale});
  final MapLabel label;
  final Offset at;
  final TransformationController controller;
  final double minScale;

  @override
  Widget build(BuildContext context) {
    final county = label.kind == MapLabelKind.county;
    final style = T.ui(
      county ? 13 : (label.kind == MapLabelKind.region ? 11.5 : 10.5),
      weight: county ? 800 : 700,
      color: county ? SC.white : const Color(0xFFF4F1E6),
      spacing: county ? 1.6 : .9,
    ).copyWith(shadows: const [
      Shadow(color: Color(0xCC0B0A0A), blurRadius: 4),
      Shadow(color: Color(0x990B0A0A), blurRadius: 1.5, offset: Offset(0, 1)),
    ]);
    return Positioned(
      left: at.dx,
      top: at.dy,
      child: IgnorePointer(
        child: ValueListenableBuilder<Matrix4>(
          valueListenable: controller,
          builder: (context, m, child) {
            final s = m.getMaxScaleOnAxis();
            final z = s / minScale;
            final visible = switch (label.kind) {
              MapLabelKind.county => z < 5,
              MapLabelKind.region => z >= 1.6,
              MapLabelKind.place => z >= 3,
            };
            return AnimatedOpacity(
              opacity: visible ? 1 : 0,
              duration: const Duration(milliseconds: 200),
              child: Transform.scale(scale: 1 / s, alignment: Alignment.topLeft, child: child),
            );
          },
          child: FractionalTranslation(
            translation: const Offset(-.5, -.5),
            child: Text(label.name.toUpperCase(), maxLines: 1, softWrap: false, style: style),
          ),
        ),
      ),
    );
  }
}

/// Testo dello spot con traduzione offline (ML Kit) quando è scritto
/// nell'altra lingua. La prima volta chiede di scaricare il pacchetto lingua.
class _SpotText extends StatefulWidget {
  const _SpotText({super.key, required this.spot, required this.lang, required this.sp});
  final Spot spot;
  final AppLang lang;
  final SP sp;

  @override
  State<_SpotText> createState() => _SpotTextState();
}

enum _Tr { original, working, translated }

class _SpotTextState extends State<_SpotText> {
  _Tr _state = _Tr.original;
  String? _translated;
  String? _status;

  String get _from => widget.spot.lang;
  String get _to => widget.lang.name;

  @override
  void initState() {
    super.initState();
    // Se l'abbiamo già tradotto in questa sessione, lo mostriamo subito.
    final hit = AppScope.read(context).translator.cached(widget.spot.id, _to);
    if (hit != null) {
      _translated = hit;
      _state = _Tr.translated;
    }
  }

  Future<void> _translate() async {
    final scope = AppScope.read(context);
    final ux = scope.lang.ux;
    final tr = scope.translator;
    final it = scope.lang.value == AppLang.it;
    if (_translated != null) {
      setState(() => _state = _Tr.translated);
      return;
    }
    try {
      final missing = await tr.missingModels(_from, _to);
      if (missing.isNotEmpty) {
        if (!mounted) return;
        final names = missing.map((c) => languageName(c, italian: it)).join(', ');
        final ok = await confirmSc(context,
            title: ux.modelTitle,
            text: ux.modelText.replaceAll('{langs}', names),
            confirm: ux.modelDownload,
            cancel: scope.lang.p.cancel);
        if (!ok || !mounted) return;
        setState(() {
          _state = _Tr.working;
          _status = ux.modelDownloading;
        });
        if (!await tr.download(missing)) throw Exception('download');
      }
      if (!mounted) return;
      setState(() {
        _state = _Tr.working;
        _status = ux.translating;
      });
      final out = await tr.translate(spotId: widget.spot.id, text: widget.spot.text, from: _from, to: _to);
      if (!mounted) return;
      setState(() {
        _translated = out;
        _state = _Tr.translated;
      });
    } catch (e, st) {
      if (kDebugMode) debugPrint('[StashClub] traduzione fallita ($_from → $_to): $e\n$st');
      if (!mounted) return;
      setState(() => _state = _Tr.original);
      toastSc(context, ux.translateError);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ux = AppScope.of(context).lang.ux;
    final it = widget.lang == AppLang.it;
    final other = SpotTranslator.base(_from) != SpotTranslator.base(_to);
    final canTranslate = SpotTranslator.canTranslate(_from, _to);
    final langName = languageName(_from, italian: it);
    final showing = _state == _Tr.translated && _translated != null ? _translated! : widget.spot.text;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: Text(showing, key: ValueKey(showing), style: T.ui(13.5, color: Colors.white, height: 1.5)),
        ),
        if (other) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(Icons.translate_rounded, size: 13, color: SC.gold),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  switch (_state) {
                    _Tr.translated => ux.translatedFrom.replaceAll('{lang}', langName),
                    _Tr.working => _status ?? ux.translating,
                    _Tr.original => ux.writtenIn.replaceAll('{lang}', langName),
                  },
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: T.ui(11, color: Colors.white70),
                ),
              ),
              const SizedBox(width: 8),
              if (_state == _Tr.working)
                const SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 1.6, color: SC.gold))
              else if (canTranslate)
                GestureDetector(
                  onTap: _state == _Tr.translated ? () => setState(() => _state = _Tr.original) : _translate,
                  child: Text(
                    _state == _Tr.translated ? ux.showOriginal : ux.translate,
                    style: T.ui(11.5, weight: 700, color: SC.gold),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
