import 'package:material_ui/material_ui.dart';

import '../../app/app_scope.dart';
import '../../app/strings.dart';
import '../../app/theme.dart';
import 'glass.dart';

/// Prima riga comune a Vetrina e Mappa: avatar del profilo a sinistra,
/// selettore lingua EN/IT a destra.
class TopRow extends StatelessWidget {
  const TopRow({super.key, required this.onOpenProfile});
  final VoidCallback onOpenProfile;

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    return Row(
      children: [
        Semantics(
          button: true,
          label: scope.lang.s.profile,
          child: GestureDetector(
            onTap: onOpenProfile,
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: SC.bordeaux,
                border: Border.all(color: SC.gold, width: 1.5),
                boxShadow: const [BoxShadow(color: SC.black, spreadRadius: 2)],
              ),
              alignment: Alignment.center,
              // Con un account mostra l'iniziale dello username.
              child: ListenableBuilder(
                listenable: scope.session,
                builder: (context, _) {
                  final name = scope.session.profile?.username;
                  return name == null || name.isEmpty
                      ? const Icon(Icons.person_rounded, color: SC.goldLight, size: 22)
                      : Text(name.substring(0, 1).toUpperCase(), style: T.display(20, color: SC.goldLight));
                },
              ),
            ),
          ),
        ),
        const Spacer(),
        Glass(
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
        ),
      ],
    );
  }
}
