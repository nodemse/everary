import 'package:material_ui/material_ui.dart';

import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/services/app_data_service.dart';
import 'package:everary/features/home/tabs/home_items_page.dart';
import 'package:everary/features/library/widgets/rectangle_publication_item.dart';
import 'package:everary/i18n/i18n.dart';

/// Toutes les publications utilisées (pas seulement les 10 de la Home).
class FrequentlyUsedPage extends StatefulWidget {
  const FrequentlyUsedPage({super.key});

  @override
  State<FrequentlyUsedPage> createState() => _FrequentlyUsedPageState();
}

class _FrequentlyUsedPageState extends State<FrequentlyUsedPage> {
  // Affichage immédiat avec la liste de la Home, remplacée par la liste complète.
  List<Object> _items = List<Object>.from(AppDataService().frequentlyUsed.value);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final all = await AppDataService().loadAllFrequentlyUsedPublications();
    if (!mounted || all.isEmpty) return;
    setState(() => _items = List<Object>.from(all));
  }

  @override
  Widget build(BuildContext context) {
    return HomeItemsPage(
      title: i18n().navigation_frequently_used,
      items: _items,
      emptyMessage: i18n().message_no_items_publications,
      itemBuilder: (context, item) {
        if (item is Publication) {
          return RectanglePublicationItem(
            key: ValueKey('p|${item.keySymbol}|${item.issueTagNumber}|${item.mepsLanguage.languageId}'),
            publication: item,
          );
        }
        return const SizedBox.shrink();
      },
    );
  }
}
