import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

import '../../app/app_scope.dart';
import '../../app/theme.dart';
import '../../data/models.dart';
import '../../data/spots.dart';
import '../profile/profile_screen.dart' show errorText;
import '../widgets/collectible_card.dart';
import '../widgets/sc_ui.dart';
import 'state_map_painter.dart';

/// Esito della pubblicazione: lo spot creato, oppure quello già esistente
/// nello stesso punto ([duplicate] = true).
class NewSpotResult {
  const NewSpotResult(this.spot, {this.duplicate = false});
  final Spot spot;
  final bool duplicate;
}

/// Pannello "Nuovo spot" per il punto [pos] (coordinate base della mappa):
/// carta, zona, descrizione, fino a 2 screenshot, Pubblica.
Future<NewSpotResult?> showNewSpotSheet(BuildContext context, Offset pos) {
  final sp = AppScope.of(context).lang.sp;
  return showScSheet<NewSpotResult>(context, title: sp.newSpot, child: _NewSpotForm(pos: pos));
}

class _NewSpotForm extends StatefulWidget {
  const _NewSpotForm({required this.pos});
  final Offset pos;

  @override
  State<_NewSpotForm> createState() => _NewSpotFormState();
}

class _NewSpotFormState extends State<_NewSpotForm> {
  static const _maxPhotoBytes = 400 * 1024;

  final _text = TextEditingController();
  CardEntry? _card;
  final List<SpotPhoto> _photos = [];
  String? _error;
  bool _sending = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _pickCard() async {
    final sp = AppScope.of(context).lang.sp;
    final card = await showScSheet<CardEntry>(context, title: sp.chooseCard, child: const _CardPicker());
    if (card != null && mounted) setState(() => _card = card);
  }

  Future<void> _addPhoto() async {
    final sp = AppScope.of(context).lang.sp;
    final p = AppScope.of(context).lang.p;
    try {
      // Ridimensionata e compressa in JPEG dal selettore stesso:
      // uno screenshot 1280 px pesa di solito 150–300 KB.
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1280,
        maxHeight: 1280,
        imageQuality: 65,
        requestFullMetadata: false,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      final mime = _sniffMime(bytes);
      if (mime == null) {
        if (mounted) toastSc(context, p.error('invalid_photo_type'));
        return;
      }
      if (bytes.length > _maxPhotoBytes) {
        if (mounted) toastSc(context, sp.photoTooLarge);
        return;
      }
      if (mounted) setState(() => _photos.add(SpotPhoto(bytes, mime)));
    } catch (e) {
      if (mounted) toastSc(context, errorText(e, p));
    }
  }

  /// Riconosce il formato dai primi byte (non ci fidiamo dell'estensione).
  static String? _sniffMime(Uint8List b) {
    if (b.length > 3 && b[0] == 0xFF && b[1] == 0xD8 && b[2] == 0xFF) return 'image/jpeg';
    if (b.length > 8 && b[0] == 0x89 && b[1] == 0x50 && b[2] == 0x4E && b[3] == 0x47) return 'image/png';
    if (b.length > 12 &&
        String.fromCharCodes(b.sublist(0, 4)) == 'RIFF' &&
        String.fromCharCodes(b.sublist(8, 12)) == 'WEBP') {
      return 'image/webp';
    }
    return null;
  }

