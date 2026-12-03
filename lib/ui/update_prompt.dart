import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app/app_scope.dart';
import '../app/theme.dart';
import '../data/update_checker.dart';
import 'widgets/sc_ui.dart';

/// Controlla gli aggiornamenti e, se ce n'è uno, mostra il pannello.
///
/// [manual] = l'utente ha premuto "Controlla aggiornamenti": in quel caso
/// diciamo anche "Hai già l'ultima versione" o l'eventuale errore.
/// [minGap]: per il ritorno in primo piano, salta se l'ultimo controllo è recente.
Future<void> checkForUpdates(BuildContext context, {bool manual = false, Duration? minGap}) async {
  if (_sheetOpen) return; // il pannello è già aperto
  final scope = AppScope.read(context);
  final ux = scope.lang.ux;
  UpdateInfo? info;
  try {
    info = await scope.updates.check(force: manual, minGap: minGap);
  } catch (_) {
    if (manual && context.mounted) toastSc(context, ux.updateError);
    return;
  }
  if (!context.mounted) return;
  if (info == null) {
    if (manual) toastSc(context, ux.updateLatest);
    return;
  }
  if (_sheetOpen) return;
  _sheetOpen = true;
  try {
    await showUpdateSheet(context, info);
  } finally {
    _sheetOpen = false;
  }
}

bool _sheetOpen = false;

Future<void> showUpdateSheet(BuildContext context, UpdateInfo info) {
  final scope = AppScope.read(context);
  final ux = scope.lang.ux;
  return showScSheet<void>(
    context,
    title: ux.updateTitle,
    child: SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(ux.updateText.replaceAll('{v}', info.version), style: T.ui(14, color: SC.muted, height: 1.45)),
          if (info.notes.trim().isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              constraints: const BoxConstraints(maxHeight: 180),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .04),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white.withValues(alpha: .08)),
              ),
              child: SingleChildScrollView(
                child: Text(info.notes.trim(), style: T.ui(12.5, color: SC.white, height: 1.45)),
              ),
            ),
          ],
          const SizedBox(height: 18),
          Builder(
            builder: (ctx) => ScButton(
              label: ux.updateDownload,
              icon: Icons.download_rounded,
              onTap: () async {
                final ok = await launchUrl(Uri.parse(info.apkUrl), mode: LaunchMode.externalApplication);
                if (!ctx.mounted) return;
                Navigator.pop(ctx);
                if (ok && context.mounted) toastSc(context, ux.updateHowTo);
              },
            ),
          ),
          const SizedBox(height: 8),
          Builder(
            builder: (ctx) => ScButton(
              label: ux.updateLater,
              kind: ScButtonKind.secondary,
              onTap: () {
                scope.updates.dismiss(info);
                Navigator.pop(ctx);
              },
            ),
          ),
        ],
      ),
    ),
  );
}
