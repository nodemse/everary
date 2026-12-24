import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';
import 'package:everary/core/ui/jw_design_theme.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';

import 'package:everary/core/constants/bible_clues_info.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/string_utils.dart';
import 'package:everary/data/controllers/notes_controller.dart';
import 'package:everary/data/controllers/tags_controller.dart';
import 'package:everary/data/databases/catalog_database.dart';
import 'package:everary/data/databases/mediator_database.dart';
import 'package:everary/data/models/media/audio.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/models/media/video.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/models/userdata/note.dart';
import 'package:everary/data/models/userdata/tag.dart';
import 'package:everary/features/notes/pages/note_page.dart';
import 'package:everary/features/notes/pages/tag_page.dart';
import 'package:everary/features/study/collections_page.dart';
import 'package:everary/features/notes/widgets/note_rich_preview.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/widgets/app_popup_menu_item.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/widgets/desktop_scroll_arrows.dart';
import 'package:everary/shared/widgets/image_cached_widget.dart';

class NoteItemWidget extends StatefulWidget {
  final Note note;
  final Tag? tag;
  final VoidCallback? onUpdated;
  final bool fullNote;
  final String? highlightQuery;

  /// Si non null, le widget est contraint à cette hauteur exacte (mode grille).
  final double? fixedHeight;

  /// Actions propres à la page qui affiche la carte (retirer d'une collection...).
  final List<PopupMenuEntry<String>> extraMenuItems;

  const NoteItemWidget({
    super.key,
    this.extraMenuItems = const [],
    required this.note,
    required this.tag,
    this.onUpdated,
    this.fullNote = false,
    this.highlightQuery,
    this.fixedHeight,
  });

  /// On met en cache le FUTURE (et non le résultat) : deux cartes qui demandent
  /// la même note partagent la même requête, et rien n'est relancé au rebuild.
  static final Map<String, Future<Map<String, dynamic>>> _cache = {};

  /// Résultats déjà obtenus : affichés dès la première frame (pas d'attente d'un FutureBuilder
  /// qui, même avec un futur terminé, commence toujours par une frame vide).
  static final Map<String, Map<String, dynamic>> _resolved = {};

  static Future<Map<String, dynamic>> resolveDependenciesCached(Note note) {
    return _cache.putIfAbsent(note.guid, () => _resolve(note).then((r) {
      _resolved[note.guid] = r;
      return r;
    }));
  }

  /// La note est-elle rattachée à une publication / un média ? Décidé tout de suite à partir de
  /// son emplacement, pour réserver la place de la ligne « source » avant la fin de la recherche
  /// (sinon la carte grandit pendant le défilement et la liste saute).
  static bool hasSourceLocation(Note note) {
    final loc = note.location;
    if (loc.type == 1 || loc.type == 0) {
      return loc.keySymbol != null && loc.issueTagNumber != null && loc.mepsLanguageId != null;
    }
    if (loc.type == 2 || loc.type == 3) {
      return loc.keySymbol != null || loc.mepsDocumentId != null;
    }
    return false;
  }

  static Future<Map<String, dynamic>> _resolve(Note note) async {
    final loc = note.location;

    Publication? pub;
    Media? media;
    String docTitle = '';

    try {
      if (loc.type == 1 || loc.type == 0) {
        if (loc.keySymbol != null && loc.issueTagNumber != null && loc.mepsLanguageId != null) {
          pub = await CatalogDatabase().searchPub(loc.keySymbol!, loc.issueTagNumber!, loc.mepsLanguageId!);
        }

        if (pub != null && pub.isDownloadedNotifier.value) {
          if (pub.isBible() &&
              loc.bookNumber != null &&
              loc.chapterNumber != null) {
            docTitle = BibleCluesInfo().getVerse(
              loc.bookNumber!,
              loc.chapterNumber!,
              note.blockIdentifier ?? 0,
            );
          }
          else {
            if (pub.documentsManager == null) {
              final db = await openReadOnlyDatabase(pub.databasePath!, singleInstance: false);
              try {
                final rows = await db.rawQuery(
                  'SELECT Title FROM Document WHERE MepsDocumentId = ?',
                  [loc.mepsDocumentId],
                );
                if (rows.isNotEmpty) docTitle = rows.first['Title'] as String;
              }
              finally {
                // IMPORTANT : on ferme la connexion, sinon elle fuit à chaque carte
                await db.close();
              }
            } else {
              final doc = pub.documentsManager!.documents.firstWhereOrNull(
                  (d) => d.mepsDocumentId == loc.mepsDocumentId);
              docTitle = doc?.title ?? '';
            }
          }
        }
      }
      else if (loc.type == 2 || loc.type == 3) {
        media = await MediatorDatabase().getMediaItem(
          keySymbol: loc.keySymbol,
          track: loc.track,
          documentId: loc.mepsDocumentId,
          issueTagNumber: loc.issueTagNumber,
          mepsLanguage: loc.mepsLanguageId,
          isVideo: loc.type == 3,
        );
      }
    }
    catch (_) {
      // En cas d'erreur on ne bloque pas l'affichage de la carte
    }

    return {
      'pub': pub,
      'media': media,
      'docTitle': docTitle
    };
  }

