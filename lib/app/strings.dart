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
  P get p => value == AppLang.it ? P.it : P.en;
  SP get sp => value == AppLang.it ? SP.it : SP.en;
  UX get ux => value == AppLang.it ? UX.it : UX.en;
  SO get so => value == AppLang.it ? SO.it : SO.en;
  MD get md => value == AppLang.it ? MD.it : MD.en;
  TR get tr => value == AppLang.it ? TR.it : TR.en;
  CR get cr => value == AppLang.it ? CR.it : CR.en;
  SH get sh => value == AppLang.it ? SH.it : SH.en;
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
      CardColour.brightOrange: 'Bright orange',
      CardColour.teal: 'Teal',
      CardColour.maroon: 'Maroon',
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
      CardColour.brightOrange: 'Arancione acceso',
      CardColour.teal: 'Verde acqua',
      CardColour.maroon: 'Bordeaux',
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
    foundHere: 'Confirm spot',
    found: 'Confirmed',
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
    privacy: 'Without an account, your collection is stored only on this device. If you sign in with Google, your profile, collection, friends and shared spots are stored on our server to sync them. Your email is never shown to other players. No ads, no tracking. You can delete your account at any time from the Profile.',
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
    foundHere: 'Confermo lo spot',
    found: 'Confermato',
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
    privacy: 'Senza account la collezione è salvata solo su questo telefono. Se accedi con Google, profilo, collezione, amici e spot condivisi vengono salvati sul nostro server per sincronizzarli. La tua email non è mai visibile agli altri giocatori. Niente pubblicità né tracciamento. Puoi eliminare l\u2019account quando vuoi dal Profilo.',
    licenses: 'Licenze open source',
    madeWith: 'Realizzata con Flutter',
    dataNote: 'Nomi e colori delle carte provengono dalle guide della community e possono cambiare man mano che il gioco viene esplorato.',
  );
}

/// Testi del Profilo, dell'account e degli amici.
class P {
  final String signInTitle, signInText, continueGoogle, signingIn, signInNote;
  final String perkSync, perkFriends, perkSpots;
  final String chooseUsername, chooseUsernameText, username, usernameRules, save, cancel;
  final String editProfile, platform, none, gamertag, gamertagHint;
  final String stashed, setsDone, sparesLabel;
  final String friends, addFriend, searchUsers, searchHint, requests, sent, accept, decline, cancelRequest;
  final String removeFriend, removeFriendText, noFriends, requestSent, nowFriends, alreadyListed, noUsers, add;
  final String account, signOut, signOutText, deleteAccount, deleteTitle, deleteText, deleteConfirm, deleted;
  final String synced, syncing, syncPending, retry, privacyPolicy;
  final Map<String, String> errors;

  const P({
    required this.signInTitle, required this.signInText, required this.continueGoogle, required this.signingIn,
    required this.signInNote, required this.perkSync, required this.perkFriends, required this.perkSpots,
    required this.chooseUsername, required this.chooseUsernameText, required this.username, required this.usernameRules,
    required this.save, required this.cancel, required this.editProfile, required this.platform, required this.none,
    required this.gamertag, required this.gamertagHint, required this.stashed, required this.setsDone,
    required this.sparesLabel, required this.friends, required this.addFriend, required this.searchUsers,
    required this.searchHint, required this.requests, required this.sent, required this.accept, required this.decline,
    required this.cancelRequest, required this.removeFriend, required this.removeFriendText, required this.noFriends,
    required this.requestSent, required this.nowFriends, required this.alreadyListed, required this.noUsers,
    required this.add, required this.account, required this.signOut, required this.signOutText,
    required this.deleteAccount, required this.deleteTitle, required this.deleteText, required this.deleteConfirm,
    required this.deleted, required this.synced, required this.syncing, required this.syncPending, required this.retry,
    required this.privacyPolicy, required this.errors,
  });

  /// Messaggio leggibile per un codice d'errore del backend o della rete.
  String error(String code) => errors[code] ?? errors['generic']!;

