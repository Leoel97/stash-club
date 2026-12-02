import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/app_scope.dart';
import '../../app/strings.dart';
import '../../app/theme.dart';
import '../../data/models.dart';
import '../../data/spots.dart';
import '../widgets/collectible_card.dart';
import '../widgets/glass.dart';
import '../widgets/top_row.dart';
import 'state_map_painter.dart';

enum MapFilter { everything, missing, gold, verified }

/// La Mappa: mappa disegnata da noi, navigabile con le dita (un dito per
/// spostarsi, due per lo zoom), ping delle segnalazioni e scheda di dettaglio.
class MapScreen extends StatefulWidget {
  const MapScreen({super.key, required this.onOpenProfile});
  final VoidCallback onOpenProfile;

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> with SingleTickerProviderStateMixin {
  /// La mappa viene disegnata 2 volte più grande delle coordinate base,
  /// così resta nitida quando si ingrandisce.
  static const _k = 2.0;
  static final _mapSize = Size(StateMapPainter.baseSize.width * _k, StateMapPainter.baseSize.height * _k);

  final _tc = TransformationController();
  late final AnimationController _anim = AnimationController(vsync: this, duration: const Duration(milliseconds: 380));
  Animation<Matrix4>? _tween;
  final _search = TextEditingController();

  double _fitScale = 0.5;
  bool _initialised = false;
  String? _selected;
  MapFilter _filter = MapFilter.everything;
  final Set<String> _confirmed = {};

  @override
  void initState() {
    super.initState();
    _anim.addListener(() {
      if (_tween != null) _tc.value = _tween!.value;
    });
  }

  @override
  void dispose() {
    _tc.dispose();
    _anim.dispose();
    _search.dispose();
    super.dispose();
  }

  void _fit(Size viewport) {
    _fitScale = viewport.width / _mapSize.width;
    if (!_initialised) {
      _initialised = true;
      _tc.value = Matrix4.identity()..scaleByDouble(_fitScale, _fitScale, 1, 1);
    }
  }

  void _animateTo(Matrix4 target) {
    _tween = Matrix4Tween(begin: _tc.value, end: target).animate(CurvedAnimation(parent: _anim, curve: Curves.easeOutCubic));
    _anim.forward(from: 0);
  }

  /// Zoom di un fattore attorno a un punto dello schermo.
  void _zoomAt(double factor, Offset focal, Size viewport) {
    final current = _tc.value.getMaxScaleOnAxis();
    final target = (current * factor).clamp(_fitScale, _fitScale * 6);
    final scene = _tc.toScene(focal);
    final m = Matrix4.identity()
      ..translateByDouble(focal.dx, focal.dy, 0, 1)
      ..scaleByDouble(target, target, 1, 1)
      ..translateByDouble(-scene.dx, -scene.dy, 0, 1);
    _animateTo(_clamp(m, viewport));
  }

  /// Impedisce di uscire dai bordi della mappa.
  Matrix4 _clamp(Matrix4 m, Size viewport) {
    final s = m.getMaxScaleOnAxis();
    final t = m.getTranslation();
    final w = _mapSize.width * s, h = _mapSize.height * s;
    final x = w <= viewport.width ? (viewport.width - w) / 2 : t.x.clamp(viewport.width - w, 0.0);
    final y = h <= viewport.height ? (viewport.height - h) / 2 : t.y.clamp(viewport.height - h, 0.0);
    return Matrix4.identity()
      ..translateByDouble(x, y, 0, 1)
      ..scaleByDouble(s, s, 1, 1);
  }

  List<Spot> _visibleSpots(CardLookup lookup) {
    final store = AppScope.of(context).collection;
    final q = _search.text.trim().toLowerCase();
    return SampleSpots.spots.where((sp) {
      final card = lookup.card(sp.cardId);
      final mine = store.owns(sp.cardId) || _confirmed.contains(sp.id);
      if (q.isNotEmpty && !(card?.name.toLowerCase().contains(q) ?? false) && !sp.area.toLowerCase().contains(q)) return false;
      switch (_filter) {
        case MapFilter.everything:
          return true;
        case MapFilter.missing:
          return !mine;
        case MapFilter.gold:
          return card?.colour == CardColour.gold;
        case MapFilter.verified:
          return sp.confirmations + (_confirmed.contains(sp.id) ? 1 : 0) >= 10;
      }
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final lookup = CardLookup(scope);
    final pad = MediaQuery.paddingOf(context);
    return ListenableBuilder(
      listenable: Listenable.merge([scope.lang, scope.collection]),
      builder: (context, _) {
        final s = scope.lang.s;
        final m = scope.lang.m;
        final spots = _visibleSpots(lookup);
        final selected = spots.where((x) => x.id == _selected).firstOrNull;
        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
          child: LayoutBuilder(builder: (context, box) {
            final viewport = box.biggest;
            _fit(viewport);
            return Stack(
              children: [
                // Mappa navigabile.
                Positioned.fill(
                  child: ColoredBox(
                    color: const Color(0xFF3F8DA8),
                    child: InteractiveViewer(
                      transformationController: _tc,
                      constrained: false,
                      minScale: _fitScale,
                      maxScale: _fitScale * 6,
                      boundaryMargin: EdgeInsets.zero,
                      onInteractionStart: (_) => _anim.stop(),
                      child: SizedBox(
                        width: _mapSize.width,
                        height: _mapSize.height,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            const Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: StateMapPainter()))),
                            for (final c in SampleSpots.clusters)
                              _PinAnchor(
                                at: c.pos * _k,
                                controller: _tc,
                                child: _ClusterPin(
                                  count: c.count,
                                  onTap: () => _zoomAt(2, _sceneToScreen(c.pos * _k), viewport),
                                ),
                              ),
                            for (final sp in spots)
                              _PinAnchor(
                                at: sp.pos * _k,
                                controller: _tc,
                                child: _SpotPin(
                                  card: lookup.card(sp.cardId),
                                  owned: scope.collection.owns(sp.cardId) || _confirmed.contains(sp.id),
                                  selected: sp.id == _selected,
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    setState(() => _selected = sp.id);
                                  },
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                // Intestazione: profilo + lingua, ricerca, filtri.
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
                            Text(m.spotsShared.replaceAll('{n}', '${SampleSpots.spots.length + SampleSpots.clusters.fold<int>(0, (a, c) => a + c.count)}'),
                                style: T.ui(10, weight: 700, color: Colors.white70, spacing: .8)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        clipBehavior: Clip.none,
                        child: Row(
                          children: [
                            for (final f in MapFilter.values)
                              Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: _FilterChip(
                                  label: switch (f) {
                                    MapFilter.everything => m.everything,
                                    MapFilter.missing => m.missingForMe,
                                    MapFilter.gold => s.gold,
                                    MapFilter.verified => m.verifiedFilter,
                                  },
                                  active: _filter == f,
                                  onTap: () => setState(() => _filter = f),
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
                        icon: Icons.center_focus_strong_rounded,
                        label: m.recentre,
                        color: SC.gold,
                        onTap: () => _animateTo(_clamp(Matrix4.identity()..scaleByDouble(_fitScale, _fitScale, 1, 1), viewport)),
                      ),
                    ],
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
                          owned: scope.collection.owns(selected.cardId),
                          confirmed: _confirmed.contains(selected.id),
                          onClose: () => setState(() => _selected = null),
                          onFound: () {
                            HapticFeedback.mediumImpact();
                            setState(() => _confirmed.contains(selected.id) ? _confirmed.remove(selected.id) : _confirmed.add(selected.id));
                          },
                          onShare: () {
                            final card = lookup.card(selected.cardId);
                            Clipboard.setData(ClipboardData(text: '${card?.name ?? ''} — ${selected.area}: ${selected.textEn} (Stash Club)'));
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${m.share} ✓')));
                          },
                          onReport: () {
                            HapticFeedback.lightImpact();
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${m.reportWrong} ✓')));
                          },
                        ),
                ),
              ],
            );
          }),
        );
      },
    );
  }

  Offset _sceneToScreen(Offset scene) => MatrixUtils.transformPoint(_tc.value, scene);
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

class _ClusterPin extends StatelessWidget {
  const _ClusterPin({required this.count, required this.onTap});
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$count',
      child: GestureDetector(
        onTap: onTap,
        child: Center(
          child: Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xE05C1221),
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: SC.gold.withValues(alpha: .6), width: 1.5),
              boxShadow: const [BoxShadow(color: Color(0x8C000000), blurRadius: 14, offset: Offset(0, 6))],
            ),
            child: Text('$count', style: T.mono(12)),
          ),
        ),
      ),
    );
  }
}