  @override
  State<NoteItemWidget> createState() => _NoteItemWidgetState();

  /// 🔥 Surlignage rapide
  Widget buildHighlight(
    String text,
    String? query,
    TextStyle style,
    TextStyle hlStyle, {
    int? maxLines,
  }) {
    final overflow =
        maxLines == null ? TextOverflow.visible : TextOverflow.ellipsis;

    if (query == null || query.isEmpty || text.isEmpty) {
      return Text(text, style: style, maxLines: maxLines, overflow: overflow);
    }

    final nt = normalize(text);
    final nq = normalize(query);
    final idx = nt.indexOf(nq);

    if (idx == -1) {
      return Text(text, style: style, maxLines: maxLines, overflow: overflow);
    }

    final end = (idx + nq.length).clamp(0, text.length);

    return RichText(
      maxLines: maxLines,
      overflow: overflow,
      text: TextSpan(
        style: style,
        children: [
          TextSpan(text: text.substring(0, idx)),
          TextSpan(text: text.substring(idx, end), style: hlStyle),
          TextSpan(text: text.substring(end)),
        ],
      ),
    );
  }
}

class _NoteItemWidgetState extends State<NoteItemWidget> {
  late Future<Map<String, dynamic>> future;

  @override
  void initState() {
    super.initState();
    future = NoteItemWidget.resolveDependenciesCached(widget.note);
  }