  static const en = P(
    signInTitle: 'Join the club',
    signInText: 'An account is optional. Sign in to unlock:',
    continueGoogle: 'Continue with Google',
    signingIn: 'Signing in…',
    signInNote: 'Without an account your collection stays only on this phone.',
    perkSync: 'Back up and sync your collection',
    perkFriends: 'Add friends and see their progress',
    perkSpots: 'Share card spots on the map',
    chooseUsername: 'Choose your username',
    chooseUsernameText: 'This is how friends find you. You can change it later.',
    username: 'Username',
    usernameRules: '3–20 characters: letters, numbers, _ and .',
    save: 'Save',
    cancel: 'Cancel',
    editProfile: 'Edit profile',
    platform: 'Platform',
    none: 'None',
    gamertag: 'Gamertag',
    gamertagHint: 'Your PSN ID or Xbox gamertag (optional)',
    stashed: 'Stashed',
    setsDone: 'Sets done',
    sparesLabel: 'Spares',
    friends: 'Friends',
    addFriend: 'Add friend',
    searchUsers: 'Find a player',
    searchHint: 'Search by username',
    requests: 'Requests',
    sent: 'Sent',
    accept: 'Accept',
    decline: 'Decline',
    cancelRequest: 'Cancel',
    removeFriend: 'Remove friend',
    removeFriendText: 'Remove {name} from your friends?',
    noFriends: 'No friends yet. Add someone by username.',
    requestSent: 'Friend request sent',
    nowFriends: 'You are now friends',
    alreadyListed: 'Already in your list',
    noUsers: 'No players found',
    add: 'Add',
    account: 'Account',
    signOut: 'Sign out',
    signOutText: 'Your collection stays on this phone.',
    deleteAccount: 'Delete account',
    deleteTitle: 'Delete your account?',
    deleteText: 'Your profile, synced collection, trophies, friends and shared spots will be erased from our server forever. The collection on this phone stays.',
    deleteConfirm: 'Delete forever',
    deleted: 'Account deleted',
    synced: 'Collection synced',
    syncing: 'Syncing…',
    syncPending: 'Will sync when you’re online',
    retry: 'Retry',
    privacyPolicy: 'Privacy policy',
    errors: {
      'generic': 'Something went wrong. Please try again.',
      'network': 'No connection. Check your internet and try again.',
      'timeout': 'The server is taking too long. Try again.',
      'username_taken': 'This username is already taken.',
      'invalid_username': 'Use 3–20 letters, numbers, _ or .',
      'invalid_gamertag': 'Gamertag is too long.',
      'user_not_found': 'Player not found.',
      'cannot_add_yourself': 'That’s you!',
      'request_not_found': 'This request no longer exists.',
      'unauthorized': 'Your session expired. Please sign in again.',
      'google_no_token': 'Google didn’t return a sign-in token. Try again.',
      'google_clientConfigurationError': 'Google sign-in is not configured for this build.',
      'google_providerConfigurationError': 'Google sign-in is not available on this device.',
      'google_interrupted': 'Sign-in was interrupted. Try again.',
      'google_uiUnavailable': 'Sign-in couldn’t open. Try again.',
      'bad_audience': 'Sign-in rejected: app and server configuration don’t match.',
      'invalid_text': 'The description must be 3–280 characters.',
      'invalid_card': 'Choose a card.',
      'invalid_position': 'Move the pin onto the map.',
      'photo_too_large': 'A screenshot is too large (max 400 KB).',
      'invalid_photo_type': 'Use JPG, PNG or WebP screenshots.',
      'daily_limit': 'You reached today\u2019s limit of 20 spots.',
      'username_required': 'Choose a username in the Profile first.',
      'cannot_report_own_spot': 'You can\u2019t report your own spot.',
      'spot_not_found': 'This spot no longer exists.',
    },
  );

