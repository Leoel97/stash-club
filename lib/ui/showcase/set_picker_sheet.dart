import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../../app/app_scope.dart';
import '../../app/theme.dart';
import '../../data/models.dart';
import '../widgets/collectible_card.dart';

/// Pannello dal basso con tutte le serie: colore, avanzamento,
/// "Complete" quando finita. Restituisce l'id della serie scelta.
Future<String?> showSetPicker(BuildContext context, String currentId) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: const Color(0x99080405),
    builder: (_) => _SetPicker(currentId: currentId),
  );
}

class _SetPicker extends StatelessWidget {
  const _SetPicker({required this.currentId});
  final String currentId;

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final s = scope.lang.s;
    final sets = scope.catalog.sets;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .78),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xEB161011),
              border: Border(top: BorderSide(color: Colors.white.withValues(alpha: .12))),
            ),
            padding: EdgeInsets.fromLTRB(14, 10, 14, 20 + MediaQuery.paddingOf(context).bottom),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(width: 40, height: 5, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(99))),
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 14, 4, 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(s.albums, style: T.display(22)),
                      const Spacer(),
                      Text('${sets.length} ${s.sets}', style: T.ui(12, color: SC.muted)),
                    ],
                  ),
                ),
                Flexible(
                  child: ListenableBuilder(
                    listenable: scope.collection,
                    builder: (context, _) => ListView.separated(
                      shrinkWrap: true,
                      itemCount: sets.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 6),
                      itemBuilder: (context, i) => _SetRow(
                        set: sets[i],
                        got: scope.collection.ownedInSet(sets[i].id),
                        active: sets[i].id == currentId,
                        completeLabel: s.complete,
                        onTap: () => Navigator.pop(context, sets[i].id),
                      ),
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

class _SetRow extends StatelessWidget {
  const _SetRow({required this.set, required this.got, required this.active, required this.completeLabel, required this.onTap});
  final CardSet set;
  final int got;
  final bool active;
  final String completeLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final complete = got >= set.size;
    return Semantics(
      button: true,
      selected: active,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 60),
          padding: const EdgeInsets.fromLTRB(8, 8, 12, 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: active ? SC.bordeauxLight.withValues(alpha: .45) : Colors.white.withValues(alpha: .035),
            border: Border.all(color: active ? SC.gold.withValues(alpha: .5) : Colors.white.withValues(alpha: .06)),
          ),
          child: Row(
            children: [
              // Miniatura dell'illustrazione della serie (bordo oro se completa).
              Container(
                width: 36,
                height: 36 / kCardRatio,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(color: complete ? SC.gold : Colors.white.withValues(alpha: .18), width: complete ? 1.5 : 1),
                  boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 6, offset: Offset(0, 3))],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: CardArt(set: set, width: 36),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(set.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.ui(14, weight: 600)),
                    const SizedBox(height: 7),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: got / set.size,
                        minHeight: 4,
                        backgroundColor: Colors.white.withValues(alpha: .08),
                        valueColor: const AlwaysStoppedAnimation(SC.gold),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Text(complete ? completeLabel : '$got/${set.size}', style: T.mono(12, color: const Color(0xFFCFC7C2))),
            ],
          ),
        ),
      ),
    );
  }
}
