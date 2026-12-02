import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/models.dart';

enum AppLang { en, it }

/// Lingua corrente dell'app. I widget la ascoltano con ListenableBuilder,
/// così al cambio lingua tutta l'interfaccia si traduce subito.
class LangController extends ValueNotifier<AppLang> {
  LangController(super.value);

  static const _key = 'lang';

  static Future<LangController> load(SharedPreferences prefs) async {
    final saved = prefs.getString(_key);
    return LangController(saved == 'it' ? AppLang.it : AppLang.en);
  }

  Future<void> set(AppLang lang, SharedPreferences prefs) async {
    value = lang;
    await prefs.setString(_key, lang.name);
  }

  S get s => value == AppLang.it ? S.it : S.en;
  M get m => value == AppLang.it ? M.it : M.en;
}

/// Tutti i testi dell'interfaccia. I nomi di carte, serie e luoghi
/// NON si traducono: restano uguali a quelli del gioco.
class S {
  final String search, stashedOf, showcase, map, profile, close, all, missing, spares, gold;
  final String set, of, chooseAlbum, albums, sets, complete, undocumented, no, colourUnknown;
  final String flip, unstash, duplicates, sellSpares, spare, spares2, comingSoon, mapSoon, profileSoon;
  final String noResults, searchResults;
  final Map<CardColour, String> colours;

  const S({
    required this.search,
    required this.stashedOf,
    required this.showcase,
    required this.map,
    required this.profile,
    required this.close,
    required this.all,
    required this.missing,
    required this.spares,
    required this.gold,
    required this.set,
    required this.of,
    required this.chooseAlbum,
    required this.albums,
    required this.sets,
    required this.complete,
    required this.undocumented,
    required this.no,
    required this.colourUnknown,
    required this.flip,
    required this.unstash,
    required this.duplicates,
    required this.sellSpares,
    required this.spare,
    required this.spares2,
    required this.comingSoon,
    required this.mapSoon,
    required this.profileSoon,
    required this.noResults,
    required this.searchResults,
    required this.colours,
  });

  static const en = S(
    search: 'Search your collection',
    stashedOf: 'of {total} stashed',
    showcase: 'Showcase',
    map: 'Map',
    profile: 'Profile',
    close: 'Close',
    all: 'All',
    missing: 'Missing',
    spares: 'Spares',
    gold: 'Gold',
    set: 'Set',
    of: 'of',
    chooseAlbum: 'Choose album',
    albums: 'Albums',
    sets: 'sets',
    complete: 'Complete',
    undocumented: 'Undocumented',
    no: 'No.',
    colourUnknown: 'Colour unknown',
    flip: 'Flip card',
    unstash: 'Unstash',
    duplicates: 'Spares',
    sellSpares: 'Sell spares at any pawn shop',
    spare: 'spare',
    spares2: 'spares',
    comingSoon: 'Coming soon',
    mapSoon: 'The community map arrives in the next build.',
    profileSoon: 'Profiles, friends and trophies arrive with accounts.',
    noResults: 'No cards match your search',
    searchResults: 'Search results',
    colours: {
      CardColour.standard: 'Standard',
      CardColour.bronze: 'Bronze',
      CardColour.silver: 'Silver',
      CardColour.gold: 'Gold',
      CardColour.white: 'White',
      CardColour.pink: 'Pink',
      CardColour.dustyPink: 'Dusty pink',
      CardColour.red: 'Red',
      CardColour.deepRed: 'Deep red',
      CardColour.blue: 'Blue',
      CardColour.navyBlue: 'Navy blue',
      CardColour.purple: 'Purple',
      CardColour.green: 'Green',
      CardColour.yellow: 'Yellow',
      CardColour.orange: 'Orange',
      CardColour.unknown: 'Colour unknown',
    },
  );

  static const it = S(
    search: 'Cerca nella collezione',
    stashedOf: 'su {total} in collezione',
    showcase: 'Vetrina',
    map: 'Mappa',
    profile: 'Profilo',
    close: 'Chiudi',
    all: 'Tutte',
    missing: 'Mancanti',
    spares: 'Doppie',
    gold: 'Oro',
    set: 'Serie',
    of: 'di',
    chooseAlbum: 'Scegli album',
    albums: 'Album',
    sets: 'serie',
    complete: 'Completa',
    undocumented: 'Non documentata',
    no: 'N.',
    colourUnknown: 'Colore ignoto',
    flip: 'Gira la carta',
    unstash: 'Togli',
    duplicates: 'Doppie',
    sellSpares: 'Vendi le doppie a qualsiasi banco dei pegni',
    spare: 'doppia',
    spares2: 'doppie',
    comingSoon: 'In arrivo',
    mapSoon: 'La mappa della community arriva nella prossima versione.',
    profileSoon: 'Profili, amici e trofei arrivano con gli account.',
    noResults: 'Nessuna carta corrisponde alla ricerca',
    searchResults: 'Risultati',
    colours: {
      CardColour.standard: 'Standard',
      CardColour.bronze: 'Bronzo',
      CardColour.silver: 'Argento',
      CardColour.gold: 'Oro',
      CardColour.white: 'Bianco',
      CardColour.pink: 'Rosa',
      CardColour.dustyPink: 'Rosa antico',
      CardColour.red: 'Rosso',
      CardColour.deepRed: 'Rosso scuro',
      CardColour.blue: 'Blu',
      CardColour.navyBlue: 'Blu navy',
      CardColour.purple: 'Viola',
      CardColour.green: 'Verde',
      CardColour.yellow: 'Giallo',
      CardColour.orange: 'Arancione',
      CardColour.unknown: 'Colore ignoto',
    },
  );
}