  static const it = P(
    signInTitle: 'Entra nel club',
    signInText: 'L’account è facoltativo. Accedi per avere:',
    continueGoogle: 'Continua con Google',
    signingIn: 'Accesso in corso…',
    signInNote: 'Senza account la tua collezione resta solo su questo telefono.',
    perkSync: 'Backup e sincronizzazione della collezione',
    perkFriends: 'Amici e i loro progressi',
    perkSpots: 'Condividere gli spot delle carte sulla mappa',
    chooseUsername: 'Scegli il tuo username',
    chooseUsernameText: 'È il nome con cui ti trovano gli amici. Potrai cambiarlo.',
    username: 'Username',
    usernameRules: '3–20 caratteri: lettere, numeri, _ e .',
    save: 'Salva',
    cancel: 'Annulla',
    editProfile: 'Modifica profilo',
    platform: 'Piattaforma',
    none: 'Nessuna',
    gamertag: 'Gamertag',
    gamertagHint: 'ID PSN o gamertag Xbox (facoltativo)',
    stashed: 'In collezione',
    setsDone: 'Serie complete',
    sparesLabel: 'Doppie',
    friends: 'Amici',
    addFriend: 'Aggiungi amico',
    searchUsers: 'Trova un giocatore',
    searchHint: 'Cerca per username',
    requests: 'Richieste',
    sent: 'Inviate',
    accept: 'Accetta',
    decline: 'Rifiuta',
    cancelRequest: 'Annulla',
    removeFriend: 'Rimuovi amico',
    removeFriendText: 'Rimuovere {name} dagli amici?',
    noFriends: 'Ancora nessun amico. Aggiungine uno con il suo username.',
    requestSent: 'Richiesta d’amicizia inviata',
    nowFriends: 'Ora siete amici',
    alreadyListed: 'È già nella tua lista',
    noUsers: 'Nessun giocatore trovato',
    add: 'Aggiungi',
    account: 'Account',
    signOut: 'Esci',
    signOutText: 'La collezione resta su questo telefono.',
    deleteAccount: 'Elimina account',
    deleteTitle: 'Eliminare l’account?',
    deleteText: 'Profilo, collezione sincronizzata, trofei, amici e spot condivisi verranno cancellati per sempre dal nostro server. La collezione su questo telefono resta.',
    deleteConfirm: 'Elimina per sempre',
    deleted: 'Account eliminato',
    synced: 'Collezione sincronizzata',
    syncing: 'Sincronizzazione…',
    syncPending: 'Si sincronizzerà appena sarai online',
    retry: 'Riprova',
    privacyPolicy: 'Informativa privacy',
    errors: {
      'generic': 'Qualcosa è andato storto. Riprova.',
      'network': 'Nessuna connessione. Controlla internet e riprova.',
      'timeout': 'Il server ci mette troppo. Riprova.',
      'username_taken': 'Questo username è già preso.',
      'invalid_username': 'Usa 3–20 lettere, numeri, _ o .',
      'invalid_gamertag': 'Gamertag troppo lungo.',
      'user_not_found': 'Giocatore non trovato.',
      'cannot_add_yourself': 'Sei tu!',
      'request_not_found': 'Questa richiesta non esiste più.',
      'unauthorized': 'Sessione scaduta. Accedi di nuovo.',
      'google_no_token': 'Google non ha restituito il token di accesso. Riprova.',
      'google_clientConfigurationError': 'L’accesso con Google non è configurato per questa build.',
      'google_providerConfigurationError': 'L’accesso con Google non è disponibile su questo dispositivo.',
      'google_interrupted': 'Accesso interrotto. Riprova.',
      'google_uiUnavailable': 'Impossibile aprire l’accesso. Riprova.',
      'bad_audience': 'Accesso rifiutato: configurazione di app e server non coincide.',
      'invalid_text': 'La descrizione deve avere da 3 a 280 caratteri.',
      'invalid_card': 'Scegli una carta.',
      'invalid_position': 'Porta il segnaposto sulla mappa.',
      'photo_too_large': 'Uno screenshot è troppo grande (max 400 KB).',
      'invalid_photo_type': 'Usa screenshot JPG, PNG o WebP.',
      'daily_limit': 'Hai raggiunto il limite di 20 spot al giorno.',
      'username_required': 'Prima scegli uno username nel Profilo.',
      'cannot_report_own_spot': 'Non puoi segnalare un tuo spot.',
      'spot_not_found': 'Questo spot non esiste più.',
    },
  );
}

/// Testi degli spot sulla mappa (pubblicazione, conferma, segnalazione).
class SP {
  final String placeTitle, placeHint, next, newSpot, card, chooseCard, searchCards, area, areaHint;
  final String description, descriptionHint, photos, addPhoto, publish, published, duplicate;
  final String signInToShare, signInToConfirm, signInToReport, reportTitle, reportText, reportConfirm, reported;
  final String deleteSpot, deleteSpotText, spotDeleted, writtenInEn, writtenInIt, outsideMap;
  final String noSpotsYet, loadError, photoTooLarge, yours;

