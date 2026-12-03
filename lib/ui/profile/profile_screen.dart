import 'package:material_ui/material_ui.dart';

import '../../app/app_scope.dart';
import '../../app/strings.dart';
import '../../app/theme.dart';
import '../../data/api_client.dart';
import '../../data/collection_sync.dart';
import '../../data/friends.dart';
import '../about/about_page.dart';
import '../medals/medals_screen.dart';
import '../trophies/trophies_screen.dart';
import '../widgets/brand_mark.dart';
import '../widgets/glass.dart';
import '../widgets/sc_ui.dart';
import 'profile_sheets.dart';

/// Testo d'errore leggibile per qualsiasi eccezione delle chiamate.
String errorText(Object e, P p) => e is ApiException ? p.error(e.code) : p.error('generic');

/// Profilo: tre stati.
/// 1. Senza account → invito (facoltativo) ad accedere con Google.
/// 2. Collegato ma senza username → scelta dello username.
/// 3. Collegato → profilo, statistiche, amici, account.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.active});

  /// true quando la scheda Profilo è quella visibile: serve a ricaricare
  /// gli amici ogni volta che ci si entra.
  final bool active;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _loadedOnce = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.active && !_loadedOnce) _reloadFriends();
  }

  @override
  void didUpdateWidget(ProfileScreen old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) _reloadFriends();
  }

  /// Dopo il frame corrente: caricare notifica i listener, e non si può
  /// farlo mentre Flutter sta ancora costruendo l'interfaccia.
  void _reloadFriends() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final scope = AppScope.of(context);
      if (!scope.session.signedIn || scope.session.needsUsername) return;
      _loadedOnce = true;
      scope.friends.load();
      scope.medals.refreshStats();
    });
  }

  Future<void> _signIn() async {
    final scope = AppScope.of(context);
    final p = scope.lang.p;
    try {
      final ok = await scope.session.signInWithGoogle();
      if (ok && mounted && !scope.session.needsUsername) _reloadFriends();
    } catch (e) {
      if (mounted) toastSc(context, errorText(e, p));
    }
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([scope.lang, scope.session, scope.collection, scope.friends, scope.sync.status]),
      builder: (context, _) {
        final p = scope.lang.p;
        final session = scope.session;
        final pad = MediaQuery.paddingOf(context);
        final Widget content;
        if (!session.signedIn) {
          content = _SignedOut(p: p, busy: session.busy, onSignIn: _signIn);
        } else if (session.needsUsername) {
          content = _ChooseUsername(onDone: _reloadFriends);
        } else {
          content = const _SignedIn();
        }
        return Stack(
          children: [
            Positioned(
              right: -120,
              top: -110,
              child: IgnorePointer(
                child: Container(
                  width: 300,
                  height: 300,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [BoxShadow(color: SC.bordeaux.withValues(alpha: .45), blurRadius: 120, spreadRadius: 40)],
                  ),
                ),
              ),
            ),
            GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: () => FocusScope.of(context).unfocus(),
              child: RefreshIndicator(
                color: SC.gold,
                backgroundColor: const Color(0xFF241A1C),
                edgeOffset: pad.top,
                onRefresh: () async {
                  if (!session.signedIn) return;
                  await Future.wait([session.refresh(), scope.sync.retry(), scope.friends.load()]);
                },
                child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsets.fromLTRB(18, pad.top + 16, 18, pad.bottom + 120),
                children: [
                  Text(scope.lang.s.profile.toUpperCase(), style: T.eyebrow()),
                  const SizedBox(height: 14),
                  AnimatedSwitcher(duration: const Duration(milliseconds: 300), child: content),
                ],
              ),
              ),
            ),
          ],
        );
      },
    );
  }
}

// ───────────────────────────── 1. senza account ─────────────────────────────

class _SignedOut extends StatelessWidget {
  const _SignedOut({required this.p, required this.busy, required this.onSignIn});
  final P p;
  final bool busy;
  final VoidCallback onSignIn;

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const ValueKey('out'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Glass(
          radius: 28,
          padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Center(child: BrandMark(size: 76)),
              const SizedBox(height: 16),
              Center(child: Text(p.signInTitle, style: T.display(30))),
              const SizedBox(height: 10),
              Center(child: Text(p.signInText, textAlign: TextAlign.center, style: T.ui(14, color: SC.muted))),
              const SizedBox(height: 16),
              for (final perk in [
                (Icons.cloud_done_outlined, p.perkSync),
                (Icons.group_outlined, p.perkFriends),
                (Icons.place_outlined, p.perkSpots),
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: SC.bordeaux.withValues(alpha: .5),
                          border: Border.all(color: SC.gold.withValues(alpha: .4)),
                        ),
                        child: Icon(perk.$1, size: 17, color: SC.goldLight),
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: Text(perk.$2, style: T.ui(14, weight: 600))),
                    ],
                  ),
                ),
              const SizedBox(height: 10),
              GoogleButton(label: busy ? p.signingIn : p.continueGoogle, loading: busy, onTap: onSignIn),
              const SizedBox(height: 12),
              Text(p.signInNote, textAlign: TextAlign.center, style: T.ui(12, color: SC.mutedDark, height: 1.4)),
            ],
          ),
        ),
        const SizedBox(height: 22),
        // Le medaglie della collezione funzionano anche senza account.
        const MedalsStrip(),
        const SizedBox(height: 12),
        const TrophiesCard(),
        const SizedBox(height: 14),
        const _AboutRow(),
      ],
    );
  }
}

