import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_scope.dart';
import '../../app/theme.dart';
import '../../data/medals.dart';
import 'medal_view.dart';

/// Festeggia una medaglia sbloccata (o salita di livello): arriva girando
/// su sé stessa, lampo dorato, scintille. Si chiude con il pulsante.
Future<void> showMedalUnlock(BuildContext context, MedalState m) {
  HapticFeedback.heavyImpact();
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierColor: const Color(0x00000000),
    transitionDuration: const Duration(milliseconds: 260),
    pageBuilder: (ctx, _, _) => _UnlockView(medal: m),
    transitionBuilder: (ctx, a, _, child) => FadeTransition(opacity: a, child: child),
  );
}

class _UnlockView extends StatefulWidget {
  const _UnlockView({required this.medal});
  final MedalState medal;

  @override
  State<_UnlockView> createState() => _UnlockViewState();
}

class _UnlockViewState extends State<_UnlockView> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..forward();

  // Scintille: direzione e velocità casuali ma fisse per tutta l'animazione.
  final _sparks = List.generate(18, (i) {
    final r = math.Random(i * 7 + 3);
    return (angle: i / 18 * math.pi * 2 + r.nextDouble() * .3, speed: .7 + r.nextDouble() * .6, size: 3 + r.nextDouble() * 4);
  });

  @override
  void initState() {
    super.initState();
    // Secondo colpetto quando la medaglia si ferma.
    Future.delayed(const Duration(milliseconds: 1050), () {
      if (mounted) HapticFeedback.mediumImpact();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final md = scope.lang.md;
    final m = widget.medal;
    final id = m.def.id;
    final firstLevel = m.level == 0;
    final size = math.min(MediaQuery.sizeOf(context).width * .62, 260.0);

    return BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
      child: Material(
        color: const Color(0xE60B0A0A),
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text((firstLevel ? md.unlocked : md.levelUp).toUpperCase(), style: T.eyebrow()),
                  const SizedBox(height: 28),
                  SizedBox(
                    width: size * 1.6,
                    height: size * 1.4,
                    child: AnimatedBuilder(
                      animation: _c,
                      builder: (context, child) {
                        final v = _c.value;
                        // 0 → 0.7: entra girando due volte e crescendo.
                        final spinT = Curves.easeOutCubic.transform((v / .7).clamp(0.0, 1.0));
                        final angle = -4 * math.pi * (1 - spinT);
                        final scale = .3 + .7 * Curves.easeOutBack.transform((v / .7).clamp(0.0, 1.0));
                        // Lampo tra 0.35 e 1.
                        final f = ((v - .35) / .65).clamp(0.0, 1.0);
                        final flash = f < .2 ? f / .2 : 1 - (f - .2) / .8;
                        return Stack(
                          alignment: Alignment.center,
                          clipBehavior: Clip.none,
                          children: [
                            // Lampo dorato.
                            Transform.scale(
                              scale: .5 + f,
                              child: Opacity(
                                opacity: flash.clamp(0.0, 1.0),
                                child: Container(
                                  width: size * 1.5,
                                  height: size * 1.5,
                                  decoration: const BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: RadialGradient(colors: [Color(0xBFFFECAA), Color(0x40D4AF5A), Color(0x00D4AF5A)], stops: [0, .4, .7]),
                                  ),
                                ),
                              ),
                            ),
                            // Scintille.
                            for (final sp in _sparks)
                              if (f > 0)
                                Transform.translate(
                                  offset: Offset(math.cos(sp.angle), math.sin(sp.angle)) * (size * .45 + size * .55 * sp.speed * Curves.easeOut.transform(f)),
                                  child: Opacity(
                                    opacity: (1 - f).clamp(0.0, 1.0),
                                    child: Container(
                                      width: sp.size,
                                      height: sp.size,
                                      decoration: const BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: SC.goldLight,
                                        boxShadow: [BoxShadow(color: SC.gold, blurRadius: 8)],
                                      ),
                                    ),
                                  ),
                                ),
                            // La medaglia.
                            Transform.scale(
                              scale: scale,
                              child: Transform(
                                alignment: Alignment.center,
                                transform: Matrix4.identity()
                                  ..setEntry(3, 2, .0012)
                                  ..rotateY(angle),
                                child: child,
                              ),
                            ),
                          ],
                        );
                      },
                      child: MedalView(icon: medalIcons[id]!, tier: m.tier, size: size, sheen: true, interactive: true),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(md.tiers[m.tier!.name]!.toUpperCase(), style: T.eyebrow(color: SC.goldLight)),
                  const SizedBox(height: 8),
                  Text(md.names[id]!, textAlign: TextAlign.center, style: T.display(34)),
                  const SizedBox(height: 10),
                  Text(md.rules[id]!, textAlign: TextAlign.center, style: T.ui(14.5, color: SC.muted, height: 1.45)),
                  const SizedBox(height: 28),
                  SizedBox(
                    width: 220,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: SC.bordeaux,
                        foregroundColor: SC.white,
                        minimumSize: const Size.fromHeight(50),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: SC.gold.withValues(alpha: .6))),
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(md.great, style: T.ui(15, weight: 700)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