  const SP({
    required this.placeTitle, required this.placeHint, required this.next, required this.newSpot, required this.card,
    required this.chooseCard, required this.searchCards, required this.area, required this.areaHint,
    required this.description, required this.descriptionHint, required this.photos, required this.addPhoto,
    required this.publish, required this.published, required this.duplicate, required this.signInToShare,
    required this.signInToConfirm, required this.signInToReport, required this.reportTitle, required this.reportText, required this.reportConfirm,
    required this.reported, required this.deleteSpot, required this.deleteSpotText, required this.spotDeleted,
    required this.writtenInEn, required this.writtenInIt, required this.outsideMap, required this.noSpotsYet,
    required this.loadError, required this.photoTooLarge, required this.yours,
  });

  static const en = SP(
    placeTitle: 'Place the pin',
    placeHint: 'Move the map until the pin sits exactly on the card spot.',
    next: 'Next',
    newSpot: 'New spot',
    card: 'Card',
    chooseCard: 'Choose the card',
    searchCards: 'Search by card or set name',
    area: 'Region',
    areaHint: 'e.g. Vice Beach',
    description: 'Where exactly is it?',
    descriptionHint: 'Describe how to find it (3–280 characters)',
    photos: 'Game screenshots (up to 2)',
    addPhoto: 'Add',
    publish: 'Publish spot',
    published: 'Spot published. Thanks for sharing!',
    duplicate: 'This card is already shared right here: tap "Confirm spot" instead.',
    signInToShare: 'Sign in from the Profile to share spots.',
    signInToConfirm: 'Sign in from the Profile to confirm spots.',
    signInToReport: 'Sign in from the Profile to report spots.',
    reportTitle: 'Report this spot?',
    reportText: 'Report it if the card isn’t there or the spot is wrong. After 3 reports it’s hidden from the map.',
    reportConfirm: 'Report',
    reported: 'Thanks, spot reported',
    deleteSpot: 'Delete spot',
    deleteSpotText: 'Remove your spot and its screenshots from the map?',
    spotDeleted: 'Spot deleted',
    writtenInEn: 'Written in English',
    writtenInIt: 'Written in Italian',
    outsideMap: 'Move the pin onto the map',
    noSpotsYet: 'No spots yet: be the first to share one!',
    loadError: 'Couldn’t load the spots. Pull the map to retry.',
    photoTooLarge: 'This screenshot is too large. Choose another one.',
    yours: 'Yours',
  );

  static const it = SP(
    placeTitle: 'Posiziona il segnaposto',
    placeHint: 'Sposta la mappa finché il segnaposto è esattamente sul punto della carta.',
    next: 'Avanti',
    newSpot: 'Nuovo spot',
    card: 'Carta',
    chooseCard: 'Scegli la carta',
    searchCards: 'Cerca per nome della carta o della serie',
    area: 'Regione',
    areaHint: 'es. Vice Beach',
    description: 'Dove si trova esattamente?',
    descriptionHint: 'Descrivi come trovarla (3–280 caratteri)',
    photos: 'Screenshot del gioco (massimo 2)',
    addPhoto: 'Aggiungi',
    publish: 'Pubblica spot',
    published: 'Spot pubblicato. Grazie per averlo condiviso!',
    duplicate: 'Questa carta è già segnalata proprio qui: usa "Confermo lo spot".',
    signInToShare: 'Accedi dal Profilo per segnalare gli spot.',
    signInToConfirm: 'Accedi dal Profilo per confermare gli spot.',
    signInToReport: 'Accedi dal Profilo per segnalare gli spot.',
    reportTitle: 'Segnalare questo spot?',
    reportText: 'Segnalalo se la carta non c’è o il punto è sbagliato. Con 3 segnalazioni viene nascosto dalla mappa.',
    reportConfirm: 'Segnala',
    reported: 'Grazie, spot segnalato',
    deleteSpot: 'Elimina spot',
    deleteSpotText: 'Rimuovere il tuo spot e i suoi screenshot dalla mappa?',
    spotDeleted: 'Spot eliminato',
    writtenInEn: 'Scritto in inglese',
    writtenInIt: 'Scritto in italiano',
    outsideMap: 'Porta il segnaposto sulla mappa',
    noSpotsYet: 'Ancora nessuno spot: condividi il primo!',
    loadError: 'Impossibile caricare gli spot. Riprova tra poco.',
    photoTooLarge: 'Questo screenshot è troppo grande. Scegline un altro.',
    yours: 'Tuo',
  );
}

/// Testi di aggiornamenti e traduzione (blocco 0.5.0).
class UX {
  final String updateTitle, updateText, updateDownload, updateLater, updateCheck, updateLatest, updateError, updateHowTo;
  final String translate, showOriginal, translating, translatedFrom, writtenIn, modelTitle, modelText, modelDownload, modelDownloading, translateError;