// ───────────────────────────── 2. scelta username ─────────────────────────────

class _ChooseUsername extends StatefulWidget {
  const _ChooseUsername({required this.onDone});
  final VoidCallback onDone;

  @override
  State<_ChooseUsername> createState() => _ChooseUsernameState();
}

class _ChooseUsernameState extends State<_ChooseUsername> {
  final _ctrl = TextEditingController();
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final scope = AppScope.of(context);
    final p = scope.lang.p;
    final name = _ctrl.text.trim();
    if (!usernameRe.hasMatch(name)) {
      setState(() => _error = p.error('invalid_username'));
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await scope.session.updateProfile(username: name);
      widget.onDone();
    } catch (e) {
      if (mounted) setState(() => _error = errorText(e, p));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final p = scope.lang.p;
    return Column(
      key: const ValueKey('username'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Glass(
          radius: 28,
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.alternate_email_rounded, color: SC.gold, size: 30),
              const SizedBox(height: 12),
              Text(p.chooseUsername, style: T.display(28)),
              const SizedBox(height: 8),
              Text(p.chooseUsernameText, style: T.ui(14, color: SC.muted, height: 1.4)),
              const SizedBox(height: 18),
              ScTextField(
                controller: _ctrl,
                label: p.username,
                prefix: Icons.alternate_email_rounded,
                maxLength: 20,
                errorText: _error,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _save(),
              ),
              const SizedBox(height: 6),
              Text(p.usernameRules, style: T.ui(12, color: SC.mutedDark)),
              const SizedBox(height: 18),
              ScButton(label: p.save, loading: _saving, onTap: _save),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Center(
          child: TextButton(
            onPressed: () => scope.session.signOut(),
            child: Text(p.signOut, style: T.ui(13, weight: 600, color: SC.muted)),
          ),
        ),
      ],
    );
  }
}

/// Stessa regola del backend: 3–20 caratteri, lettere, numeri, _ e .
final usernameRe = RegExp(r'^[a-zA-Z0-9_.]{3,20}$');

// ───────────────────────────── 3. collegato ─────────────────────────────

