import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app_scope.dart';
import 'app/config.dart';
import 'app/strings.dart';
import 'app/theme.dart';
import 'data/catalog_repository.dart';
import 'data/api_client.dart';
import 'data/collection_store.dart';
import 'data/collection_sync.dart';
import 'data/friends.dart';
import 'data/medals.dart';
import 'data/trophies.dart';
import 'data/session.dart';
import 'data/spot_translator.dart';
import 'data/spots.dart';
import 'data/update_checker.dart';
import 'ui/map/state_map_painter.dart';
import 'ui/shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: SC.black,
  ));
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  // Licenza dei font inclusi (SIL OFL), visibile in Info > Licenze.
  LicenseRegistry.addLicense(() async* {
    final ofl = await rootBundle.loadString('assets/fonts/OFL.txt');
    yield LicenseEntryWithLineBreaks(const ['Playfair Display, Inter, Barlow Condensed, JetBrains Mono'], ofl);
  });

  final prefs = await SharedPreferences.getInstance();
  final catalog = await Catalog.load(prefs);
  await StateMapPainter.load(); // contorni della mappa di Leonida
  final collection = await CollectionStore.load(prefs)..retainKnown(catalog.allIds);
  final lang = await LangController.load(prefs);
  final session = await Session.load(ApiClient(AppConfig.apiBaseUrl), prefs);
  // In background: se il server ha un catalogo più nuovo, lo salva per il prossimo avvio.
  catalog.fetchUpdate(session.api, prefs);
  final sync = CollectionSync(session, collection, prefs);
  final friends = FriendsController(session);
  final spots = SpotsController(session);

  runApp(AppScope(
    catalog: catalog,
    collection: collection,
    lang: lang,
    prefs: prefs,
    session: session,
    sync: sync,
    friends: friends,
    spots: spots,
    updates: UpdateChecker(session.api, prefs),
    translator: SpotTranslator(),
    medals: MedalsController(catalog, collection, session, prefs),
    trophies: TrophiesController(session, prefs),
    child: const StashClubApp(),
  ));
}

class StashClubApp extends StatelessWidget {
  const StashClubApp({super.key});

  @override
  Widget build(BuildContext context) {
    final lang = AppScope.of(context).lang;
    return ValueListenableBuilder<AppLang>(
      valueListenable: lang,
      builder: (context, value, _) => MaterialApp(
        title: 'Stash Club',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        locale: Locale(value.name),
        supportedLocales: const [Locale('en'), Locale('it')],
        // Testi di sistema (Material, Cupertino e widget) in EN/IT.
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: const Shell(),
      ),
    );
  }
}
