import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/i18n/i18n.dart';

/// Ordre et visibilité des sections de l'accueil.
abstract final class HomeLayout {
  static const String _key = 'everary_home_layout';
  static const List<String> ids = [
    'banner', 'daily', 'resume', 'articles', 'favorites', 'frequent', 'toolbox', 'news', 'online',
  ];

  static final ValueNotifier<int> changes = ValueNotifier<int>(0);

  static String label(String id) => switch (id) {
    'banner' => i18n().home_banner,
    'daily' => i18n().home_daily,
    'resume' => i18n().home_resume,
    'articles' => i18n().home_articles,
    'favorites' => i18n().home_favorites,
    'frequent' => i18n().home_frequent,
    'toolbox' => i18n().home_toolbox,
    'news' => i18n().home_news,
    _ => i18n().home_online,
  };

  static ({List<String> order, Set<String> hidden}) load() {
    var order = <String>[];
    var hidden = <String>{};
    try {
      final raw = AppSharedPreferences().sharedPreferences.getString(_key);
      if (raw != null) {
        final json = jsonDecode(raw) as Map<String, dynamic>;
        order = (json['order'] as List).cast<String>().where(ids.contains).toList();
        hidden = (json['hidden'] as List).cast<String>().toSet();
      }
    } catch (_) {}
    // Les sections ajoutées par une mise à jour gardent leur place par défaut
    for (var i = 0; i < ids.length; i++) {
      if (!order.contains(ids[i])) order.insert(i.clamp(0, order.length), ids[i]);
    }
    return (order: order, hidden: hidden);
  }

  static Future<void> save(List<String> order, Set<String> hidden) async {
    await AppSharedPreferences().sharedPreferences.setString(_key, jsonEncode({'order': order, 'hidden': hidden.toList()}));
    changes.value++;
  }
}
