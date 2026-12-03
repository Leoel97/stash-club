import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_scope.dart';
import '../../app/strings.dart';
import '../../app/theme.dart';
import '../../data/trophies.dart';
import '../widgets/glass.dart';
import '../widgets/sc_ui.dart';

/// Colori del trofeo per grado (scuro → chiaro).
List<Color> _gradeColors(TrophyGrade g) => switch (g) {
      TrophyGrade.plat => const [Color(0xFF5E74A6), Color(0xFFE6EEFF)],
      TrophyGrade.gold => const [Color(0xFF8A5F14), Color(0xFFFFE7A0)],
      TrophyGrade.silver => const [Color(0xFF6B7280), Color(0xFFF2F4F7)],
      TrophyGrade.bronze => const [Color(0xFF6A3A1E), Color(0xFFF0B585)],
    };

/// 250000 → "250,000" (EN) / "250.000" (IT).
String _thousands(int n, bool it) {
  final s = n.toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(it ? '.' : ',');
    b.write(s[i]);
  }
  return b.toString();
}

Future<void> openTrophies(BuildContext context) =>
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const TrophiesPage()));

// ───────────────────────────── scheda nel Profilo ─────────────────────────────

class TrophiesCard extends StatelessWidget {
  const TrophiesCard({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([scope.lang, scope.trophies, scope.session]),
      builder: (context, _) {
        final tr = scope.lang.tr;
        final t = scope.trophies;
        final xbox = scope.session.profile?.platform == 'xbox';
        final total = t.all.length;
        final line = xbox
            ? '${t.count}/$total  ·  ${t.gamerscore}/${TrophiesController.totalGamerscore} G'
            : '${t.count}/$total  ·  ${tr.grades['plat']} ${t.countOf(TrophyGrade.plat)}/1';
        return Semantics(
          button: true,
          label: tr.open,
          child: GestureDetector(
            onTap: () => openTrophies(context),
            child: Glass(
              radius: 22,
              padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
              child: Row(
                children: [
                  const _Badge(grade: TrophyGrade.plat, earned: true, size: 46),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(tr.title.toUpperCase(), style: T.eyebrow()),
                        const SizedBox(height: 4),
                        Text(line, style: T.ui(15, weight: 700)),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(3),
                          child: LinearProgressIndicator(
                            value: t.count / total,
                            minHeight: 5,
                            backgroundColor: Colors.white.withValues(alpha: .08),
                            color: SC.gold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Icon(Icons.chevron_right_rounded, color: SC.muted),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

// ───────────────────────────── pagina ─────────────────────────────

enum _Filter { all, todo, done }

class TrophiesPage extends StatefulWidget {
  const TrophiesPage({super.key});

  @override
  State<TrophiesPage> createState() => _TrophiesPageState();
}

class _TrophiesPageState extends State<TrophiesPage> {
  _Filter _filter = _Filter.all;
  bool _spoilers = false;
  final Set<String> _revealed = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) AppScope.read(context).trophies.pull();
    });
  }

  void _toggle(Trophy t) {
    final scope = AppScope.read(context);
    HapticFeedback.selectionClick();
    final platinum = scope.trophies.toggle(t);
    if (platinum) {
      HapticFeedback.heavyImpact();
      toastSc(context, scope.lang.tr.platinumGot);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final pad = MediaQuery.paddingOf(context);
    return Scaffold(
      backgroundColor: SC.black,
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(center: Alignment(.5, -1.1), radius: 1.3, colors: [Color(0xFF1E1A33), SC.black]),
        ),
        child: ListenableBuilder(
          listenable: Listenable.merge([scope.lang, scope.trophies, scope.session]),
          builder: (context, _) {
            final tr = scope.lang.tr;
            final it = scope.lang.value == AppLang.it;
            final t = scope.trophies;
            final platform = scope.session.profile?.platform; // 'ps' | 'xbox' | null
            final list = t.all.where((x) => switch (_filter) {
                  _Filter.all => true,
                  _Filter.todo => !t.has(x),
                  _Filter.done => t.has(x),
                }).toList();
            return ListView(
              padding: EdgeInsets.fromLTRB(16, pad.top + 8, 16, pad.bottom + 32),
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back_rounded, color: SC.white),
                    ),
                    const SizedBox(width: 4),
                    Expanded(child: Text(tr.title, style: T.display(32))),
                    Text('${t.count}/${t.all.length}', style: T.mono(16, color: SC.goldLight)),
                    const SizedBox(width: 8),
                  ],
                ),
                const SizedBox(height: 8),
                Text(tr.subtitle, style: T.ui(13.5, color: SC.muted, height: 1.45)),
                if (!scope.session.signedIn) ...[
                  const SizedBox(height: 6),
                  Text(tr.localOnly, style: T.ui(12.5, weight: 600, color: SC.gold, height: 1.4)),
                ],
                const SizedBox(height: 16),
                _Summary(t: t, tr: tr, platform: platform),
                const SizedBox(height: 16),
                Row(
                  children: [
                    for (final f in _Filter.values) ...[
                      _Chip(
                        label: switch (f) { _Filter.all => tr.all, _Filter.todo => tr.todo, _Filter.done => tr.done },
                        active: _filter == f,
                        onTap: () => setState(() => _filter = f),
                      ),
                      const SizedBox(width: 8),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _spoilers,
                  onChanged: (v) => setState(() => _spoilers = v),
                  activeThumbColor: SC.gold,
                  title: Text(tr.showSpoilers, style: T.ui(13.5, weight: 600)),
                ),
                const SizedBox(height: 4),
                for (final x in list)
                  _TrophyRow(
                    trophy: x,
                    earned: t.has(x),
                    secret: x.hidden && !t.has(x) && !_spoilers && !_revealed.contains(x.id),
                    xbox: platform == 'xbox',
                    italian: it,
                    tr: tr,
                    onTap: () {
                      if (x.hidden && !t.has(x) && !_spoilers && !_revealed.contains(x.id)) {
                        setState(() => _revealed.add(x.id));
                      } else {
                        _toggle(x);
                      }
                    },
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.t, required this.tr, required this.platform});
  final TrophiesController t;
  final TR tr;
  final String? platform;

  @override
  Widget build(BuildContext context) {
    final grades = Row(
      children: [
        for (final g in TrophyGrade.values)
          Expanded(
            child: Column(
              children: [
                _Badge(grade: g, earned: true, size: 34),
                const SizedBox(height: 6),
                Text('${t.countOf(g)}/${TrophiesController.totalOf(g)}', style: T.mono(13, color: SC.white)),
                Text(tr.grades[g.name]!, style: T.ui(10.5, weight: 600, color: SC.muted)),
              ],
            ),
          ),
      ],
    );
    final score = Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        const _GBadge(size: 34),
        const SizedBox(width: 12),
        Text('${t.gamerscore}', style: T.mono(28, color: SC.white)),
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text(' / ${TrophiesController.totalGamerscore} G', style: T.mono(14, color: SC.muted)),
        ),
        const Spacer(),
        Text(tr.gamerscore, style: T.ui(11, weight: 700, color: SC.muted)),
      ],
    );
    return Glass(
      radius: 22,
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          if (platform != 'xbox') grades,
          if (platform == null) ...[
            const SizedBox(height: 14),
            Container(height: 1, color: Colors.white.withValues(alpha: .08)),
            const SizedBox(height: 14),
          ],
          if (platform != 'ps') score,
        ],
      ),
    );
  }
}

class _TrophyRow extends StatelessWidget {
  const _TrophyRow({
    required this.trophy,
    required this.earned,
    required this.secret,
    required this.xbox,
    required this.italian,
    required this.tr,
    required this.onTap,
  });

  final Trophy trophy;
  final bool earned, secret, xbox, italian;
  final TR tr;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final x = trophy;
    final plat = x.grade == TrophyGrade.plat;
    final desc = secret ? tr.secretText : x.description(italian);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Semantics(
        button: true,
        checked: plat ? null : earned,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: plat ? null : onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.fromLTRB(10, 10, 12, 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              color: earned ? const Color(0x1AD4AF5A) : Colors.white.withValues(alpha: .035),
              border: Border.all(color: earned ? SC.gold.withValues(alpha: .45) : Colors.white.withValues(alpha: .08)),
            ),
            child: Row(
              children: [
                xbox ? _GBadge(size: 44, value: x.gamerscore, earned: earned) : _Badge(grade: x.grade, earned: earned, size: 44),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(secret ? tr.secretName : x.name,
                          style: T.ui(15, weight: 700, color: earned ? SC.white : const Color(0xFFE2DAD5))),
                      const SizedBox(height: 2),
                      Text(desc, style: T.ui(12.5, color: SC.muted, height: 1.35)),
                      if (plat) ...[
                        const SizedBox(height: 2),
                        Text(tr.platinumAuto, style: T.ui(11.5, weight: 600, color: SC.gold)),
                      ] else if (!secret && x.target > 1) ...[
                        const SizedBox(height: 2),
                        Text(tr.goal.replaceAll('{n}', _thousands(x.target, italian)),
                            style: T.ui(11.5, weight: 600, color: SC.goldLight.withValues(alpha: .8))),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                if (secret)
                  const Icon(Icons.visibility_outlined, color: SC.muted, size: 22)
                else
                  _Check(on: earned, locked: plat),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Coppa colorata per grado; spenta se non ottenuto.
class _Badge extends StatelessWidget {
  const _Badge({required this.grade, required this.earned, required this.size});
  final TrophyGrade grade;
  final bool earned;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = _gradeColors(grade);
    return Opacity(
      opacity: earned ? 1 : .38,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(size * .28),
          color: const Color(0xFF1A1416),
          border: Border.all(color: c[1].withValues(alpha: .35)),
        ),
        child: ShaderMask(
          shaderCallback: (r) => LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [c[1], c[0], c[1]]).createShader(r),
          blendMode: BlendMode.srcIn,
          child: Icon(Icons.emoji_events_rounded, size: size * .64, color: Colors.white),
        ),
      ),
    );
  }
}

/// Gamerscore in stile Xbox.
class _GBadge extends StatelessWidget {
  const _GBadge({required this.size, this.value, this.earned = true});
  final double size;
  final int? value;
  final bool earned;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: earned ? 1 : .45,
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: const Color(0xFF0E2A12),
          border: Border.all(color: const Color(0xFF6FCF6A), width: 1.5),
        ),
        child: Text(value == null ? 'G' : '${value}G',
            style: T.ui(value == null ? size * .42 : size * .27, weight: 800, color: const Color(0xFFB6F0B1))),
      ),
    );
  }
}

class _Check extends StatelessWidget {
  const _Check({required this.on, required this.locked});
  final bool on, locked;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutBack,
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: on ? SC.goldGradient : null,
        border: Border.all(color: on ? SC.goldLight : Colors.white.withValues(alpha: locked ? .12 : .3), width: 1.5),
      ),
      child: on
          ? const Icon(Icons.check_rounded, size: 18, color: SC.ink)
          : (locked ? const Icon(Icons.lock_outline_rounded, size: 14, color: SC.mutedDark) : null),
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
          duration: const Duration(milliseconds: 200),
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: active ? SC.bordeauxGradient : null,
            color: active ? null : const Color(0xE0161011),
            border: Border.all(color: active ? SC.gold.withValues(alpha: .6) : Colors.white.withValues(alpha: .12)),
          ),
          child: Text(label, style: T.ui(12.5, weight: 700, color: active ? SC.white : const Color(0xFFE2DAD5))),
        ),
      ),
    );
  }
}