class _SignedIn extends StatelessWidget {
  const _SignedIn();

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    // Ascolta direttamente i dati: essendo un widget `const`, Flutter non lo
    // ricostruirebbe quando cambia il profilo o lo stato della sincronizzazione.
    return ListenableBuilder(
      listenable: Listenable.merge([scope.lang, scope.session, scope.collection, scope.sync.status]),
      builder: (context, _) => scope.session.profile?.username == null ? const SizedBox.shrink() : _build(context),
    );
  }

  Widget _build(BuildContext context) {
    final scope = AppScope.of(context);
    final p = scope.lang.p;
    final profile = scope.session.profile!;
    final col = scope.collection;
    final cat = scope.catalog;
    final setsDone = cat.sets.where((s) => col.ownedInSet(s.id) >= s.size).length;
    final platformLabel = switch (profile.platform) { 'ps' => 'PlayStation', 'xbox' => 'Xbox', _ => null };
    final subtitle = [if (platformLabel != null) platformLabel, if (profile.gamertag != null) profile.gamertag!].join(' · ');

    return Column(
      key: const ValueKey('in'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Testata
        Row(
          children: [
            Container(
              width: 72,
              height: 72,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: SC.bordeauxGradient,
                border: Border.all(color: SC.gold, width: 2),
                boxShadow: [BoxShadow(color: SC.bordeaux.withValues(alpha: .6), blurRadius: 24)],
              ),
              child: Text(profile.username!.substring(0, 1).toUpperCase(), style: T.display(34, color: SC.goldLight)),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(profile.username!, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.display(28)),
                  if (subtitle.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.ui(13, color: SC.muted)),
                  ],
                  const SizedBox(height: 6),
                  _SyncLine(p: p),
                ],
              ),
            ),
            Semantics(
              button: true,
              label: p.editProfile,
              child: GestureDetector(
                onTap: () => showEditProfileSheet(context),
                child: const Glass(radius: 14, width: 44, height: 44, child: Icon(Icons.edit_outlined, color: SC.white, size: 20)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),

        // Statistiche
        Glass(
          radius: 22,
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Row(
            children: [
              _Stat(value: '${col.ownedCount}', suffix: '/${cat.totalCards}', label: p.stashed),
              _divider(),
              _Stat(value: '$setsDone', suffix: '/${cat.sets.length}', label: p.setsDone),
              _divider(),
              _Stat(value: '${col.totalSpares}', label: p.sparesLabel),
            ],
          ),
        ),
        const SizedBox(height: 26),

        // Medaglie e trofei
        const MedalsStrip(),
        const SizedBox(height: 12),
        const TrophiesCard(),
        const SizedBox(height: 26),

        // Amici
        const _FriendsSection(),
        const SizedBox(height: 26),

        // Account
        Text(p.account.toUpperCase(), style: T.eyebrow()),
        const SizedBox(height: 10),
        const _AboutRow(),
        const SizedBox(height: 8),
        _Row(
          icon: Icons.logout_rounded,
          label: p.signOut,
          onTap: () async {
            final ok = await confirmSc(context,
                title: p.signOut, text: p.signOutText, confirm: p.signOut, cancel: p.cancel);
            if (ok) await scope.session.signOut();
          },
        ),
        const SizedBox(height: 8),
        _Row(
          icon: Icons.delete_outline_rounded,
          label: p.deleteAccount,
          danger: true,
          onTap: () async {
            final ok = await confirmSc(context,
                title: p.deleteTitle, text: p.deleteText, confirm: p.deleteConfirm, cancel: p.cancel, danger: true);
            if (!ok || !context.mounted) return;
            try {
              await scope.session.deleteAccount();
              if (context.mounted) toastSc(context, p.deleted);
            } catch (e) {
              if (context.mounted) toastSc(context, errorText(e, p));
            }
          },
        ),
      ],
    );
  }

  Widget _divider() => Container(width: 1, height: 34, color: Colors.white.withValues(alpha: .1));
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label, this.suffix});
  final String value;
  final String? suffix;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text.rich(TextSpan(children: [
            TextSpan(text: value, style: T.mono(20, color: SC.goldLight)),
            if (suffix != null) TextSpan(text: suffix, style: T.mono(12, color: SC.mutedDark, weight: 500)),
          ])),
          const SizedBox(height: 4),
          Text(label, style: T.ui(11.5, color: SC.muted)),
        ],
      ),
    );
  }
}

class _SyncLine extends StatelessWidget {
  const _SyncLine({required this.p});
  final P p;

  @override
  Widget build(BuildContext context) {
    final sync = AppScope.of(context).sync;
    final (IconData icon, String text, Color color) = switch (sync.status.value) {
      SyncStatus.synced => (Icons.cloud_done_outlined, p.synced, const Color(0xFF8FD19E)),
      SyncStatus.syncing => (Icons.sync_rounded, p.syncing, SC.muted),
      SyncStatus.pending => (Icons.cloud_off_outlined, p.syncPending, SC.gold),
      SyncStatus.off => (Icons.cloud_queue_rounded, p.syncing, SC.muted),
    };
    return GestureDetector(
      onTap: sync.status.value == SyncStatus.pending ? sync.retry : null,
      child: Row(
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Flexible(child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: T.ui(12, weight: 600, color: color))),
          if (sync.status.value == SyncStatus.pending) ...[
            const SizedBox(width: 8),
            Text(p.retry, style: T.ui(12, weight: 700, color: SC.white)),
          ],
        ],
      ),
    );
  }
}

// ───────────────────────────── amici ─────────────────────────────