  const UX({
    required this.updateTitle, required this.updateText, required this.updateDownload, required this.updateLater,
    required this.updateCheck, required this.updateLatest, required this.updateError, required this.updateHowTo,
    required this.translate, required this.showOriginal, required this.translating, required this.translatedFrom, required this.writtenIn,
    required this.modelTitle, required this.modelText, required this.modelDownload, required this.modelDownloading,
    required this.translateError,
  });

  static const en = UX(
    updateTitle: 'Update available',
    updateText: 'Stash Club {v} is out. Download the new APK and install it over this one: your collection stays.',
    updateDownload: 'Download',
    updateLater: 'Later',
    updateCheck: 'Check for updates',
    updateLatest: 'You have the latest version',
    updateError: 'Couldn’t check for updates. Try again later.',
    updateHowTo: 'Open the downloaded file to install it.',
    translate: 'Translate',
    showOriginal: 'Show original',
    translating: 'Translating…',
    translatedFrom: 'Translated on your phone · original: {lang}',
    writtenIn: 'Written in {lang}',
    modelTitle: 'Offline translation',
    modelText: 'To translate this spot on your phone, Stash Club needs to download once: {langs} (about 30 MB each). Use Wi-Fi if you can. No text ever leaves your phone.',
    modelDownload: 'Download',
    modelDownloading: 'Downloading language pack…',
    translateError: 'Translation failed. Check your connection and try again.',
  );

  static const it = UX(
    updateTitle: 'Aggiornamento disponibile',
    updateText: 'È uscito Stash Club {v}. Scarica il nuovo APK e installalo sopra questo: la collezione resta.',
    updateDownload: 'Scarica',
    updateLater: 'Più tardi',
    updateCheck: 'Controlla aggiornamenti',
    updateLatest: 'Hai già l’ultima versione',
    updateError: 'Impossibile controllare gli aggiornamenti. Riprova più tardi.',
    updateHowTo: 'Apri il file scaricato per installarlo.',
    translate: 'Traduci',
    showOriginal: 'Mostra originale',
    translating: 'Traduzione…',
    translatedFrom: 'Tradotto sul telefono · originale: {lang}',
    writtenIn: 'Scritto in {lang}',
    modelTitle: 'Traduzione offline',
    modelText: 'Per tradurre questo spot sul telefono, Stash Club deve scaricare una volta: {langs} (circa 30 MB ciascuno). Usa il Wi-Fi se puoi. Nessun testo esce dal tuo telefono.',
    modelDownload: 'Scarica',
    modelDownloading: 'Download del pacchetto lingua…',
    translateError: 'Traduzione non riuscita. Controlla la connessione e riprova.',
  );
}

/// Testi degli spot degli amici sulla mappa (blocco 0.6.0).
class SO {
  final String friendsFilter, friendTag, showOnMap, friendNoSpots, showEveryone;

  const SO({
    required this.friendsFilter, required this.friendTag, required this.showOnMap,
    required this.friendNoSpots, required this.showEveryone,
  });

  static const en = SO(
    friendsFilter: 'Friends',
    friendTag: 'friend',
    showOnMap: 'Show spots on the map',
    friendNoSpots: '{name} hasn’t shared any spots yet.',
    showEveryone: 'Show everyone',
  );

  static const it = SO(
    friendsFilter: 'Amici',
    friendTag: 'amico',
    showOnMap: 'Vedi gli spot sulla mappa',
    friendNoSpots: '{name} non ha ancora segnalato spot.',
    showEveryone: 'Mostra tutti',
  );
}

/// Testi delle medaglie (blocco 0.6.0). [names], [shorts] e [rules] sono
/// per id della medaglia; nei testi {all} = soglia massima.
class MD {
  final String title, seeAll, unlocked, levelUp, great, next, maxed, signInHint, autoHint, levels, locked;
  final String groupCollection, groupCommunity, groupSpecial;
  final Map<String, String> tiers, names, shorts, rules;

  const MD({
    required this.title, required this.seeAll, required this.unlocked, required this.levelUp, required this.great,
    required this.next, required this.maxed, required this.signInHint, required this.autoHint, required this.levels,
    required this.locked, required this.groupCollection, required this.groupCommunity, required this.groupSpecial,
    required this.tiers, required this.names, required this.shorts, required this.rules,
  });

