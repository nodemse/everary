import 'dart:async';

import 'package:everary/core/uri/jworg_uri.dart';
import 'package:everary/core/uri/uri_handler.dart';
import 'package:everary/data/meps/meps_languages.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/icons.dart';
import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/main_app_bar.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/data/online/wol_service.dart';
import 'package:everary/features/publication/models/menu_list_item.dart';
import 'package:everary/features/publication/models/tab_items.dart';
import 'package:everary/features/publication/pages/publication_menu_page.dart';
import 'package:everary/features/jwhub/jwhub_docs.dart';
import 'package:everary/features/jwhub/jwhub_docs_api.dart';
import 'package:everary/features/jwhub/jwhub_publication.dart';
import 'package:everary/features/library/widgets/rectangle_publication_item.dart';
import 'package:everary/features/jwhub/jwhub_file_groups.dart';
import 'package:everary/features/jwhub/jwhub_files.dart';
import 'package:everary/features/jwhub/jwhub_reader.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/widgets/responsive_appbar_actions.dart';
import 'package:everary/shared/widgets/state_widgets.dart';

/// Charge une page de docs.jw.org puis donne son contenu à [builder].
class JwDocsLoader extends StatefulWidget {
  final String url;
  final Widget Function(BuildContext context, JwDocsData? data, Widget status) builder;

  const JwDocsLoader({super.key, required this.url, required this.builder});

  @override
  State<JwDocsLoader> createState() => _JwDocsLoaderState();
}

class _JwDocsLoaderState extends State<JwDocsLoader> {
  late JwDocsData? _data = JwDocsData.cache[widget.url];
  bool _blocked = false;

  /// Page en plein écran pour se connecter ; elle se ferme dès que le contenu est lu.
  Future<void> _signIn() async {
    await showPage(_JwDocsSignInPage(url: widget.url));
    if (!mounted) return;
    setState(() {
      _data = JwDocsData.cache[widget.url];
      _blocked = _data == null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final Widget status = _data != null
        ? const SizedBox.shrink()
        : _blocked
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.s20),
                  child: FilledButton(onPressed: _signIn, child: const Text('Se connecter à JW Documents')),
                ),
              )
            : Padding(
                padding: const EdgeInsets.all(AppSpacing.s20),
                child: getLoadingWidget(Theme.of(context).primaryColor),
              );

    return Stack(
      children: [
        Positioned.fill(child: widget.builder(context, _data, status)),
        if (_data == null && !_blocked)
          PositionedDirectional(
            start: 0,
            bottom: 0,
            width: 1,
            height: 1,
            child: IgnorePointer(
              child: JwDocsFetcher(
                url: widget.url,
                onData: (data) => setState(() => _data = data),
                onBlocked: () => setState(() => _blocked = true),
              ),
            ),
          ),
      ],
    );
  }
}

class _JwDocsSignInPage extends StatelessWidget {
  final String url;

  const _JwDocsSignInPage({required this.url});

  @override
  Widget build(BuildContext context) {
    return AppPage(
      appBar: const MainAppBar(title: 'JW Documents'),
      body: JwDocsFetcher(url: url, onData: (_) => Navigator.of(context).maybePop()),
    );
  }
}

/// Les sections d'une liste, présentées comme la page des publications.
List<Widget> jwDocsSlivers(BuildContext context, List<JwDocsSection> sections, IconData icon, int categoryId, {String query = '', int attributeId = 0, String menuTitle = ''}) {
  final Color textColor = Theme.of(context).brightness == Brightness.dark ? AppColors.white : AppColors.black;
  final double padding = AppDimensions.getContentPadding();
  final double spacing = AppDimensions.itemSpacing();
  final double height = AppDimensions.itemHeight();
  final String search = query.trim().toLowerCase();

  final slivers = <Widget>[];
  for (final section in sections) {
    final items = [
      for (final item in section.items)
        if (search.isEmpty || '${item.title} ${item.code}'.toLowerCase().contains(search)) item,
    ];
    if (items.isEmpty) continue;

    if (section.title.isNotEmpty) {
      slivers.add(SliverPadding(
        padding: EdgeInsets.fromLTRB(padding, AppSpacing.s20, padding, AppSpacing.s8),
        sliver: SliverToBoxAdapter(
          child: Text(section.title, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: textColor)),
        ),
      ));
    }

    slivers.add(SliverPadding(
      // Sans titre de section, la marge du haut évite que la liste touche la barre
      padding: EdgeInsets.fromLTRB(padding, section.title.isEmpty ? padding : 0, padding, padding),
      sliver: SliverLayoutBuilder(
        builder: (context, constraints) {
          // Mêmes colonnes que la grille des publications
          final int count = (constraints.crossAxisExtent / (kMinItemWidth + spacing)).floor();
          return SliverGrid.builder(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: count > 0 ? count : 1,
              mainAxisSpacing: spacing,
              crossAxisSpacing: spacing,
              mainAxisExtent: height,
            ),
            itemCount: items.length,
            itemBuilder: (_, index) => RectanglePublicationItem(
              key: ValueKey(items[index].url),
              publication: JwDocsPublication.of(url: items[index].url, title: items[index].title, code: items[index].code, categoryId: categoryId, attributeId: attributeId, section: section.title, menuTitle: menuTitle),
            ),
          );
        },
      ),
    ));
  }
  return slivers;
}