class _FriendsSection extends StatelessWidget {
  const _FriendsSection();

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([scope.lang, scope.friends]),
      builder: (context, _) => _build(context),
    );
  }

  Widget _build(BuildContext context) {
    final scope = AppScope.of(context);
    final p = scope.lang.p;
    final f = scope.friends;
    final accepted = f.accepted, incoming = f.incoming, outgoing = f.outgoing;

    Future<void> run(Future<void> Function() action) async {
      try {
        await action();
      } catch (e) {
        if (context.mounted) toastSc(context, errorText(e, p));
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text('${p.friends.toUpperCase()}  ·  ${accepted.length}', style: T.eyebrow()),
            if (f.loading) ...[
              const SizedBox(width: 10),
              const SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 1.6, color: SC.gold)),
            ],
            const Spacer(),
            ScButton(
              label: p.addFriend,
              icon: Icons.person_add_alt_1_rounded,
              height: 38,
              expand: false,
              onTap: () => showAddFriendSheet(context),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (incoming.isNotEmpty) ...[
          Text(p.requests, style: T.ui(13, weight: 700, color: SC.gold)),
          const SizedBox(height: 8),
          for (final r in incoming)
            _FriendTile(
              friend: r,
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                _MiniButton(label: p.accept, primary: true, onTap: () => run(() => f.accept(r))),
                const SizedBox(width: 6),
                _MiniButton(label: p.decline, onTap: () => run(() => f.remove(r))),
              ]),
            ),
          const SizedBox(height: 10),
        ],
        if (accepted.isEmpty && !f.loading)
          Glass(
            radius: 18,
            padding: const EdgeInsets.all(16),
            child: Text(p.noFriends, style: T.ui(13.5, color: SC.muted, height: 1.4)),
          ),
        for (final fr in accepted)
          _FriendTile(
            friend: fr,
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              // Mostra i suoi spot sulla mappa (la Shell passa alla scheda Mappa).
              IconButton(
                tooltip: scope.lang.so.showOnMap,
                icon: const Icon(Icons.travel_explore_rounded, color: SC.friend),
                onPressed: () => f.showOnMap(fr),
              ),
              IconButton(
              tooltip: p.removeFriend,
              icon: const Icon(Icons.more_horiz_rounded, color: SC.muted),
              onPressed: () async {
                final ok = await confirmSc(context,
                    title: p.removeFriend,
                    text: p.removeFriendText.replaceAll('{name}', fr.username),
                    confirm: p.removeFriend,
                    cancel: p.cancel,
                    danger: true);
                if (ok) await run(() => f.remove(fr));
              },
            ),
            ]),
          ),
        if (outgoing.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(p.sent, style: T.ui(13, weight: 700, color: SC.muted)),
          const SizedBox(height: 8),
          for (final o in outgoing)
            _FriendTile(
              friend: o,
              dimmed: true,
              trailing: _MiniButton(label: p.cancelRequest, onTap: () => run(() => f.remove(o))),
            ),
        ],
      ],
    );
  }
}

class _FriendTile extends StatelessWidget {
  const _FriendTile({required this.friend, required this.trailing, this.dimmed = false});
  final Friend friend;
  final Widget trailing;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final platform = switch (friend.platform) { 'ps' => 'PlayStation', 'xbox' => 'Xbox', _ => null };
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Glass(
        radius: 18,
        padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: dimmed ? Colors.white.withValues(alpha: .06) : SC.bordeaux,
                border: Border.all(color: SC.gold.withValues(alpha: dimmed ? .25 : .7)),
              ),
              child: Text(friend.username.substring(0, 1).toUpperCase(),
                  style: T.display(18, color: dimmed ? SC.muted : SC.goldLight)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(friend.username,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: T.ui(15, weight: 700, color: dimmed ? SC.muted : SC.white)),
                  if (platform != null) Text(platform, style: T.ui(12, color: SC.mutedDark)),
                ],
              ),
            ),
            trailing,
          ],
        ),
      ),
    );
  }
}

class _MiniButton extends StatelessWidget {
  const _MiniButton({required this.label, required this.onTap, this.primary = false});
  final String label;
  final VoidCallback onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 34,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: primary ? SC.bordeauxGradient : null,
            color: primary ? null : Colors.white.withValues(alpha: .06),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: primary ? SC.gold.withValues(alpha: .5) : Colors.white.withValues(alpha: .12)),
          ),
          child: Text(label, style: T.ui(12.5, weight: 700)),
        ),
      ),
    );
  }
}

// ───────────────────────────── righe comuni ─────────────────────────────

class _AboutRow extends StatelessWidget {
  const _AboutRow();

  @override
  Widget build(BuildContext context) {
    final lang = AppScope.of(context).lang;
    return ListenableBuilder(
      listenable: lang,
      builder: (context, _) => _Row(
        icon: Icons.info_outline_rounded,
        label: lang.m.about,
        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AboutPage())),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.icon, required this.label, required this.onTap, this.danger = false});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final color = danger ? const Color(0xFFFF8A9A) : SC.white;
    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: onTap,
        child: Glass(
          radius: 18,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Row(
            children: [
              Icon(icon, color: danger ? color : SC.gold, size: 20),
              const SizedBox(width: 12),
              Expanded(child: Text(label, style: T.ui(14, weight: 600, color: color))),
              Icon(Icons.chevron_right_rounded, color: danger ? color : SC.muted),
            ],
          ),
        ),
      ),
    );
  }
}
