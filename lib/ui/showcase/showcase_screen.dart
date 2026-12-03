import 'package:material_ui/material_ui.dart';

import '../../app/app_scope.dart';
import '../../app/strings.dart';
import '../../app/theme.dart';
import '../../data/models.dart';
import '../widgets/glass.dart';
import 'card_detail_page.dart';
import 'card_reveal.dart';
import 'set_picker_sheet.dart';
import 'shelf_cabinet.dart';

enum ShowcaseFilter { all, missing, spares, gold }

/// La Vetrina: intestazione fissa (profilo + lingua, ricerca, totale,
/// filtri, scelta album) e sotto il mobile a mensole che scorre.
class ShowcaseScreen extends StatefulWidget {
  const ShowcaseScreen({super.key, required this.onOpenProfile});
  final VoidCallback onOpenProfile;

  @override
  State<ShowcaseScreen> createState() => _ShowcaseScreenState();
}

class _ShowcaseScreenState extends State<ShowcaseScreen> {
  static const _setKey = 'showcase_set';
  final _search = TextEditingController();
  final _headerKey = GlobalKey();
  double _headerHeight = 320;
  String? _setId;
  ShowcaseFilter _filter = ShowcaseFilter.all;
  int _loadN = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _setId ??= AppScope.of(context).prefs.getString(_setKey) ?? AppScope.of(context).catalog.sets.first.id;
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _measureHeader() {
    final box = _headerKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;
    final h = box.size.height + MediaQuery.paddingOf(context).top + 16;
    if ((h - _headerHeight).abs() > 1) setState(() => _headerHeight = h);
  }

  Future<void> _pickSet() async {
    final scope = AppScope.of(context);
    final id = await showSetPicker(context, _setId!);
    if (id == null || id == _setId) return;
    scope.prefs.setString(_setKey, id);
    setState(() {
      _setId = id;
      _filter = ShowcaseFilter.all;
      _loadN++;
    });
  }

  List<ShelfSlot> _slots(S s) {
    final scope = AppScope.of(context);
    final store = scope.collection;
    final query = _search.text.trim();

    ShelfSlot slotFor(CardEntry c, CardSet set, {required String subtitle}) => ShelfSlot(
          card: c,
          set: set,
          number: c.number,
          owned: store.owns(c.id),
          spares: store.sparesOf(c.id),
          dropIn: store.lastStashed == c.id,
          plaqueTitle: c.name,
          plaqueSubtitle: subtitle,
        );

    // Ricerca: carte di tutte le serie che corrispondono.
    if (query.isNotEmpty) {
      return [
        for (final c in scope.catalog.search(query))
          slotFor(c, scope.catalog.setById(c.setId), subtitle: '${scope.catalog.setById(c.setId).team} · ${c.numberLabel}'),
      ];
    }

    final set = scope.catalog.setById(_setId!);
    final out = <ShelfSlot>[];
    for (var n = 1; n <= set.size; n++) {
      final c = set.cardAt(n);
      final label = '${s.no} ${n.toString().padLeft(2, '0')}';
      if (c == null) {
        if (_filter == ShowcaseFilter.all) {
          out.add(ShelfSlot(
              card: null, set: set, number: n, owned: false, spares: 0, dropIn: false,
              plaqueTitle: s.undocumented, plaqueSubtitle: label));
        }
        continue;
      }
      final owned = store.owns(c.id);
      final spares = store.sparesOf(c.id);
      if (_filter == ShowcaseFilter.missing && owned) continue;
      if (_filter == ShowcaseFilter.spares && spares == 0) continue;
      if (_filter == ShowcaseFilter.gold && c.colour != CardColour.gold) continue;
      out.add(slotFor(c, set, subtitle: label));
    }
    return out;
  }

  bool _revealing = false;

