import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app_scope.dart';
import 'app/strings.dart';
import 'app/theme.dart';
import 'data/catalog_repository.dart';
import 'data/collection_store.dart';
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
  final catalog = await Catalog.load();
  final collection = await CollectionStore.load(prefs);
  final lang = await LangController.load(prefs);

  runApp(AppScope(
    catalog: catalog,
    collection: collection,
    lang: lang,
    prefs: prefs,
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
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: const Shell(),
      ),
    );
  }
}
