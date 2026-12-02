# Stash Club

Collect. Flex. Stash in. Unofficial companion tracker for the collectible cards of GTA VI.
Not affiliated with or endorsed by Rockstar Games or Take-Two Interactive.

## Setup (first time)

```bash
flutter create --org com.twofriends.lab --project-name stash_club --platforms android,ios stash_club
# copy over this folder's pubspec.yaml, analysis_options.yaml, lib/ and assets/
rm stash_club/test/widget_test.dart   # the generated test refers to the default counter app
cd stash_club
flutter pub get
flutter run
```

## Structure

- `lib/main.dart` – bootstrap: loads catalog, collection and language, starts the app
- `lib/app/` – theme (palette, fonts), EN/IT strings, AppScope (shared state)
- `lib/data/` – models, catalog loader (bundled JSON), collection store (on-device)
- `lib/ui/shell.dart` – tabs + floating glass navigation bar
- `lib/ui/showcase/` – showcase with shelves, set picker, card detail
- `lib/ui/widgets/` – glass panel, nav bar, collectible card, gold plaque
- `assets/data/catalog.json` – 18 sets, card names and colours from community guides (numbers provisional)
- `assets/fonts/` – Playfair Display, Inter, Barlow Condensed, JetBrains Mono (SIL Open Font License)
