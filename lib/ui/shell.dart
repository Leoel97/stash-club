import 'package:material_ui/material_ui.dart';

import '../app/app_scope.dart';
import '../app/theme.dart';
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

  @override
  void initState() {
    super.initState();
    // Dopo il primo frame: c'è una versione più nuova su GitHub?
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) checkForUpdates(context);
    });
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
