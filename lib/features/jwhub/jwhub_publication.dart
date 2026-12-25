import 'package:everary/app/services/system/global_key_service.dart';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/data/meps/meps_languages.dart';
import 'package:everary/data/models/meps_language.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/models/publication/publication_category.dart';
import 'package:everary/data/repositories/publication_repository.dart';
import 'package:everary/data/services/app_data_service.dart';
import 'package:everary/features/jwhub/jwhub_actions.dart';
import 'package:everary/features/jwhub/jwhub_docs_api.dart';
import 'package:everary/features/jwhub/jwhub_docs_page.dart';
import 'package:everary/features/jwhub/jwhub_files.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/messages.dart';

/// Une entrée de JW Documents EST une publication : mêmes vignettes, même menu « … »,
/// mêmes favoris et même page de menu. Seuls l'ouverture, le téléchargement,
/// le partage et les langues viennent de docs.jw.org.
class JwDocsPublication extends Publication {
  final String url;
  final String code;
  final int categoryId;
  final int attributeId;

  /// Titre de la section et du menu où l'entrée est listée.
  final String section;
  final String menuTitle;

  JwDocsPublication._({
    required this.url,
    required this.code,
    required this.categoryId,
    required this.attributeId,
    required this.section,
    required this.menuTitle,
    required super.mepsLanguage,
    required super.category,
    required super.title,
    required super.keySymbol,
    required bool favorite,
  }) : super(
          id: -1,
          attributes: const [],
          shortTitle: title,
          symbol: code,
          isFavoriteNotifier: ValueNotifier(favorite),
        );

  static final Map<String, JwDocsPublication> _instances = {};

  static String _prefKey(String lank, int languageId) => 'jwdocs_publication_${lank}_$languageId';

  static JwDocsPublication of({
    required String url,
    required String title,
    required int categoryId,
    String code = '',
    int attributeId = 0,
    String section = '',
    String menuTitle = '',
    String locale = '',
  }) {
    final MepsLanguage language = MepsLanguages.fromSymbol(jwDocsLanguage(url, locale)) ?? MepsLanguages.fromSymbol('F')!;
    final String lank = jwDocsLank(url) ?? 'doc-${jwDocsId(url)}';
    final key = _prefKey(lank, language.languageId);
    final existing = _instances[key];
    if (existing != null && existing.title == title && (code.isEmpty || existing.code == code)) {
      PublicationRepository().addPublication(existing);
      return existing;
    }

    PublicationCategory.initialize();
    final publication = JwDocsPublication._(
      url: url,
      code: code,
      categoryId: categoryId,
      attributeId: attributeId,
      section: section,
      menuTitle: menuTitle,
      mepsLanguage: language,
      category: PublicationCategory.all.firstWhere((c) => c.id == categoryId, orElse: () => PublicationCategory.all.firstWhere((c) => c.type == 'Web')),
      title: title,
      keySymbol: lank,
      favorite: AppDataService().favorites.value.any((f) => f is Publication && f.keySymbol == lank && f.mepsLanguage.languageId == language.languageId),
    );
    _instances[key] = publication;
    PublicationRepository().addPublication(publication);
    // Gardée pour la retrouver dans les favoris et les raccourcis après un redémarrage
    AppSharedPreferences().sharedPreferences.setString(key, jsonEncode({'url': url, 'title': title, 'code': code, 'category': categoryId, 'attribute': attributeId, 'section': section, 'menu': menuTitle}));
    return publication;
  }

  /// La publication d'un favori (ou d'un lien), ou null si elle ne vient pas de JW Documents.
  static JwDocsPublication? restore(String lank, int languageId) {
    final raw = AppSharedPreferences().sharedPreferences.getString(_prefKey(lank, languageId));
    if (raw == null) return null;
    final saved = jsonDecode(raw) as Map<String, dynamic>;
    return of(
      url: saved['url'] as String,
      title: saved['title'] as String,
      code: saved['code'] as String,
      categoryId: saved['category'] as int,
      attributeId: saved['attribute'] as int,
      section: saved['section'] as String,
      menuTitle: saved['menu'] as String,
    );
  }

  @override
  String get displaySymbol => code.isEmpty ? 'JW Documents' : code;

  @override
  String get listSubtitle => displaySymbol;

  @override
  String shareLink({hide = false}) {
    final link = jwDocsLink(keySymbol, mepsLanguage.symbol);
    if (!hide) SharePlus.instance.share(ShareParams(title: title, uri: Uri.parse(link)));
    return link;
  }

  Future<int> _attribute() => jwAttributeId(section, attributeId);

  @override
  Future<void> showMenu(BuildContext context, {bool showDownloadDialog = true}) async {
    final attribute = await _attribute();
    if (!context.mounted) return;
    openJwDocs(context, title: title, url: url, icon: category.icon, categoryId: categoryId, attributeId: attribute, menuTitle: menuTitle);
  }

  @override
  Future<bool> download(BuildContext context, {bool skipConnectionCheck = false}) async {
    final data = (await loadJwDocs(context, url)).data;
    if (data == null || !context.mounted) return false;
    if (data.files.isEmpty) {
      showBottomMessage(i18n().message_no_content);
      return false;
    }
    final attribute = await _attribute();
    if (!context.mounted) return false;
    showJwDownloadDialog(context, data.files, title: data.title, code: data.code, categoryId: categoryId, attributeId: attribute, pageUrl: url);
    return true;
  }

  @override
  Future<void> showLanguages(BuildContext context) async {
    final attribute = await _attribute();
    if (!context.mounted) return;
    await showJwDocsLanguages(context, url: url, title: title, menuTitle: menuTitle, categoryId: categoryId, attributeId: attribute);
  }
}

/// Ouvre un lien docs.jw.org reçu par l'application (raccourci, partage).
Future<void> openJwDocsLink(String link) async {
  final context = GlobalKeyService.mainPageKey.currentState?.getCurrentState().context;
  final lank = jwDocsLank(link);
  if (context == null || lank == null) return;
  final language = MepsLanguages.fromSymbol(jwDocsLanguage(link));
  final publication = (language == null ? null : JwDocsPublication.restore(lank, language.languageId)) ??
      JwDocsPublication.of(url: link, title: 'JW Documents', categoryId: 17);
  await publication.showMenu(context);
}