/// Testi della Mappa e della pagina Info.
class M {
  final String searchMap, spotsShared, everything, missingForMe, verifiedFilter, community, verified, needsChecks;
  final String foundHere, found, share, reportWrong, translated, playerPhoto, confirmations, zoomIn, zoomOut, recentre;
  final String shareSpot, shareSpotSoon;
  final String about, version, disclaimerTitle, disclaimer, privacyTitle, privacy, licenses, madeWith, dataNote;

  const M({
    required this.searchMap, required this.spotsShared, required this.everything, required this.missingForMe,
    required this.verifiedFilter, required this.community, required this.verified, required this.needsChecks,
    required this.foundHere, required this.found, required this.share, required this.reportWrong, required this.translated,
    required this.playerPhoto, required this.confirmations, required this.zoomIn, required this.zoomOut, required this.recentre,
    required this.shareSpot, required this.shareSpotSoon,
    required this.about, required this.version, required this.disclaimerTitle, required this.disclaimer,
    required this.privacyTitle, required this.privacy, required this.licenses, required this.madeWith, required this.dataNote,
  });

  static const en = M(
    searchMap: 'Search the map',
    spotsShared: '{n} spots shared',
    everything: 'Everything',
    missingForMe: 'Missing for me',
    verifiedFilter: 'Verified',
    community: 'Community',
    verified: 'Verified',
    needsChecks: 'Needs checks',
    foundHere: 'I found it here',
    found: 'Found',
    share: 'Share',
    reportWrong: 'Report wrong spot',
    translated: '',
    playerPhoto: 'Player photo',
    confirmations: 'confirmations',
    zoomIn: 'Zoom in',
    zoomOut: 'Zoom out',
    recentre: 'Show full map',
    shareSpot: 'Share a spot',
    shareSpotSoon: 'Sharing spots arrives with accounts: you\'ll pick the card, place the pin and add up to 2 screenshots.',
    about: 'About Stash Club',
    version: 'Version',
    disclaimerTitle: 'Unofficial fan app',
    disclaimer: 'Stash Club is an unofficial fan-made companion. It is not affiliated with, endorsed or sponsored by Rockstar Games or Take-Two Interactive. Game names are used only to identify the cards. All card artwork in this app is original.',
    privacyTitle: 'Privacy',
    privacy: 'Your collection is stored only on this device. Stash Club has no account, no ads and no tracking in this version, and sends no personal data anywhere.',
    licenses: 'Open source licences',
    madeWith: 'Made with Flutter',
    dataNote: 'Card names and colours come from community guides and may change as the game is explored.',
  );

  static const it = M(
    searchMap: 'Cerca sulla mappa',
    spotsShared: '{n} posti segnalati',
    everything: 'Tutto',
    missingForMe: 'Mi mancano',
    verifiedFilter: 'Verificati',
    community: 'Community',
    verified: 'Verificato',
    needsChecks: 'Da verificare',
    foundHere: 'L\u2019ho trovata qui',
    found: 'Trovata',
    share: 'Condividi',
    reportWrong: 'Segnala posto errato',
    translated: 'Tradotto automaticamente dall\u2019inglese',
    playerPhoto: 'Foto giocatore',
    confirmations: 'conferme',
    zoomIn: 'Ingrandisci',
    zoomOut: 'Riduci',
    recentre: 'Mappa intera',
    shareSpot: 'Segnala uno spot',
    shareSpotSoon: 'La segnalazione degli spot arriva con gli account: sceglierai la carta, posizionerai il segnaposto e aggiungerai fino a 2 screenshot.',
    about: 'Info su Stash Club',
    version: 'Versione',
    disclaimerTitle: 'App non ufficiale',
    disclaimer: 'Stash Club è un\u2019app non ufficiale creata da fan. Non è affiliata, approvata o sponsorizzata da Rockstar Games o Take-Two Interactive. I nomi del gioco sono usati solo per identificare le carte. Tutte le illustrazioni delle carte sono originali.',
    privacyTitle: 'Privacy',
    privacy: 'La tua collezione è salvata solo su questo telefono. In questa versione Stash Club non ha account, pubblicità né tracciamento e non invia dati personali.',
    licenses: 'Licenze open source',
    madeWith: 'Realizzata con Flutter',
    dataNote: 'Nomi e colori delle carte provengono dalle guide della community e possono cambiare man mano che il gioco viene esplorato.',
  );
}