class _SpotPin extends StatefulWidget {
  const _SpotPin({required this.card, required this.owned, required this.selected, required this.onTap});
  final CardEntry? card;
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
    required this.owned,
    required this.confirmed,
    required this.onClose,
    required this.onFound,
    required this.onShare,
    required this.onReport,
  });

  final Spot spot;
  final CardEntry? card;
  final CardSet set;
  final AppLang lang;
  final S s;
  final M m;
  final bool owned;
  final bool confirmed;
  final VoidCallback onClose, onFound, onShare, onReport;

  @override
  Widget build(BuildContext context) {
    final count = spot.confirmations + (confirmed ? 1 : 0);
    final verified = count >= 10;
    final it = lang == AppLang.it;
    final done = confirmed;
    return Glass(
      radius: 26,
      blur: 30,
      tint: const Color(0xF2140E10),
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
                    Text('${set.name} · ${card == null ? s.colourUnknown : s.colours[card!.colour]} · ${spot.area}',
                        style: T.ui(12, weight: 600, color: Colors.white.withValues(alpha: .85))),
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
                    child: Text(done ? '${m.found} ✓' : m.foundHere,
                        style: T.ui(14, weight: 700, color: done ? SC.goldLight : SC.white)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _SquareBtn(icon: Icons.ios_share_rounded, label: m.share, onTap: onShare),
              const SizedBox(width: 8),
              _SquareBtn(icon: Icons.flag_outlined, label: m.reportWrong, onTap: onReport, color: const Color(0xFFF08A97)),
            ],
          ),
          const SizedBox(height: 12),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: Text(it ? spot.textIt : spot.textEn,
                key: ValueKey(lang), style: T.ui(13.5, color: Colors.white, height: 1.5)),
          ),
          if (it) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.translate_rounded, size: 13, color: SC.gold),
                const SizedBox(width: 6),
                Text(m.translated, style: T.ui(11, color: Colors.white70)),
              ],
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _PhotoSlot(label: m.playerPhoto)),
              const SizedBox(width: 8),
              Expanded(child: _PhotoSlot(label: m.playerPhoto)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Text('@${spot.author} · ${spot.ago}', style: T.ui(11, weight: 600, color: Colors.white70)),
              const Spacer(),
              Text('$count ', style: T.mono(11, color: SC.goldLight)),
              Text(m.confirmations, style: T.ui(11, weight: 600, color: Colors.white70)),
            ],
          ),
        ],
      ),
    );
  }
}

class _PhotoSlot extends StatelessWidget {
  const _PhotoSlot({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 70,
      decoration: BoxDecoration(
        color: const Color(0xFF141112),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: .06)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.photo_camera_outlined, size: 18, color: Colors.white60),
          const SizedBox(height: 4),
          Text(label, style: T.ui(10, weight: 600, color: Colors.white70)),
        ],
      ),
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
  const _FilterChip({required this.label, required this.active, required this.onTap});
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: active,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: active ? SC.bordeauxGradient : null,
            color: active ? null : const Color(0xE0161011),
            border: Border.all(color: active ? SC.gold.withValues(alpha: .6) : Colors.white.withValues(alpha: .12)),
          ),
          child: Text(label, style: T.ui(12, weight: 700, color: active ? SC.white : const Color(0xFFE2DAD5))),
        ),
      ),
    );
  }
}