  static const en = MD(
    title: 'Medals',
    seeAll: 'See all',
    unlocked: 'Medal unlocked!',
    levelUp: 'Medal upgraded!',
    great: 'Awesome',
    next: 'Next level: {n}',
    maxed: 'Top level reached',
    signInHint: 'Sign in to unlock the community medals.',
    autoHint: 'Medals unlock by themselves as you use Stash Club. Tilt your phone to make them shine.',
    levels: 'Levels',
    locked: 'Locked',
    groupCollection: 'Collection',
    groupCommunity: 'Community',
    groupSpecial: 'Special',
    tiers: {'bronze': 'Bronze', 'silver': 'Silver', 'gold': 'Gold', 'plat': 'Platinum'},
    names: {
      'first': 'First Loot', 'collector': 'Collector', 'set': 'Full Set', 'goldrush': 'Gold Fever',
      'rainbow': 'Rainbow', 'city': 'Keys to the City', 'mapper': 'Cartographer', 'hawk': 'Hawk Eye',
      'witness': 'Witness', 'crew': 'Crew', 'founder': 'Founder', 'legend': 'Legend',
    },
    shorts: {
      'first': 'Your first card', 'collector': 'Cards found', 'set': 'Sets completed', 'goldrush': 'Gold cards found',
      'rainbow': 'One card of every colour', 'city': 'Cities completed', 'mapper': 'Spots shared',
      'hawk': 'Your verified spots', 'witness': 'Spots confirmed', 'crew': 'Friends', 'founder': 'Joined during the beta',
      'legend': 'Every medal maxed out',
    },
    rules: {
      'first': 'Mark your first card as found in the showcase.',
      'collector': 'Find more and more cards from the catalogue. The medal changes metal at every level.',
      'set': 'Complete every card of a set.',
      'goldrush': 'Find the gold-framed cards, the rarest ones.',
      'rainbow': 'Own at least one card of every frame colour.',
      'city': 'Complete every set of Vice City, Liberty City or Los Santos.',
      'mapper': 'Share spots on the map to help others find the cards.',
      'hawk': 'A spot is verified when at least 3 other players tap "Confirm spot".',
      'witness': 'Confirm other players\u2019 spots when you find the card where they say.',
      'crew': 'Add friends from your Profile.',
      'founder': 'You created your account while Stash Club was still in beta. It can\u2019t be earned later.',
      'legend': 'Bring every other medal to its top level.',
    },
  );

  static const it = MD(
    title: 'Medaglie',
    seeAll: 'Vedi tutte',
    unlocked: 'Medaglia sbloccata!',
    levelUp: 'Medaglia potenziata!',
    great: 'Fantastico',
    next: 'Prossimo livello: {n}',
    maxed: 'Livello massimo raggiunto',
    signInHint: 'Accedi per sbloccare le medaglie della community.',
    autoHint: 'Le medaglie si sbloccano da sole mentre usi Stash Club. Inclina il telefono per farle brillare.',
    levels: 'Livelli',
    locked: 'Bloccata',
    groupCollection: 'Collezione',
    groupCommunity: 'Community',
    groupSpecial: 'Speciali',
    tiers: {'bronze': 'Bronzo', 'silver': 'Argento', 'gold': 'Oro', 'plat': 'Platino'},
    names: {
      'first': 'Primo bottino', 'collector': 'Collezionista', 'set': 'Serie completa', 'goldrush': 'Febbre dell\u2019oro',
      'rainbow': 'Arcobaleno', 'city': 'Chiavi della città', 'mapper': 'Cartografo', 'hawk': 'Occhio di falco',
      'witness': 'Testimone', 'crew': 'Crew', 'founder': 'Fondatore', 'legend': 'Leggenda',
    },
    shorts: {
      'first': 'La tua prima carta', 'collector': 'Carte trovate', 'set': 'Serie completate', 'goldrush': 'Carte oro trovate',
      'rainbow': 'Una carta per ogni colore', 'city': 'Città completate', 'mapper': 'Spot pubblicati',
      'hawk': 'Tuoi spot verificati', 'witness': 'Spot confermati', 'crew': 'Amici', 'founder': 'Iscritto durante la beta',
      'legend': 'Tutte le medaglie al massimo',
    },
    rules: {
      'first': 'Segna la tua prima carta come trovata nella vetrina.',
      'collector': 'Trova sempre più carte del catalogo. La medaglia cambia metallo a ogni livello.',
      'set': 'Completa tutte le carte di una serie.',
      'goldrush': 'Trova le carte con cornice oro, le più rare.',
      'rainbow': 'Possiedi almeno una carta di ogni colore di cornice.',
      'city': 'Completa tutte le serie di Vice City, Liberty City o Los Santos.',
      'mapper': 'Pubblica spot sulla mappa per aiutare gli altri a trovare le carte.',
      'hawk': 'Uno spot è verificato quando almeno 3 altri giocatori premono \u201cConfermo lo spot\u201d.',
      'witness': 'Conferma gli spot degli altri quando trovi la carta nel punto indicato.',
      'crew': 'Aggiungi amici dal Profilo.',
      'founder': 'Hai creato l\u2019account quando Stash Club era ancora in beta. Non si potrà più ottenere.',
      'legend': 'Porta tutte le altre medaglie al loro livello più alto.',
    },
  );
}