  Future<void> _publish() async {
    final scope = AppScope.of(context);
    final p = scope.lang.p;
    final text = _text.text.trim();
    if (_card == null) {
      setState(() => _error = p.error('invalid_card'));
      return;
    }
    if (text.length < 3 || text.length > 280) {
      setState(() => _error = p.error('invalid_text'));
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      // Lingua reale del testo (riconosciuta sul telefono); se non è
      // sicura si usa quella dell'app.
      final lang = await scope.translator.detect(text, fallback: scope.lang.value.name);
      final spot = await scope.spots.create(
        cardId: _card!.id,
        pos: widget.pos,
        text: text,
        lang: lang,
        area: StateMapPainter.regionAt(widget.pos),
        photos: _photos,
      );
      if (mounted) Navigator.pop(context, NewSpotResult(spot));
    } on DuplicateSpot catch (d) {
      if (mounted) Navigator.pop(context, NewSpotResult(d.existing, duplicate: true));
    } catch (e) {
      if (mounted) setState(() => _error = errorText(e, p));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final sp = scope.lang.sp;
    final card = _card;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Carta
          Text(sp.card.toUpperCase(), style: T.eyebrow()),
          const SizedBox(height: 8),
          Semantics(
            button: true,
            label: sp.chooseCard,
            child: GestureDetector(
              onTap: _pickCard,
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .05),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: card == null ? SC.gold.withValues(alpha: .5) : Colors.white.withValues(alpha: .12)),
                ),
                child: Row(
                  children: [
                    if (card != null)
                      CollectibleCard(card: card, set: scope.catalog.setById(card.setId), width: 38)
                    else
                      Container(
                        width: 38,
                        height: 38 / kCardRatio,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: SC.gold.withValues(alpha: .5)),
                        ),
                        child: const Icon(Icons.add_rounded, color: SC.gold, size: 20),
                      ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: card == null
                          ? Text(sp.chooseCard, style: T.ui(15, weight: 700, color: SC.gold))
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(card.name, style: T.ui(15, weight: 700)),
                                Text('${scope.catalog.setById(card.setId).name} · ${scope.lang.s.no} ${card.numberLabel}',
                                    style: T.ui(12, color: SC.muted)),
                              ],
                            ),
                    ),
                    const Icon(Icons.chevron_right_rounded, color: SC.muted),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Regione: calcolata dal segnaposto, non si scrive a mano.
          Row(
            children: [
              const Icon(Icons.place_outlined, color: SC.gold, size: 18),
              const SizedBox(width: 8),
              Text('${sp.area}: ', style: T.ui(13, color: SC.muted)),
              Text(StateMapPainter.regionAt(widget.pos), style: T.ui(13, weight: 700)),
            ],
          ),
          const SizedBox(height: 14),

          // Descrizione
          ScTextField(controller: _text, label: sp.description, hint: sp.descriptionHint, maxLength: 280, maxLines: 4),
          const SizedBox(height: 16),

          // Screenshot
          Text(sp.photos.toUpperCase(), style: T.eyebrow()),
          const SizedBox(height: 8),
          Row(
            children: [
              for (var i = 0; i < 2; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: i < _photos.length
                      ? _PhotoThumb(bytes: _photos[i].bytes, onRemove: () => setState(() => _photos.removeAt(i)))
                      : i == _photos.length
                          ? _AddPhoto(label: sp.addPhoto, onTap: _addPhoto)
                          : const SizedBox(height: 84),
                ),
              ],
            ],
          ),

          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: T.ui(13, weight: 600, color: const Color(0xFFFF8A9A))),
          ],
          const SizedBox(height: 18),
          ScButton(label: sp.publish, icon: Icons.add_location_alt_rounded, loading: _sending, onTap: _publish),
        ],
      ),
    );
  }
}

class _PhotoThumb extends StatelessWidget {
  const _PhotoThumb({required this.bytes, required this.onRemove});
  final Uint8List bytes;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 84,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipRRect(borderRadius: BorderRadius.circular(14), child: Image.memory(bytes, fit: BoxFit.cover)),
          Positioned(
            top: 6,
            right: 6,
            child: GestureDetector(
              onTap: onRemove,
              child: Container(
                width: 26,
                height: 26,
                decoration: const BoxDecoration(color: Color(0xCC000000), shape: BoxShape.circle),
                child: const Icon(Icons.close_rounded, size: 16, color: SC.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AddPhoto extends StatelessWidget {
  const _AddPhoto({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 84,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .04),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white.withValues(alpha: .14)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.add_photo_alternate_outlined, color: SC.gold, size: 22),
              const SizedBox(height: 4),
              Text(label, style: T.ui(12, weight: 600, color: SC.muted)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Elenco delle carte documentate, con ricerca per nome della carta o della serie.
class _CardPicker extends StatefulWidget {
  const _CardPicker();

  @override
  State<_CardPicker> createState() => _CardPickerState();
}

class _CardPickerState extends State<_CardPicker> {
  final _q = TextEditingController();

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final cat = scope.catalog;
    final sp = scope.lang.sp;
    final cards = _q.text.trim().isEmpty ? [for (final s in cat.sets) ...s.cards] : cat.search(_q.text);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ScTextField(
          controller: _q,
          hint: sp.searchCards,
          prefix: Icons.search_rounded,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 10),
        Flexible(
          child: ListView.separated(
            shrinkWrap: true,
            itemCount: cards.length,
            separatorBuilder: (_, __) => const SizedBox(height: 6),
            itemBuilder: (context, i) {
              final c = cards[i];
              final set = cat.setById(c.setId);
              return GestureDetector(
                onTap: () => Navigator.pop(context, c),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(8, 6, 12, 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .04),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white.withValues(alpha: .07)),
                  ),
                  child: Row(
                    children: [
                      CollectibleCard(card: c, set: set, width: 30),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(c.name, style: T.ui(14, weight: 700)),
                            Text('${set.name} · ${scope.lang.s.no} ${c.numberLabel}', style: T.ui(11.5, color: SC.muted)),
                          ],
                        ),
                      ),
                      if (scope.collection.owns(c.id)) const Icon(Icons.check_circle_rounded, color: SC.gold, size: 18),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
