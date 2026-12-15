import 'package:material_ui/material_ui.dart';

import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/repositories/publication_repository.dart';
import 'package:everary/data/services/app_data_service.dart';
import 'package:everary/features/home/tabs/home_items_page.dart';
import 'package:everary/features/home/widgets/favorite_missing_item.dart';
import 'package:everary/features/library/widgets/rectangle_media_item_item.dart';
import 'package:everary/features/library/widgets/rectangle_publication_item.dart';
import 'package:everary/i18n/i18n.dart';

class FavoritesPage extends StatelessWidget {
  const FavoritesPage({super.key});

  /// Les favoris stockés sous forme de Map sont convertis en Publication quand
  /// elle existe dans le catalogue ; sinon ils restent des Map (non importés).
  Object _resolve(Object e) {
    if (e is Map && e['Type'] != 0) {
      final pub = PublicationRepository().getPublicationWithMepsLanguageId(
        e['KeySymbol'] ?? '',
        e['IssueTagNumber'] ?? 0,
        e['MepsLanguage'] ?? 0,
      );
      return pub ?? e;
    }
    if (e is Publication) {
      return PublicationRepository().getPublicationWithMepsLanguageId(
            e.keySymbol,
            e.issueTagNumber,
            e.mepsLanguage.languageId,
          ) ??
          e;
    }
    return e;
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<dynamic>>(
      valueListenable: AppDataService().favorites,
      builder: (context, favorites, _) {
        final items = favorites.where((e) => e != null).map((e) => _resolve(e as Object)).toList();

        return HomeItemsPage(
          title: i18n().navigation_favorites,
          items: items,
          emptyMessage: i18n().message_no_items_publications,
          itemBuilder: (context, item) {
            if (item is Publication) {
              return RectanglePublicationItem(
                key: ValueKey('p|${item.keySymbol}|${item.issueTagNumber}|${item.mepsLanguage.languageId}'),
                publication: item,
                favorite: true,
              );
            }
            if (item is Media) return RectangleMediaItemItem(media: item, favorite: true);
            if (item is Map) return FavoriteMissingItem(item: item);
            return const SizedBox.shrink();
          },
        );
      },
    );
  }
}