  Future<void> _onTap(ShelfSlot slot) async {
    final store = AppScope.read(context).collection;
    final card = slot.card;
    if (card == null) return;
    if (store.owns(card.id)) {
      openCardDetail(context, card, slot.set);
      return;
    }
    if (_revealing) return; // doppio tocco durante l'animazione
    _revealing = true;
    // Prima la rivelazione, poi la carta entra nella collezione: così cade
    // sul ripiano subito dopo, ed eventuali medaglie arrivano per ultime.
    try {
      await showCardReveal(context, card, slot.set);
    } finally {
      _revealing = false;
    }
    store.stash(card.id);
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _measureHeader();
    });
    return ListenableBuilder(
      listenable: Listenable.merge([scope.collection, scope.lang]),
      builder: (context, _) {
        final s = scope.lang.s;
        final slots = _slots(s);
        final searching = _search.text.trim().isNotEmpty;
        // Tocco in un punto qualsiasi fuori dalla ricerca = chiude la tastiera.
        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
          child: Stack(
          fit: StackFit.expand,
          children: [
            // Mobile a mensole (scorre sotto l'intestazione).
            Positioned.fill(
              child: ListView(
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsets.fromLTRB(10, _headerHeight, 10, 130 + MediaQuery.paddingOf(context).bottom),
                children: [
                  if (slots.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 40),
                      child: Text(s.noResults, textAlign: TextAlign.center, style: T.ui(14, color: SC.muted)),
                    )
                  else
                    TweenAnimationBuilder<double>(
                      key: ValueKey('$_setId-$_loadN-$searching'),
                      tween: Tween(begin: 0, end: 1),
                      duration: const Duration(milliseconds: 600),
                      curve: Curves.easeOutCubic,
                      builder: (context, v, child) => Opacity(
                        opacity: v,
                        child: Transform.translate(offset: Offset(0, (1 - v) * 40), child: child),
                      ),
                      child: ShelfCabinet(slots: slots, onTap: _onTap),
                    ),
                ],
              ),
            ),
            // Sfumatura che fa "sparire" le mensole sotto l'intestazione.
            // (Posizionata: così lo Stack occupa tutto lo schermo e le mensole si vedono.)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: _headerHeight,
              child: IgnorePointer(
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [SC.black, SC.black, Color(0x000B0A0A)],
                    stops: [0, .84, 1],
                  ),
                ),
              ),
              ),
            ),
            // Alone bordeaux in alto a destra.
            Positioned(
              right: -120,
              top: -110,
              child: IgnorePointer(
                child: Container(
                  width: 300,
                  height: 260,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [BoxShadow(color: SC.bordeaux.withValues(alpha: .5), blurRadius: 110, spreadRadius: 30)],
                  ),
                ),
              ),
            ),
            Positioned(
              top: MediaQuery.paddingOf(context).top + 8,
              left: 14,
              right: 14,
              child: Column(
                key: _headerKey,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      _Avatar(onTap: widget.onOpenProfile, label: s.profile),
                      const Spacer(),
                      _LangToggle(scope: scope),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Glass(
                    radius: 18,
                    height: 52,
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
                            textInputAction: TextInputAction.search,
                            decoration: InputDecoration(
                              isCollapsed: true,
                              border: InputBorder.none,
                              hintText: s.search,
                              hintStyle: T.ui(15, weight: 600, color: SC.mutedDark),
                            ),
                          ),
                        ),
                        if (searching)
                          GestureDetector(
                            onTap: () => setState(_search.clear),
                            child: const Icon(Icons.close_rounded, color: SC.muted, size: 18),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  _TotalLine(owned: scope.collection.ownedCount, total: scope.catalog.totalCards, s: s),
                  const SizedBox(height: 10),
                  if (!searching) ...[
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      clipBehavior: Clip.none,
                      child: Row(
                        children: [
                          for (final f in ShowcaseFilter.values)
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: _Chip(
                                label: switch (f) {
                                  ShowcaseFilter.all => '${s.all} ${scope.catalog.setById(_setId!).size}',
                                  ShowcaseFilter.missing => s.missing,
                                  ShowcaseFilter.spares => s.spares,
                                  ShowcaseFilter.gold => s.gold,
                                },
                                active: _filter == f,
                                onTap: () => setState(() => _filter = f),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _SetSelector(
                      set: scope.catalog.setById(_setId!),
                      index: scope.catalog.sets.indexWhere((x) => x.id == _setId) + 1,
                      totalSets: scope.catalog.sets.length,
                      got: scope.collection.ownedInSet(_setId!),
                      s: s,
                      onTap: _pickSet,
                    ),
                  ] else
                    Padding(
                      padding: const EdgeInsets.only(left: 4),
                      child: Text('${s.searchResults} · ${slots.length}'.toUpperCase(), style: T.eyebrow()),
                    ),
                ],
              ),
            ),
          ],
          ),
        );
      },
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.onTap, required this.label});
  final VoidCallback onTap;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: SC.bordeaux,
            border: Border.all(color: SC.gold, width: 1.5),
            boxShadow: const [BoxShadow(color: SC.black, spreadRadius: 2)],
          ),
          child: const Icon(Icons.person_rounded, color: SC.goldLight, size: 22),
        ),
      ),
    );
  }
}