  @override
  void didUpdateWidget(NoteItemWidget old) {
    super.didUpdateWidget(old);
    if (old.note.guid != widget.note.guid) {
      future = NoteItemWidget.resolveDependenciesCached(widget.note);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.note.guid.isEmpty) return const SizedBox.shrink();

    final isDark = Theme.of(context).brightness == Brightness.dark;

    NotesController notesController = context.read<NotesController>();

    final titleStyle = TextStyle(
      fontSize: 15,
      fontWeight: FontWeight.w600,
      color: isDark ? AppColors.white : AppColors.black,
    );

    final highlightStyle = titleStyle.copyWith(
      backgroundColor: Colors.yellow.withValues(alpha: 0.45),
      color: AppColors.black,
    );

    final contentStyle = TextStyle(
      fontSize: 14,
      color: isDark ? AppColors.white : AppColors.black,
      height: 1.3,
    );

    final contentHL = contentStyle.copyWith(
      backgroundColor: Colors.yellow.withValues(alpha: 0.45),
      color: AppColors.black,
    );

    // Une seule écoute de la liste des tags par build (et non dans l'arbre de widgets)
    final allTags = context.watch<TagsController>().tags;
    final noteTags = allTags.where((t) => widget.note.tagsId.contains(t.id)).toList();

    return FutureBuilder<Map<String, dynamic>>(
      future: future,
      initialData: NoteItemWidget._resolved[widget.note.guid],
      builder: (context, snapshot) {
        final pub = snapshot.data?['pub'];
        final media = snapshot.data?['media'];
        final docTitle = snapshot.data?['docTitle'] ?? '';
        // Place réservée tant que la source n'est pas connue (hauteur de carte stable)
        final showSource = pub != null || media != null || (snapshot.data == null && NoteItemWidget.hasSourceLocation(widget.note));
        final sourceFallback = widget.note.location.keySymbol ?? '';

        final noteCard = Stack(
          children: [
            Material(
              color: widget.note.getColor(context),
              child: InkWell(
                onTap: () async {
                  await showPage(
                    NotePage(
                      note: widget.note,
                      searchQuery: widget.highlightQuery,
                    ),
                  );
                  widget.onUpdated?.call();
                },
                child: Container(
                  width: double.infinity,
                  height: widget.fixedHeight,
                  padding: const EdgeInsets.symmetric(vertical: 13, horizontal: AppSpacing.s16),
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.greyC0C0C0.withValues(alpha: 0.5), width: 0.6),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: widget.fixedHeight != null
                        ? MainAxisSize.max
                        : MainAxisSize.min,
                    children: [
                      Text(widget.note.getRelativeTime(),
                          style: const TextStyle(fontSize: 10)),

                      const SizedBox(height: AppSpacing.s6),

                      /// TITRE (style respecté : gras, italique, couleur, alignement)
                      NoteRichTitle(
                        title: widget.note.title,
                        style: titleStyle,
                        highlightStyle: highlightStyle,
                        highlightQuery: widget.highlightQuery,
                      ),

                      const SizedBox(height: AppSpacing.s8),

                      /// CONTENU : mode grille = ajusté à la place restante (texte coupé, image
                      /// affichée seulement s'il y a la place) ; mode liste = note complète.
                      if (widget.fixedHeight != null)
                        Expanded(
                          child: NoteRichPreview(
                            content: widget.note.content,
                            style: contentStyle,
                            highlightStyle: contentHL,
                            highlightQuery: widget.highlightQuery,
                            fitToHeight: true,
                          ),
                        )
                      else
                        NoteRichPreview(
                          content: widget.note.content,
                          style: contentStyle,
                          highlightStyle: contentHL,
                          highlightQuery: widget.highlightQuery,
                        ),

                      const SizedBox(height: AppSpacing.s10),

                      /// TAGS
                      SizedBox(
                        height: 32,
                        child: DesktopScrollArrows(
                          builder: (context, controller) => ListView(
                            controller: controller,
                            scrollDirection: Axis.horizontal,
                            children: noteTags
                                .map((tag) => Padding(
                                      padding: const EdgeInsets.only(right: AppSpacing.s4),
                                      child: _buildTagButton(context, tag),
                                    ))
                                .toList(),
                          ),
                        ),
                      ),

                      if (showSource) ...[
                        const SizedBox(height: AppSpacing.s12),
                        const Divider(color: AppColors.greyC0C0C0, height: 1, thickness: 1),
                        const SizedBox(height: AppSpacing.s10),

                        InkWell(
                          onTap: () async {
                            final loc = widget.note.location;

                            if (loc.bookNumber != null && loc.chapterNumber != null) {
                              showChapterView(
                                context,
                                loc.keySymbol!,
                                loc.mepsLanguageId!,
                                loc.bookNumber!,
                                loc.chapterNumber!,
                                firstVerseNumber: widget.note.blockIdentifier,
                                lastVerseNumber: widget.note.blockIdentifier,
                              );
                            } 
                            else if (loc.mepsDocumentId != null) {
                              showDocumentPage(
                                context,
                                loc.mepsDocumentId!,
                                loc.mepsLanguageId!,
                                startParagraphId: widget.note.blockIdentifier,
                                endParagraphId: widget.note.blockIdentifier,
                                launchInWeb: false,
                              );
                            } 
                            else if (loc.type == 2) {
                              Media? mediaItem = await MediatorDatabase().getMediaItem(
                                keySymbol: loc.keySymbol,
                                track: loc.track,
                                documentId: loc.mepsDocumentId,
                                issueTagNumber: loc.issueTagNumber,
                                mepsLanguage: loc.mepsLanguageId,
                                isVideo: false,
                              );
                              mediaItem?.showPlayer(context);
                            } 
                            else if (loc.type == 3) {
                              Media? mediaItem = await MediatorDatabase().getMediaItem(
                                keySymbol: loc.keySymbol,
                                track: loc.track,
                                documentId: loc.mepsDocumentId,
                                issueTagNumber: loc.issueTagNumber,
                                mepsLanguage: loc.mepsLanguageId,
                                isVideo: true,
                              );

                              mediaItem?.showPlayer(context);
                            }
                          },
                          child: Row(
                            children: [
                              ImageCachedWidget(
                                imageUrl: pub?.imageSqr ??
                                    (media?.networkImageSqr ??
                                        media?.imagePath),
                                icon: pub != null
                                    ? pub.category.icon
                                    : media is Audio
                                        ? JwIcons.headphones__simple
                                        : JwIcons.video,
                                height: 30,
                                width: 30,
                              ),
                              const SizedBox(width: AppSpacing.s8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      pub != null
                                          ? docTitle.isEmpty
                                              ? pub.getShortTitle()
                                              : docTitle
                                          : media?.title ?? sourceFallback,
                                      style: TextStyle(
                                          color: isDark
                                              ? AppColors.linkBlueDark
                                              : AppColors.linkBlueLight,
                                          fontSize: 14,
                                          height: 1),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      pub != null
                                          ? docTitle.isEmpty
                                              ? pub.getSymbolAndIssue()
                                              : pub.getShortTitle()
                                          : media is Audio
                                              ? i18n()
                                                  .pub_type_audio_programs
                                              : media is Video
                                                  ? i18n().label_videos
                                                  : media?.title ?? '',
                                      style: TextStyle(
                                          fontSize: 11,
                                          height: 1,
                                          color: isDark
                                              ? AppColors.linkBlueDark
                                              : AppColors.linkBlueLight),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            // Bouton d'options en haut à droite
            PositionedDirectional(
              top: 2,
              end: 8,
              child: PopupMenuButton<String>(
                useRootNavigator: true,
                icon: Icon(JwIcons.three_dots_horizontal, size: 25, color: jwIconColor(context, isDark ? AppColors.grey8E8E8E : AppColors.grey757575)),
                padding: EdgeInsets.zero,
                itemBuilder: (buildContext) => [
                  appPopupMenuItem<String>(
                    icon: JwIcons.folder,
                    title: i18n().va_collect,
                    onTap: () => collectEntry(() async => noteCollectionData(widget.note)),
                  ),
                  ...widget.extraMenuItems,
                  // 1. Option Supprimer
                  appPopupMenuItem<String>(
                    icon: JwIcons.trash,
                    title: i18n().action_delete,
                    onTap: () {
                      notesController.removeNote(widget.note.guid);
                    },
                  ),
                  
                  // 2. Option Changer la couleur avec la grille de carrés intégrée
                  AppPopupMenuItem<String>(
                    enabled: false, // Empêche le menu de se fermer au clic sur le conteneur
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 12), // 8 en haut : décolle la grille de « Supprimer »
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 180,
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: List.generate(9, (index) {
                              return GestureDetector(
                                onTap: () {
                                  setState(() {
                                    widget.note.colorIndex = index;
                                  });
                                  notesController.changeNoteColor(widget.note.guid, 0, index);
                                  
                                  // Ferme proprement le menu root (évite de fermer la page entière)
                                  Navigator.of(context, rootNavigator: true).pop();
                                },
                                child: Container(
                                  width: 28,
                                  height: 28,
                                  decoration: BoxDecoration(
                                    color: widget.note.getIndicatorColor(context, colorId: index),
                                    border: Border.all(
                                      color: widget.note.colorIndex == index ? Colors.white : Colors.transparent,
                                      width: 2,
                                    ),
                                    borderRadius: BorderRadius.circular(0),
                                  ),
                                ),
                              );
                            }),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              )
            ),
          ],
        );

        if (widget.fixedHeight != null) {
          return ClipRect(child: noteCard);
        }

        return noteCard;
      },
    );
  }

  Widget _buildTagButton(BuildContext context, Tag tag) {
    return ElevatedButton(
      onPressed: () async {
        if (widget.tag != null && tag.id == widget.tag!.id) return;
        await showPage(TagPage(tag: tag));
        widget.onUpdated?.call();
      },
      style: ElevatedButton.styleFrom(
        shape: const StadiumBorder(), // pastille ronde (le thème Fluent met 4px sur les boutons)
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12, vertical: AppSpacing.s10),
        backgroundColor: Theme.of(context).brightness == Brightness.dark
            ? AppColors.black.withValues(alpha: 0.3)
            : AppColors.greyD8D8D8.withValues(alpha: 0.5),
        elevation: 0,
        minimumSize: Size.zero,
        visualDensity: VisualDensity.compact,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: Text(
        tag.name,
        style: TextStyle(
          fontSize: 12,
          color: Theme.of(context).brightness == Brightness.dark
              ? AppColors.linkBlueDark
              : AppColors.linkBlueLight,
        ),
      ),
    );
  }
}