/// Testi dei trofei di sistema (blocco 0.6.0).
class TR {
  final String title, subtitle, all, todo, done, showSpoilers, secretName, secretText, platinumAuto, platinumGot;
  final String goal, gamerscore, open, localOnly;
  final Map<String, String> grades;

  const TR({
    required this.title, required this.subtitle, required this.all, required this.todo, required this.done,
    required this.showSpoilers, required this.secretName, required this.secretText, required this.platinumAuto,
    required this.platinumGot, required this.goal, required this.gamerscore, required this.open, required this.localOnly,
    required this.grades,
  });

  static const en = TR(
    title: 'Trophies',
    subtitle: 'Tick the PlayStation trophies and Xbox achievements you’ve earned in the game.',
    all: 'All',
    todo: 'To do',
    done: 'Earned',
    showSpoilers: 'Show hidden ones (story spoilers)',
    secretName: 'Hidden trophy',
    secretText: 'Story spoiler. Tap to reveal it.',
    platinumAuto: 'Ticks itself when you have all the others.',
    platinumGot: 'Platinum! Vice Got a Price!',
    goal: 'Goal: {n}',
    gamerscore: 'Gamerscore',
    open: 'Open trophies',
    localOnly: 'Saved on this phone. Sign in to sync them.',
    grades: {'plat': 'Platinum', 'gold': 'Gold', 'silver': 'Silver', 'bronze': 'Bronze'},
  );

  static const it = TR(
    title: 'Trofei',
    subtitle: 'Spunta i trofei PlayStation e gli achievement Xbox che hai ottenuto nel gioco.',
    all: 'Tutti',
    todo: 'Da fare',
    done: 'Ottenuti',
    showSpoilers: 'Mostra i nascosti (spoiler della storia)',
    secretName: 'Trofeo nascosto',
    secretText: 'Spoiler della storia. Tocca per mostrarlo.',
    platinumAuto: 'Si spunta da solo quando hai tutti gli altri.',
    platinumGot: 'Platino! Vice Got a Price!',
    goal: 'Obiettivo: {n}',
    gamerscore: 'Gamerscore',
    open: 'Apri i trofei',
    localOnly: 'Salvati su questo telefono. Accedi per sincronizzarli.',
    grades: {'plat': 'Platino', 'gold': 'Oro', 'silver': 'Argento', 'bronze': 'Bronzo'},
  );
}

/// Testi dell'animazione di aggiunta di una carta (blocco 0.7.0).
class CR {
  final String newCard, tapToContinue;
  const CR({required this.newCard, required this.tapToContinue});

  static const en = CR(newCard: 'New card in your stash!', tapToContinue: 'Tap anywhere to continue');
  static const it = CR(newCard: 'Nuova carta nella collezione!', tapToContinue: 'Tocca per continuare');
}

/// Testi della condivisione degli spot e dei link (blocco 0.7.0).
class SH {
  final String title, openIn, failed, notFound;
  const SH({required this.title, required this.openIn, required this.failed, required this.notFound});

  static const en = SH(
    title: 'Share spot',
    openIn: 'Open it in Stash Club:',
    failed: 'Couldn\u2019t open sharing. Try again.',
    notFound: 'This spot no longer exists.',
  );
  static const it = SH(
    title: 'Condividi lo spot',
    openIn: 'Aprilo su Stash Club:',
    failed: 'Non riesco ad aprire la condivisione. Riprova.',
    notFound: 'Questo spot non esiste più.',
  );
}
