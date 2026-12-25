import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/icons.dart';
import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/main_app_bar.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/features/jwhub/jwhub_docs.dart';
import 'package:everary/features/jwhub/jwhub_file_groups.dart';
import 'package:everary/features/jwhub/jwhub_files.dart';
import 'package:everary/features/jwhub/jwhub_reader.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/widgets/image_cached_widget.dart';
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

/// Les sections d'une liste, présentées comme la page des publications
/// (tuiles avec code) ou comme le menu d'une publication (titres seuls).
List<Widget> jwDocsSlivers(BuildContext context, List<JwDocsSection> sections, IconData icon, int categoryId, {String query = ''}) {
  final bool isDark = Theme.of(context).brightness == Brightness.dark;
  final double padding = AppDimensions.getContentPadding();
  final double spacing = AppDimensions.itemSpacing();
  final double height = AppDimensions.itemHeight();
  final Color textColor = isDark ? AppColors.white : AppColors.black;
  final Color greyColor = isDark ? AppColors.greyC0C0C0 : AppColors.grey5B5B5B;
  final Color linkColor = isDark ? AppColors.linkBlueDark : AppColors.linkBlueLight;
  final String search = query.trim().toLowerCase();

  // Même tuile que les publications : vignette, taille du logo et styles identiques
  final bool jw = EverarySettings().isNewDesign;
  final Widget cover = ImageCachedWidget(imageUrl: null, icon: icon, height: height, width: height);

  Widget tile(JwDocsItem item) => Material(
        color: jw ? Colors.transparent : (isDark ? AppColors.grey292929 : AppColors.white),
        child: InkWell(
          onTap: () => openJwDocs(context, title: item.title, url: item.url, icon: icon, categoryId: categoryId),
          child: Row(
            children: [
              SizedBox(
                width: height,
                height: height,
                child: jw
                    ? Padding(
                        padding: EdgeInsets.all(AppDimensions.thumbnailInset(height)),
                        child: ClipRRect(borderRadius: BorderRadius.circular(kRoundedBorderRadius), child: cover),
                      )
                    : cover,
              ),
              Expanded(
                child: Padding(
                  padding: EdgeInsetsDirectional.only(start: jw ? 10 : 6, end: AppSpacing.s8, top: jw ? 2 : 4, bottom: 2),
                  child: Column(
                    mainAxisAlignment: jw ? MainAxisAlignment.start : MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 14.5, color: jw ? linkColor : textColor, height: 1.1),
                      ),
                      if (item.code.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.s4),
                        Text(item.code, maxLines: 1, style: TextStyle(fontSize: 11, color: greyColor)),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );

  Widget row(JwDocsItem item) => Material(
        color: Colors.transparent,
        child: ListTile(
          title: Text(item.title, style: TextStyle(color: linkColor, fontSize: 16)),
          onTap: () => openJwDocs(context, title: item.title, url: item.url, icon: icon, categoryId: categoryId),
        ),
      );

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

    final bool isMenu = items.every((item) => item.code.isEmpty);
    slivers.add(SliverPadding(
      // Sans titre de section, la marge du haut évite que la liste touche la barre
      padding: EdgeInsets.fromLTRB(padding, section.title.isEmpty ? padding : 0, padding, padding),
      sliver: isMenu
          ? SliverList.separated(
              itemCount: items.length,
              separatorBuilder: (_, _) => const Divider(height: 0),
              itemBuilder: (_, index) => row(items[index]),
            )
          : SliverLayoutBuilder(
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
                  itemBuilder: (_, index) => tile(items[index]),
                );
              },
            ),
    ));
  }
  return slivers;
}

/// Ouvre une entrée de JW Documents en restant sur la liste pendant le chargement :
/// un article ou un fichier unique s'ouvre directement, sans page intermédiaire.
void openJwDocs(BuildContext context, {required String title, required String url, required IconData icon, required int categoryId}) {
  void showList() => showPage(JwDocsPage(title: title, url: url, icon: icon, categoryId: categoryId));

  Future<void> open(JwDocsData data) async {
    if (data.isArticle) {
      await openJwArticle(data, url, categoryId);
    } else if (data.sections.isEmpty && groupJwFiles(data.files).length == 1) {
      final file = groupJwFiles(data.files).single;
      if (!context.mounted) return showList();
      if (file.video) {
        await playJwVideo(context, file.url, title: title);
      } else {
        await downloadAndOpenJwFile(context, file.url, title: title, categoryId: categoryId);
      }
    } else {
      showList();
    }
  }

  final cached = JwDocsData.cache[url];
  if (cached != null) {
    open(cached);
    return;
  }

  late final OverlayEntry entry;
  var done = false;
  void close() {
    if (done) return;
    done = true;
    entry.remove();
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
          child: JwDocsFetcher(
            url: url,
            onData: (data) {
              if (done) return;
              close();
              open(data);
            },
            // Connexion demandée : la page de liste sait la proposer
            onBlocked: () {
              if (done) return;
              close();
              showList();
            },
          ),
        ),
        // Toucher à côté annule
        Positioned.fill(
          child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: close, child: getLoadingWidget(Theme.of(context).primaryColor)),
        ),
      ],
    ),
  );
  Overlay.of(context, rootOverlay: true).insert(entry);
}

/// Une page de JW Documents : liste, sous-menu, ou fichiers sans article (vidéos).
class JwDocsPage extends StatelessWidget {
  final String title;
  final String url;
  final IconData icon;

  /// Catégorie de publications où les PDF sont enregistrés.
  final int categoryId;

  const JwDocsPage({super.key, required this.title, required this.url, required this.icon, required this.categoryId});

  @override
  Widget build(BuildContext context) {
    return JwDocsLoader(
      url: url,
      builder: (context, data, status) => AppPage(
        appBar: MainAppBar(title: title),
        body: data == null
            ? status
            // Article seul : cette page d'attente laisse sa place à la page Document
            : data.isArticle
                ? _OpenArticle(data: data, url: url, categoryId: categoryId)
                // Un seul fichier et rien d'autre : ouvert directement
                : data.sections.isEmpty && groupJwFiles(data.files).length == 1
                    ? _OpenFile(file: groupJwFiles(data.files).single, title: title, categoryId: categoryId)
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
        // Sans fichier, pas de marge vide entre la barre et le premier titre
        if (data.files.isNotEmpty) SliverPadding(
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
                      : () => downloadAndOpenJwFile(context, file.url, title: title, categoryId: categoryId),
                  onDownload: file.video ? () => downloadAndOpenJwFile(context, file.url, title: title, categoryId: categoryId) : null,
                ),
            ],
          ),
        ),
        ...jwDocsSlivers(context, data.sections, icon, categoryId),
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

/// Page d'attente d'un fichier unique : la vidéo passe au lecteur, le PDF au lecteur de PDF.
class _OpenFile extends StatefulWidget {
  final JwFile file;
  final String title;
  final int categoryId;

  const _OpenFile({required this.file, required this.title, required this.categoryId});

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
        await downloadAndOpenJwFile(context, widget.file.url, title: widget.title, categoryId: widget.categoryId);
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

  const _OpenArticle({required this.data, required this.url, required this.categoryId});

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
      await openJwArticle(widget.data, widget.url, widget.categoryId);
      if (cancelPageReplacement() && mounted) Navigator.of(context).maybePop();
    });
  }

  @override
  Widget build(BuildContext context) => getLoadingWidget(Theme.of(context).primaryColor);
}
