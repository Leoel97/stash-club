import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:material_ui/material_ui.dart';

import '../app/app_scope.dart';
import '../app/theme.dart';
import '../data/friends.dart';
import '../data/medals.dart';
import '../data/spots.dart';
import 'map/map_screen.dart';
import 'medals/medal_unlock.dart';
import 'profile/profile_screen.dart';
import 'showcase/showcase_screen.dart';
import 'update_prompt.dart';
import 'widgets/glass_nav_bar.dart';
import 'widgets/sc_ui.dart';

/// Struttura principale: le tre sezioni restano in memoria (IndexedStack)
/// e la barra in vetro galleggia sopra il contenuto.
class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> with WidgetsBindingObserver {
  int _index = 0;
  FriendsController? _friends;
  MedalsController? _medals;
  SpotsController? _spots;
  StreamSubscription<Uri>? _linkSub;
  bool _celebrating = false;

  @override
  void initState() {
    super.initState();
    // "Vedi gli spot sulla mappa" dal Profilo: si passa alla scheda Mappa.
    _friends = AppScope.read(context).friends;
    _friends!.mapFocus.addListener(_onFocusFriend);
    // Medaglie appena sbloccate: animazione, una alla volta.
    // Link condivisi (stashclub://spot/<id>): apre lo spot sulla mappa.
    // Lo stream dà sia il link con cui l'app è stata aperta sia i successivi.
    _spots = AppScope.read(context).spots;
    _spots!.focusSpot.addListener(_onFocusSpot);
    _linkSub = AppLinks().uriLinkStream.listen(_onLink, onError: (_) {});
    _medals = AppScope.read(context).medals;
    _medals!.addListener(_onMedals);
    if (_medals!.states.isNotEmpty && !_medals!.hasStats) _medals!.refreshStats();
    _onMedals(); // sblocchi calcolati all'avvio, prima che la Shell ascoltasse
    // Al ritorno in primo piano si ricontrolla (al massimo una volta l'ora).
    WidgetsBinding.instance.addObserver(this);
    // Dopo il primo frame: c'è una versione più nuova su GitHub? (a ogni apertura)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) checkForUpdates(context);
    });
  }

  void _onFocusFriend() {
    if (_friends?.mapFocus.value != null && _index != 1) setState(() => _index = 1);
  }

  void _onFocusSpot() {
    if (_spots?.focusSpot.value != null && _index != 1) setState(() => _index = 1);
  }

  Future<void> _onLink(Uri uri) async {
    String? id;
    if (uri.scheme == 'stashclub' && uri.host == 'spot' && uri.pathSegments.isNotEmpty) {
      id = uri.pathSegments.first;
    } else if (uri.pathSegments.length == 2 && uri.pathSegments.first == 's') {
      id = uri.pathSegments[1]; // https://…/s/<id>, se un giorno lo abilitiamo
    }
    if (id == null || !mounted) return;
    final ok = await AppScope.read(context).spots.openFromLink(id);
    if (!ok && mounted) toastSc(context, AppScope.read(context).lang.sh.notFound);
  }

  void _onMedals() {
    if (_celebrating || (_medals?.pending.isEmpty ?? true)) return;
    _celebrating = true;
    // Dopo il frame: il listener può arrivare durante una build.
    WidgetsBinding.instance.addPostFrameCallback((_) => _celebrate());
  }

  Future<void> _celebrate() async {
    for (;;) {
      if (!mounted) break;
      final m = _medals?.takePending();
      if (m == null) break;
      await showMedalUnlock(context, m);
    }
    _celebrating = false;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      checkForUpdates(context, minGap: const Duration(hours: 1));
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _linkSub?.cancel();
    _spots?.focusSpot.removeListener(_onFocusSpot);
    _medals?.removeListener(_onMedals);
    _friends?.mapFocus.removeListener(_onFocusFriend);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    return ListenableBuilder(
      listenable: scope.lang,
      builder: (context, _) {
        final s = scope.lang.s;
        return Scaffold(
          backgroundColor: SC.black,
          extendBody: true,
          body: Stack(
            children: [
              IndexedStack(
                index: _index,
                sizing: StackFit.expand,
                children: [
                  ShowcaseScreen(onOpenProfile: () => setState(() => _index = 2)),
                  MapScreen(active: _index == 1, onOpenProfile: () => setState(() => _index = 2)),
                  ProfileScreen(active: _index == 2),
                ],
              ),
              Positioned(
                left: 14,
                right: 14,
                bottom: 14 + MediaQuery.paddingOf(context).bottom,
                child: GlassNavBar(
                  index: _index,
                  onTap: (i) => setState(() => _index = i),
                  items: [
                    NavItem(Icons.collections_bookmark_outlined, s.showcase),
                    NavItem(Icons.map_outlined, s.map),
                    NavItem(Icons.person_outline_rounded, s.profile),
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
