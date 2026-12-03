import 'package:material_ui/material_ui.dart';

import '../app/app_scope.dart';
import '../app/theme.dart';
import '../data/friends.dart';
import '../data/medals.dart';
import 'medals/medal_unlock.dart';
import 'map/map_screen.dart';
import 'profile/profile_screen.dart';
import 'update_prompt.dart';
import 'showcase/showcase_screen.dart';
import 'widgets/glass_nav_bar.dart';

/// Struttura principale: le tre sezioni restano in memoria (IndexedStack)
/// e la barra in vetro galleggia sopra il contenuto.
class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _index = 0;
  FriendsController? _friends;
  MedalsController? _medals;
  bool _celebrating = false;

  @override
  void initState() {
    super.initState();
    // "Vedi gli spot sulla mappa" dal Profilo: si passa alla scheda Mappa.
    _friends = AppScope.read(context).friends;
    _friends!.mapFocus.addListener(_onFocusFriend);
    // Medaglie appena sbloccate: animazione, una alla volta.
    _medals = AppScope.read(context).medals;
    _medals!.addListener(_onMedals);
    if (_medals!.states.isNotEmpty && !_medals!.hasStats) _medals!.refreshStats();
    _onMedals(); // sblocchi calcolati all'avvio, prima che la Shell ascoltasse
    // Dopo il primo frame: c'è una versione più nuova su GitHub?
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) checkForUpdates(context);
    });
  }

  void _onFocusFriend() {
    if (_friends?.mapFocus.value != null && _index != 1) setState(() => _index = 1);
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
  void dispose() {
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