bool _isJwMenu(List<JwDocsSection> sections) => sections.any((section) => section.items.every((item) => item.code.isEmpty));

/// Ouvre une entrée de JW Documents en restant sur la liste pendant le chargement :
/// un article ou un fichier unique s'ouvre directement, sans page intermédiaire.
void openJwDocs(BuildContext context, {required String title, required String url, required IconData icon, required int categoryId, int attributeId = 0, String menuTitle = ''}) {
  final downloaded = downloadedJwPublication(url);
  if (downloaded != null) {
    showPage(PublicationMenuPage(publication: downloaded));
    return;
  }
  void showList() => showPage(JwDocsPage(title: title, url: url, icon: icon, categoryId: categoryId, attributeId: attributeId, menuTitle: menuTitle));

  Future<void> open(JwDocsData data) async {
    if (data.external.isNotEmpty) {
      await _openOnJwOrg(context, url, data.external, title);
    } else if (data.isArticle) {
      await openJwArticle(data, url, categoryId, attributeId: attributeId, menuTitle: menuTitle);
    } else if (data.sections.isEmpty && groupJwFiles(data.files).length == 1) {
      final file = groupJwFiles(data.files).single;
      if (!context.mounted) return showList();
      if (file.video) {
        await playJwVideo(context, file.url, title: title);
      } else {
        await downloadAndOpenJwFile(context, file.url, title: title, categoryId: categoryId, attributeId: attributeId);
      }
    } else {
      showList();
    }
  }

  // Un document est lu par l'API ; la page n'est chargée que si elle ne le donne pas
  () async {
    if (!JwDocsData.cache.containsKey(url) && (jwDocsLank(url) ?? '').startsWith('doc-')) {
      final loading = OverlayEntry(builder: (context) => IgnorePointer(child: getLoadingWidget(Theme.of(context).primaryColor)));
      Overlay.of(context, rootOverlay: true).insert(loading);
      try {
        final data = await loadJwDocsContent(url);
        if (data != null) return (data: data, blocked: false);
      } catch (e) {
        debugPrint('JW Documents : API /content indisponible ($e)');
      } finally {
        loading.remove();
      }
      if (!context.mounted) return (data: null, blocked: true);
    }
    return loadJwDocs(context, url);
  }().then((result) {
    final data = result.data;
    if (data != null) {
      open(data);
    } else if (result.blocked) {
      // Connexion demandée : la page de liste sait la proposer
      showList();
    }
  });
}

/// Document publié sur jw.org : ouvert par le lecteur habituel (publication téléchargée ou en ligne).
Future<void> _openOnJwOrg(BuildContext context, String url, String external, String title) async {
  final language = jwDocsLanguage(url);
  final document = RegExp(r'^doc-(\d+)$').firstMatch(jwDocsLank(url) ?? '');
  if (document != null) {
    await handleUri(JwOrgUri.document(wtlocale: language, docid: int.parse(document.group(1)!), par: null), currentContext: context.mounted ? context : null, openInCurrentContext: true);
  } else {
    await showPageArticle(title, external, language: MepsLanguages.fromSymbol(language));
  }
}

/// Lit une page en restant sur l'écran actuel. [blocked] : une connexion est demandée.
/// Ni données ni blocage : annulé.
Future<({JwDocsData? data, bool blocked})> loadJwDocs(BuildContext context, String url) {
  final cached = JwDocsData.cache[url];
  if (cached != null) return Future.value((data: cached, blocked: false));

  final result = Completer<({JwDocsData? data, bool blocked})>();
  late final OverlayEntry entry;
  void close(JwDocsData? data, {bool blocked = false}) {
    if (result.isCompleted) return;
    entry.remove();
    result.complete((data: data, blocked: blocked));
  }

  entry = OverlayEntry(
    builder: (context) => Stack(
      children: [
        // La page lue reste cachée dans un pixel
        Positioned(
          left: 0,
          top: 0,
          width: 1,
          height: 1,
          child: JwDocsFetcher(url: url, onData: close, onBlocked: () => close(null, blocked: true)),
        ),
        // Toucher à côté annule
        Positioned.fill(
          child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: () => close(null), child: getLoadingWidget(Theme.of(context).primaryColor)),
        ),
      ],
    ),
  );
  Overlay.of(context, rootOverlay: true).insert(entry);
  return result.future;
}

