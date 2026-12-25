import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/app_search_bar.dart';
import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/ui/theme_extensions.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/core/utils/string_utils.dart';
import 'package:everary/data/databases/history_database.dart';
import 'package:everary/data/services/app_data_service.dart';
import 'package:everary/data/services/articles_service.dart';
import 'package:everary/data/services/whats_new_service.dart';
import 'package:everary/features/home/widgets/whats_new_item_widget.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/language_dialogs.dart';
import 'package:everary/shared/dialogs/messages.dart';
import 'package:everary/shared/widgets/responsive_appbar_actions.dart';
import 'package:everary/shared/widgets/state_widgets.dart';

/// Tous les articles enregistrés pour la langue des articles (du plus récent
/// au plus ancien), avec recherche, historique et changement de langue.
class ArticlesPage extends StatefulWidget {
  const ArticlesPage({super.key});

  @override
  State<ArticlesPage> createState() => _ArticlesPageState();
}

class _ArticlesPageState extends State<ArticlesPage> {
  List<Article> _all = const [];
  List<Article> _filtered = const [];
  String _query = '';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final language = EverarySettings().articlesLanguage.value;
    final articles = await loadAllArticles(language);
    if (!mounted) return;
    setState(() {
      _all = articles;
      _isLoading = false;
      _applyFilter();
    });
  }

  void _applyFilter() {
    final q = normalize(_query.trim());
    _filtered = q.isEmpty
        ? _all
        : _all.where((a) {
            return normalize(a.title).contains(q) ||
                normalize(a.contextTitle).contains(q) ||
                normalize(a.description).contains(q);
          }).toList();
  }

  void _onQueryChanged(String text) {
    setState(() {
      _query = text;
      _applyFilter();
    });
  }

  Future<void> _changeLanguage() async {
    final current = EverarySettings().articlesLanguage.value;
    final language = await showLanguageDialog(
      context,
      firstSelectedLanguage: current.symbol,
      type: 'article',
    );
    if (language != null && language['Symbol'] != current.symbol) {
      setState(() => _isLoading = true);
      await AppSharedPreferences().setArticlesLanguage(language);
      await AppDataService().changeArticlesLanguageAndRefresh();
      await _load();
    }
  }

  Future<void> _exportArticles() async {
    try {
      final export = await buildArticlesExport();
      if (export == null) {
        showBottomMessage('Aucun article à exporter');
        return;
      }

      final saved = await FilePicker.saveFile(
        dialogTitle: 'Exporter les articles',
        fileName: export.fileName,
        mimeType: 'application/zip',
        bytes: export.bytes,
      );
      if (saved == null) return; // annulé

      showBottomMessage('${export.count} article(s) exporté(s)');
    } catch (e) {
      showBottomMessage("Échec de l'export : $e");
    }
  }

  Future<void> _importArticles() async {
    try {
      final file = await FilePicker.pickFile(
        dialogTitle: 'Importer des articles',
        type: FileType.custom,
        allowedExtensions: const ['zip'],
      );
      if (file == null || file.path == null) return; // annulé

      final bytes = await File(file.path!).readAsBytes();

      setState(() => _isLoading = true);
      final result = await importArticlesZip(bytes);

      // Met aussi à jour le carrousel de la page d'accueil.
      await loadLocalArticles(EverarySettings().articlesLanguage.value);
      await _load();
      showBottomMessage('${result.added} article(s) importé(s), ${result.skipped} déjà présent(s)');
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
      showBottomMessage("Échec de l'import : $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      appBar: AppSearchBar(
        title: i18n().search_results_articles,
        subTitleWidget: ValueListenableBuilder(
          valueListenable: EverarySettings().articlesLanguage,
          builder: (context, mepsLanguage, _) => Text(
            mepsLanguage.vernacularName ?? mepsLanguage.englishName ?? '',
            style: context.appStyles.appBarSubTitle,
          ),
        ),
        onSearchTextChanged: _onQueryChanged,
        onSubmit: _onQueryChanged,
        onReset: () => _onQueryChanged(''),
        additionalActions: [
          IconTextButton(
            icon: const Icon(JwIcons.language),
            text: i18n().action_languages,
            onPressed: (context) => _changeLanguage(),
          ),
          if (!isWeb()) ...[
            IconTextButton(
              icon: const Icon(JwIcons.cloud_arrow_up),
              text: 'Exporter',
              onPressed: (context) => _exportArticles(),
            ),
            IconTextButton(
              icon: const Icon(JwIcons.cloud_arrow_down),
              text: 'Importer',
              onPressed: (context) => _importArticles(),
            ),
          ],
          IconTextButton(
            icon: const Icon(JwIcons.arrow_circular_left_clock),
            text: i18n().action_history,
            onPressed: (context) => HistoryDatabase().showHistoryDialog(context),
          ),
        ],
      ),
      body: _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_isLoading) {
      return getLoadingWidget(Theme.of(context).primaryColor);
    }

    if (_all.isEmpty) {
      return emptyStateWidget(i18n().search_results_none, JwIcons.article_stack);
    }

    if (_filtered.isEmpty) {
      return emptyStateWidget(i18n().search_results_none, JwIcons.article_stack);
    }

    return WhatsNewList(
      isRtl: EverarySettings().articlesLanguage.value.isRtl,
      items: [for (final article in _filtered) _asNews(article)],
    );
  }

  WhatsNewItem _asNews(Article article) => WhatsNewItem(
    contextTitle: article.contextTitle,
    title: article.title,
    description: article.description,
    timestamp: article.timestamp,
    languageSymbol: article.languageSymbol,
    keySymbol: article.keySymbol,
    issueTagNumber: article.issueTagNumber,
    mepsDocumentId: article.mepsDocumentId,
    mepsDocumentClass: article.mepsDocumentClass,
    type: article.type.isEmpty && article.mepsDocumentId != null ? 'PublicationArticle' : article.type,
    imageNameFragment: '',
    hasVideo: article.hasVideo,
    imageOverride: article.imageLsr?.path ?? article.imageLss?.path ?? article.imagePnr?.path ?? '',
  );
}
