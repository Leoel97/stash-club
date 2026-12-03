import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/app_scope.dart';
import '../../app/theme.dart';
import '../../data/friends.dart';
import '../widgets/sc_ui.dart';
import 'profile_screen.dart';

// ───────────────────────────── modifica profilo ─────────────────────────────

/// Pannello per cambiare username, piattaforma e gamertag.
Future<void> showEditProfileSheet(BuildContext context) {
  final p = AppScope.of(context).lang.p;
  return showScSheet<void>(context, title: p.editProfile, child: const _EditProfile());
}

class _EditProfile extends StatefulWidget {
  const _EditProfile();

  @override
  State<_EditProfile> createState() => _EditProfileState();
}

class _EditProfileState extends State<_EditProfile> {
  late final TextEditingController _username;
  late final TextEditingController _gamertag;
  String? _platform;
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final profile = AppScope.read(context).session.profile;
    _username = TextEditingController(text: profile?.username ?? '');
    _gamertag = TextEditingController(text: profile?.gamertag ?? '');
    _platform = profile?.platform;
  }

  @override
  void dispose() {
    _username.dispose();
    _gamertag.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final scope = AppScope.of(context);
    final p = scope.lang.p;
    final name = _username.text.trim();
    if (!usernameRe.hasMatch(name)) {
      setState(() => _error = p.error('invalid_username'));
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await scope.session.updateProfile(
        username: name,
        platform: _platform,
        clearPlatform: _platform == null,
        gamertag: _gamertag.text,
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) setState(() => _error = errorText(e, p));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AppScope.of(context).lang.p;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ScTextField(
            controller: _username,
            label: p.username,
            prefix: Icons.alternate_email_rounded,
            maxLength: 20,
            errorText: _error,
          ),
          const SizedBox(height: 6),
          Text(p.usernameRules, style: T.ui(12, color: SC.mutedDark)),
          const SizedBox(height: 18),
          Text(p.platform.toUpperCase(), style: T.eyebrow()),
          const SizedBox(height: 10),
          Row(
            children: [
              for (final (value, label) in [(null, p.none), ('ps', 'PlayStation'), ('xbox', 'Xbox')]) ...[
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: _platform == value,
                    child: GestureDetector(
                      onTap: () => setState(() => _platform = value),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        height: 44,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          color: _platform == value ? SC.white : Colors.white.withValues(alpha: .05),
                          border: Border.all(color: Colors.white.withValues(alpha: .12)),
                        ),
                        child: Text(label,
                            style: T.ui(13, weight: 700, color: _platform == value ? SC.bordeauxDark : SC.muted)),
                      ),
                    ),
                  ),
                ),
                if (value != 'xbox') const SizedBox(width: 8),
              ],
            ],
          ),
          const SizedBox(height: 18),
          ScTextField(controller: _gamertag, label: p.gamertag, hint: p.gamertagHint, prefix: Icons.sports_esports_outlined, maxLength: 32),
          const SizedBox(height: 22),
          ScButton(label: p.save, loading: _saving, onTap: _save),
        ],
      ),
    );
  }
}

// ───────────────────────────── aggiungi amico ─────────────────────────────

/// Pannello di ricerca giocatori per username, con "Aggiungi".
Future<void> showAddFriendSheet(BuildContext context) {
  final p = AppScope.of(context).lang.p;
  return showScSheet<void>(context, title: p.searchUsers, child: const _AddFriend());
}

class _AddFriend extends StatefulWidget {
  const _AddFriend();

  @override
  State<_AddFriend> createState() => _AddFriendState();
}

class _AddFriendState extends State<_AddFriend> {
  final _ctrl = TextEditingController();
  Timer? _debounce;
  List<UserHit> _hits = const [];
  bool _searching = false;
  String? _error;
  final _sent = <String>{};
  String _lastQuery = '';

  @override
  void dispose() {
    _debounce?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  void _onChanged(String q) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () => _search(q));
  }

  Future<void> _search(String q) async {
    final scope = AppScope.of(context);
    _lastQuery = q.trim();
    if (_lastQuery.length < 2) {
      setState(() {
        _hits = const [];
        _error = null;
      });
      return;
    }
    setState(() => _searching = true);
    try {
      final hits = await scope.friends.search(_lastQuery);
      if (!mounted || q.trim() != _lastQuery) return; // arrivata una ricerca più recente
      setState(() {
        _hits = hits;
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = errorText(e, scope.lang.p));
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  Future<void> _add(UserHit u) async {
    final scope = AppScope.of(context);
    final p = scope.lang.p;
    try {
      final friendsNow = await scope.friends.request(u.username);
      if (!mounted) return;
      setState(() => _sent.add(u.username));
      toastSc(context, friendsNow ? p.nowFriends : p.requestSent);
    } catch (e) {
      if (mounted) toastSc(context, errorText(e, p));
    }
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final p = scope.lang.p;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ScTextField(
          controller: _ctrl,
          hint: p.searchHint,
          prefix: Icons.search_rounded,
          autofocus: true,
          maxLength: 20,
          onChanged: _onChanged,
          textInputAction: TextInputAction.search,
          onSubmitted: _search,
        ),
        const SizedBox(height: 12),
        if (_searching) const LinearProgressIndicator(minHeight: 2, color: SC.gold, backgroundColor: Colors.transparent),
        if (_error != null)
          Padding(padding: const EdgeInsets.all(8), child: Text(_error!, style: T.ui(13, color: const Color(0xFFFF8A9A)))),
        if (!_searching && _error == null && _lastQuery.length >= 2 && _hits.isEmpty)
          Padding(padding: const EdgeInsets.all(12), child: Center(child: Text(p.noUsers, style: T.ui(13, color: SC.muted)))),
        Flexible(
          child: ListView.separated(
            shrinkWrap: true,
            itemCount: _hits.length,
            separatorBuilder: (_, __) => const SizedBox(height: 6),
            itemBuilder: (context, i) {
              final u = _hits[i];
              final known = _sent.contains(u.username) || scope.friends.isKnown(u.username);
              final platform = switch (u.platform) { 'ps' => 'PlayStation', 'xbox' => 'Xbox', _ => null };
              return Container(
                padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .04),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white.withValues(alpha: .07)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(shape: BoxShape.circle, color: SC.bordeaux, border: Border.all(color: SC.gold.withValues(alpha: .6))),
                      child: Text(u.username.substring(0, 1).toUpperCase(), style: T.display(16, color: SC.goldLight)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(u.username, style: T.ui(14.5, weight: 700)),
                          if (platform != null) Text(platform, style: T.ui(12, color: SC.mutedDark)),
                        ],
                      ),
                    ),
                    if (known)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Text(p.alreadyListed, style: T.ui(12, color: SC.muted)),
                      )
                    else
                      ScButton(label: p.add, icon: Icons.person_add_alt_1_rounded, height: 36, expand: false, onTap: () => _add(u)),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
