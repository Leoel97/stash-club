import 'package:material_ui/material_ui.dart';

import '../../app/app_scope.dart';
import '../../app/theme.dart';
import '../../app/version.dart';
import '../widgets/brand_mark.dart';
import '../update_prompt.dart';
import '../widgets/glass.dart';

/// Pagina Info: logo, versione, avviso "app non ufficiale", privacy,
/// nota sui dati delle carte e licenze open source.
class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final m = scope.lang.m;
    final pad = MediaQuery.paddingOf(context);
    return Scaffold(
      backgroundColor: SC.black,
      body: Stack(
        children: [
          Positioned(
            right: -120,
            top: -110,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [BoxShadow(color: SC.bordeaux.withValues(alpha: .45), blurRadius: 120, spreadRadius: 40)],
              ),
            ),
          ),
          ListView(
            padding: EdgeInsets.fromLTRB(18, pad.top + 8, 18, pad.bottom + 32),
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Semantics(
                  button: true,
                  label: scope.lang.s.close,
                  child: GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: const Glass(radius: 14, width: 44, height: 44, child: Icon(Icons.arrow_back_rounded, color: SC.white)),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              const Center(child: BrandMark(size: 120)),
              const SizedBox(height: 18),
              Center(child: Text('Stash Club', style: T.display(38))),
              const SizedBox(height: 8),
              Center(child: Text('COLLECT · FLEX · STASH IN', style: T.eyebrow())),
              const SizedBox(height: 10),
              Center(child: Text('${m.version} $appVersion ($appBuild)', style: T.ui(12, color: SC.muted))),
              const SizedBox(height: 12),
              Center(
                child: TextButton.icon(
                  onPressed: () => checkForUpdates(context, manual: true),
                  icon: const Icon(Icons.system_update_rounded, size: 18, color: SC.gold),
                  label: Text(scope.lang.ux.updateCheck, style: T.ui(13, weight: 700, color: SC.gold)),
                ),
              ),
              const SizedBox(height: 16),
              _Block(title: m.disclaimerTitle, text: m.disclaimer, icon: Icons.info_outline_rounded),
              const SizedBox(height: 10),
              _Block(title: m.privacyTitle, text: m.privacy, icon: Icons.lock_outline_rounded),
              const SizedBox(height: 10),
              _Block(title: scope.lang.s.albums, text: m.dataNote, icon: Icons.collections_bookmark_outlined),
              const SizedBox(height: 10),
              GestureDetector(
                onTap: () => showLicensePage(
                  context: context,
                  applicationName: 'Stash Club',
                  applicationVersion: appVersion,
                  applicationIcon: const Padding(padding: EdgeInsets.all(12), child: BrandMark(size: 64)),
                ),
                child: Glass(
                  radius: 18,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  child: Row(
                    children: [
                      const Icon(Icons.description_outlined, color: SC.gold, size: 20),
                      const SizedBox(width: 12),
                      Expanded(child: Text(m.licenses, style: T.ui(14, weight: 600))),
                      const Icon(Icons.chevron_right_rounded, color: SC.muted),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Center(child: Text(m.madeWith, style: T.ui(11, color: SC.mutedDark))),
            ],
          ),
        ],
      ),
    );
  }
}

class _Block extends StatelessWidget {
  const _Block({required this.title, required this.text, required this.icon});
  final String title;
  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Glass(
      radius: 18,
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: SC.gold, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: T.ui(14, weight: 700)),
                const SizedBox(height: 4),
                Text(text, style: T.ui(13, color: SC.muted, height: 1.45)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
