import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/catalog_repository.dart';
import '../data/collection_store.dart';
import '../data/collection_sync.dart';
import '../data/friends.dart';
import '../data/medals.dart';
import '../data/trophies.dart';
import '../data/session.dart';
import '../data/spot_translator.dart';
import '../data/spots.dart';
import '../data/update_checker.dart';
import 'strings.dart';

/// Rende disponibili a tutta l'app catalogo, collezione, lingua e account,
/// senza librerie esterne di state management.
class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.catalog,
    required this.collection,
    required this.lang,
    required this.prefs,
    required this.session,
    required this.sync,
    required this.friends,
    required this.spots,
    required this.updates,
    required this.translator,
    required this.medals,
    required this.trophies,
    required super.child,
  });

  final Catalog catalog;
  final CollectionStore collection;
  final LangController lang;
  final SharedPreferences prefs;
  final Session session;
  final CollectionSync sync;
  final FriendsController friends;
  final SpotsController spots;
  final UpdateChecker updates;
  final SpotTranslator translator;
  final MedalsController medals;
  final TrophiesController trophies;

  static AppScope of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!;

  /// Come [of], ma senza registrare dipendenze: usabile in initState.
  static AppScope read(BuildContext context) => context.getInheritedWidgetOfExactType<AppScope>()!;

  @override
  bool updateShouldNotify(AppScope old) => false;
}