/// Une page de JW Documents : liste, sous-menu, ou fichiers sans article (vidéos).
class JwDocsPage extends StatelessWidget {
  final String title;
  final String url;
  final IconData icon;

  /// Catégorie de publications où les PDF sont enregistrés.
  final int categoryId;
  final int attributeId;
  final String menuTitle;

  const JwDocsPage({super.key, required this.title, required this.url, required this.icon, required this.categoryId, this.attributeId = 0, this.menuTitle = ''});

  @override
  Widget build(BuildContext context) {
    return JwDocsLoader(
      url: url,
      builder: (context, data, status) => data != null && !data.isArticle && _isJwMenu(data.sections)
          ? _JwMenu(data: data, url: url, icon: icon, categoryId: categoryId, attributeId: attributeId)
          : AppPage(
        appBar: MainAppBar(
          title: title,
          subTitle: MepsLanguages.fromSymbol(jwDocsLanguage(url))?.vernacularName,
          actions: [
            if (data != null && data.sections.isNotEmpty && data.files.isNotEmpty)
              IconTextButton(
                text: i18n().action_download,
                icon: const Icon(JwIcons.cloud_arrow_down),
                onPressed: (anchorContext) => showJwDownloadDialog(context, data.files, title: data.title, code: data.code, categoryId: categoryId, attributeId: attributeId, pageUrl: url),
              ),
          ],
        ),
        body: data == null
            ? status
            // Article seul : cette page d'attente laisse sa place à la page Document
            : data.isArticle
                ? _OpenArticle(data: data, url: url, categoryId: categoryId, attributeId: attributeId, menuTitle: menuTitle)
                // Un seul fichier et rien d'autre : ouvert directement
                : data.sections.isEmpty && groupJwFiles(data.files).length == 1
                    ? _OpenFile(file: groupJwFiles(data.files).single, title: title, categoryId: categoryId, attributeId: attributeId)
                    : _buildContent(context, data),
      ),
    );
  }

  Widget _buildContent(BuildContext context, JwDocsData data) {
    if (data.sections.isEmpty && data.files.isEmpty) {
      return emptyStateWidget(i18n().message_no_content, icon);
    }
    return CustomScrollView(
      slivers: [
        // Liste des fichiers seulement quand la page ne propose rien d'autre
        if (data.sections.isEmpty) SliverPadding(
          padding: EdgeInsets.all(AppDimensions.getContentPadding()),
          sliver: SliverList.list(
            children: [
              for (final file in groupJwFiles(data.files))
                // Une vidéo se regarde en ligne ; le bouton à droite la télécharge
                _fileTile(
                  context,
                  jwFileIcon(file.url),
                  file.video ? '${i18n().label_video}${file.audioDescription ? ' · ${i18n().label_audio_description}' : ''}' : jwFileLabel(file.url),
                  file.video ? file.name : jwFileName(file.url),
                  file.video
                      ? () => playJwVideo(context, file.url, title: title)
                      : () => downloadAndOpenJwFile(context, file.url, title: title, categoryId: categoryId, attributeId: attributeId),
                  onDownload: file.video ? () => downloadAndOpenJwFile(context, file.url, title: title, categoryId: categoryId, attributeId: attributeId) : null,
                ),
            ],
          ),
        ),
        ...jwDocsSlivers(context, data.sections, icon, categoryId, attributeId: attributeId, menuTitle: data.title),
      ],
    );
  }

  Widget _fileTile(BuildContext context, IconData icon, String label, String subtitle, VoidCallback onTap, {VoidCallback? onDownload}) => Material(
        color: Colors.transparent,
        child: ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(icon, size: 32, color: Theme.of(context).primaryColor),
          title: Text(label),
          subtitle: Text(subtitle),
          trailing: onDownload == null
              ? null
              : IconButton(icon: const Icon(JwIcons.cloud_arrow_down), tooltip: i18n().action_download, onPressed: onDownload),
          onTap: onTap,
        ),
      );
}