class _LangToggle extends StatelessWidget {
  const _LangToggle({required this.scope});
  final AppScope scope;

  @override
  Widget build(BuildContext context) {
    return Glass(
      radius: 15,
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final l in AppLang.values)
            Semantics(
              button: true,
              selected: scope.lang.value == l,
              child: GestureDetector(
                onTap: () => scope.lang.set(l, scope.prefs),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  width: 40,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: scope.lang.value == l ? SC.white : Colors.transparent,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Text(l.name.toUpperCase(),
                      style: T.ui(12, weight: 700, color: scope.lang.value == l ? SC.bordeauxDark : SC.muted)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _TotalLine extends StatelessWidget {
  const _TotalLine({required this.owned, required this.total, required this.s});
  final int owned;
  final int total;
  final S s;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        children: [
          Text('$owned ', style: T.mono(12, color: SC.goldLight)),
          Text(s.stashedOf.replaceAll('{total}', '$total'), style: T.ui(12, weight: 600, color: SC.muted)),
          const SizedBox(width: 10),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: total == 0 ? 0 : owned / total,
                minHeight: 3,
                backgroundColor: Colors.white.withValues(alpha: .08),
                valueColor: const AlwaysStoppedAnimation(SC.gold),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.active, required this.onTap});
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
            color: active ? null : Colors.white.withValues(alpha: .05),
            border: Border.all(color: active ? SC.gold.withValues(alpha: .6) : Colors.white.withValues(alpha: .1)),
          ),
          child: Text(label, style: T.ui(12, weight: 700, color: active ? SC.white : const Color(0xFFCFC7C2))),
        ),
      ),
    );
  }
}

class _SetSelector extends StatelessWidget {
  const _SetSelector({required this.set, required this.index, required this.totalSets, required this.got, required this.s, required this.onTap});
  final CardSet set;
  final int index;
  final int totalSets;
  final int got;
  final S s;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: s.chooseAlbum,
      child: GestureDetector(
        onTap: onTap,
        child: Glass(
          radius: 18,
          padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${s.set} ${index.toString().padLeft(2, '0')} ${s.of} $totalSets'.toUpperCase(), style: T.eyebrow()),
                    const SizedBox(height: 4),
                    Text(set.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.display(22)),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text.rich(TextSpan(children: [
                    TextSpan(text: '$got', style: T.mono(16, color: SC.goldLight)),
                    TextSpan(text: '/${set.size}', style: T.mono(11, color: SC.mutedDark)),
                  ])),
                  const SizedBox(height: 5),
                  SizedBox(
                    width: 56,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: got / set.size,
                        minHeight: 4,
                        backgroundColor: Colors.white.withValues(alpha: .1),
                        valueColor: const AlwaysStoppedAnimation(SC.gold),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 10),
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: SC.bordeauxLight.withValues(alpha: .55),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: const Color(0x38FFBEC8)),
                ),
                child: const Icon(Icons.keyboard_arrow_down_rounded, color: SC.goldLight, size: 20),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
