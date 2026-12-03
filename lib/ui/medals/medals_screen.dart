import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_scope.dart';
import '../../app/strings.dart';
import '../../app/theme.dart';
import '../../data/medals.dart';
import '../widgets/glass.dart';
import '../widgets/sc_ui.dart';
import 'medal_view.dart';

String _progressText(MedalState m, MD md) =>
    m.maxed ? md.tiers[m.tier!.name]! : '${m.value} / ${m.target}';

String _groupName(MedalGroup g, MD md) => switch (g) {
      MedalGroup.collection => md.groupCollection,
      MedalGroup.community => md.groupCommunity,
      MedalGroup.special => md.groupSpecial,
    };

Future<void> openMedals(BuildContext context) =>
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const MedalsPage()));

// ───────────────────────────── striscia nel Profilo ─────────────────────────────

/// Anteprima delle medaglie nel Profilo: le sbloccate per prime.
/// Le medaglie qui sono ferme (niente sensore: il Profilo resta in memoria).
class MedalsStrip extends StatelessWidget {
  const MedalsStrip({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([scope.lang, scope.medals]),
      builder: (context, _) {
        final md = scope.lang.md;
        final list = [...scope.medals.states]..sort((a, b) {
            if (a.unlocked != b.unlocked) return a.unlocked ? -1 : 1;
            return (b.tier?.index ?? -1).compareTo(a.tier?.index ?? -1);
          });
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text('${md.title.toUpperCase()}  ·  ${scope.medals.unlockedCount}/${list.length}', style: T.eyebrow()),
                const Spacer(),
                TextButton(
                  onPressed: () => openMedals(context),
                  child: Text(md.seeAll, style: T.ui(13, weight: 700, color: SC.gold)),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Semantics(
              button: true,
              label: md.seeAll,
              child: GestureDetector(
                onTap: () => openMedals(context),
                child: Glass(
                  radius: 22,
                  padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
                  child: SizedBox(
                    height: 64,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: list.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 10),
                      itemBuilder: (context, i) => MedalView(
                        icon: medalIcons[list[i].def.id]!,
                        tier: list[i].tier,
                        size: 64,
                        live: false,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

// ───────────────────────────── bacheca ─────────────────────────────

class MedalsPage extends StatefulWidget {
  const MedalsPage({super.key});

  @override
  State<MedalsPage> createState() => _MedalsPageState();
}

class _MedalsPageState extends State<MedalsPage> {
  @override
  void initState() {
    super.initState();
    // Numeri della community aggiornati all'apertura.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) AppScope.read(context).medals.refreshStats();
    });
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final pad = MediaQuery.paddingOf(context);
    return Scaffold(
      backgroundColor: SC.black,
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(center: Alignment(-.4, -1.1), radius: 1.3, colors: [Color(0xFF2A0A12), SC.black]),
        ),
        child: ListenableBuilder(
          listenable: Listenable.merge([scope.lang, scope.medals, scope.session]),
          builder: (context, _) {
            final md = scope.lang.md;
            final states = scope.medals.states;
            return ListView(
              padding: EdgeInsets.fromLTRB(18, pad.top + 8, 18, pad.bottom + 32),
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back_rounded, color: SC.white),
                    ),
                    const SizedBox(width: 4),
                    Expanded(child: Text(md.title, style: T.display(32))),
                    Text('${scope.medals.unlockedCount}/${states.length}', style: T.mono(16, color: SC.goldLight)),
                    const SizedBox(width: 8),
                  ],
                ),
                const SizedBox(height: 10),
                Text(md.autoHint, style: T.ui(13.5, color: SC.muted, height: 1.45)),
                if (!scope.session.signedIn) ...[
                  const SizedBox(height: 10),
                  Text(md.signInHint, style: T.ui(13.5, weight: 600, color: SC.gold, height: 1.45)),
                ],
                for (final g in MedalGroup.values) ...[
                  const SizedBox(height: 26),
                  Text(_groupName(g, md).toUpperCase(), style: T.eyebrow()),
                  const SizedBox(height: 14),
                  LayoutBuilder(builder: (context, box) {
                    final w = (box.maxWidth - 2 * 12) / 3;
                    return Wrap(
                      spacing: 12,
                      runSpacing: 22,
                      children: [
                        for (final m in states.where((x) => x.def.group == g))
                          SizedBox(width: w, child: _MedalTile(medal: m, md: md, size: w * .82)),
                      ],
                    );
                  }),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _MedalTile extends StatelessWidget {
  const _MedalTile({required this.medal, required this.md, required this.size});
  final MedalState medal;
  final MD md;
  final double size;

  @override
  Widget build(BuildContext context) {
    final m = medal;
    final id = m.def.id;
    return Semantics(
      button: true,
      label: '${md.names[id]}, ${m.unlocked ? md.tiers[m.tier!.name] : md.locked}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          showMedalSheet(context, m);
        },
        child: Column(
          children: [
            MedalView(icon: medalIcons[id]!, tier: m.tier, size: size, tiltAmount: .8),
            const SizedBox(height: 10),
            Text(md.names[id]!,
                textAlign: TextAlign.center,
                maxLines: 2,
                style: T.ui(13, weight: 700, color: m.unlocked ? SC.white : SC.mutedDark, height: 1.2)),
            const SizedBox(height: 6),
            _Bar(value: m.progress, width: size),
            const SizedBox(height: 4),
            Text(_progressText(m, md), style: T.ui(11, weight: 700, color: SC.gold)),
          ],
        ),
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.value, required this.width});
  final double value;
  final double width;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: 5,
      decoration: BoxDecoration(color: Colors.white.withValues(alpha: .08), borderRadius: BorderRadius.circular(3)),
      alignment: Alignment.centerLeft,
      child: FractionallySizedBox(
        widthFactor: value,
        child: Container(decoration: BoxDecoration(gradient: SC.goldGradient, borderRadius: BorderRadius.circular(3))),
      ),
    );
  }
}

// ───────────────────────────── dettaglio ─────────────────────────────

Future<void> showMedalSheet(BuildContext context, MedalState m) {
  final md = AppScope.read(context).lang.md;
  return showScSheet<void>(context, title: md.names[m.def.id]!, child: _MedalDetail(medal: m));
}

class _MedalDetail extends StatelessWidget {
  const _MedalDetail({required this.medal});
  final MedalState medal;

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final md = scope.lang.md;
    final m = medal;
    final id = m.def.id;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(child: MedalView(icon: medalIcons[id]!, tier: m.tier, size: 210, sheen: true, interactive: true)),
          const SizedBox(height: 18),
          Center(
            child: Text(
              (m.unlocked ? md.tiers[m.tier!.name]! : md.locked).toUpperCase(),
              style: T.eyebrow(color: m.unlocked ? SC.goldLight : SC.mutedDark),
            ),
          ),
          const SizedBox(height: 10),
          Text(md.rules[id]!, textAlign: TextAlign.center, style: T.ui(15, color: const Color(0xFFD8D0CB), height: 1.45)),
          if (m.def.needsAccount && !scope.session.signedIn) ...[
            const SizedBox(height: 8),
            Text(md.signInHint, textAlign: TextAlign.center, style: T.ui(13, weight: 600, color: SC.gold)),
          ],
          const SizedBox(height: 18),
          Center(child: _Bar(value: m.progress, width: 220)),
          const SizedBox(height: 6),
          Center(
            child: Text(
              m.maxed ? md.maxed : '${m.value} / ${m.target}  ·  ${md.next.replaceAll('{n}', md.tiers[m.def.levels[m.level + 1].$1.name]!)}',
              style: T.ui(12.5, weight: 700, color: SC.gold),
            ),
          ),
          if (m.def.levels.length > 1) ...[
            const SizedBox(height: 22),
            Text(md.levels.toUpperCase(), style: T.eyebrow()),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                for (var i = 0; i < m.def.levels.length; i++)
                  Column(
                    children: [
                      MedalView(icon: medalIcons[id]!, tier: i <= m.level ? m.def.levels[i].$1 : null, size: 52, live: false),
                      const SizedBox(height: 6),
                      Text(md.tiers[m.def.levels[i].$1.name]!, style: T.ui(11, weight: 700, color: i <= m.level ? SC.white : SC.mutedDark)),
                      Text('${m.thresholds[i]}', style: T.mono(11, color: SC.goldLight)),
                    ],
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