/// Un menu (titres sans code) affiché par la page de menu d'une publication :
/// titre, rubriques, et le nuage pour télécharger.
class _JwMenu extends StatefulWidget {
  final JwDocsData data;
  final String url;
  final IconData icon;
  final int categoryId;
  final int attributeId;

  const _JwMenu({required this.data, required this.url, required this.icon, required this.categoryId, required this.attributeId});

  @override
  State<_JwMenu> createState() => _JwMenuState();
}

class _JwMenuState extends State<_JwMenu> {
  /// Entrées du menu, retrouvées par le numéro donné à chaque ligne.
  late final List<({JwDocsItem item, String section})> _entries = [
    for (final section in widget.data.sections)
      for (final item in section.items) (item: item, section: section.title),
  ];

  late final JwDocsPublication _publication = JwDocsPublication.of(
    url: widget.url,
    title: widget.data.title,
    code: widget.data.code,
    categoryId: widget.categoryId,
    attributeId: widget.attributeId,
    locale: widget.data.locale,
  );

  @override
  void initState() {
    super.initState();
    // Favoris et partage des entrées : on retrouve leur page par leur numéro
    for (final entry in _entries) {
      saveJwDocsPage(jwDocsId(entry.item.url), _publication.mepsLanguage.symbol, {'url': entry.item.url, 'category': widget.categoryId, 'title': entry.item.title, 'menu': widget.data.title});
    }
  }

  Future<OnlineMenuData> _load() async {
    final items = <ListItem>[
      for (final section in widget.data.sections)
        ...() {
          final rows = [
            for (final item in section.items)
              ListItem(title: item.title, displayTitle: item.title, subTitle: item.code, mepsDocumentId: jwDocsId(item.url), showImage: true),
          ];
          return section.title.isEmpty ? rows : [ListItem(title: section.title, isTitle: true, showImage: false, subItems: rows)];
        }(),
    ];
    return OnlineMenuData(
      tabs: [TabWithItems(tab: {'PublicationViewItemId': 0, 'Title': '', 'DataType': 'name'}, items: items)],
      initialTabIndex: 0,
      docPaths: [],
      titles: {},
      bookNames: {},
    );
  }

  Future<void> _open(int documentId) async {
    final entry = _entries.firstWhere((e) => jwDocsId(e.item.url) == documentId);
    final id = await jwAttributeId(entry.section, widget.attributeId);
    if (!mounted) return;
    openJwDocs(context, title: entry.item.title, url: entry.item.url, icon: widget.icon, categoryId: widget.categoryId, attributeId: id, menuTitle: widget.data.title);
  }

  @override
  Widget build(BuildContext context) => PublicationMenuPage(publication: _publication, online: true, onlineLoader: _load, onDocumentSelected: _open);
}

/// Page d'attente d'un fichier unique : la vidéo passe au lecteur, le PDF au lecteur de PDF.
class _OpenFile extends StatefulWidget {
  final JwFile file;
  final String title;
  final int categoryId;
  final int attributeId;

  const _OpenFile({required this.file, required this.title, required this.categoryId, required this.attributeId});

  @override
  State<_OpenFile> createState() => _OpenFileState();
}

class _OpenFileState extends State<_OpenFile> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      // Le fichier prend la place de cette page : le retour revient à la liste
      replaceCurrentPageWithNext();
      if (widget.file.video) {
        await playJwVideo(context, widget.file.url, title: widget.title);
      } else {
        await downloadAndOpenJwFile(context, widget.file.url, title: widget.title, categoryId: widget.categoryId, attributeId: widget.attributeId);
      }
      // Rien ne s'est ouvert (annulé, hors ligne) : retour à la liste
      if (cancelPageReplacement() && mounted) Navigator.of(context).maybePop();
    });
  }

  @override
  Widget build(BuildContext context) => getLoadingWidget(Theme.of(context).primaryColor);
}

class _OpenArticle extends StatefulWidget {
  final JwDocsData data;
  final String url;
  final int categoryId;
  final int attributeId;
  final String menuTitle;

  const _OpenArticle({required this.data, required this.url, required this.categoryId, required this.attributeId, required this.menuTitle});

  @override
  State<_OpenArticle> createState() => _OpenArticleState();
}

class _OpenArticleState extends State<_OpenArticle> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      // Le document prend la place de cette page : le retour revient à la liste
      replaceCurrentPageWithNext();
      await openJwArticle(widget.data, widget.url, widget.categoryId, attributeId: widget.attributeId, menuTitle: widget.menuTitle);
      if (cancelPageReplacement() && mounted) Navigator.of(context).maybePop();
    });
  }

  @override
  Widget build(BuildContext context) => getLoadingWidget(Theme.of(context).primaryColor);
}
