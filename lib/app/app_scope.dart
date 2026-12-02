import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/catalog_repository.dart';
import '../data/collection_store.dart';
import 'strings.dart';

/// Rende disponibili a tutta l'app catalogo, collezione e lingua,
/// senza librerie esterne di state management.
class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.catalog,
    required this.collection,
    required this.lang,
    required this.prefs,
    required super.child,
  });

  final Catalog catalog;
  final CollectionStore collection;
  final LangController lang;
  final SharedPreferences prefs;

  static AppScope of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!;

  @override
  bool updateShouldNotify(AppScope old) => false;
}
