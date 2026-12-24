import 'dart:io';

import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/data/databases/catalog_database.dart';
import 'package:everary/data/databases/history_database.dart';
import 'package:everary/data/databases/mediator_database.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/features/home/widgets/favorite_document_cover.dart';
import 'package:everary/features/home/widgets/home_section_title.dart';
import 'package:everary/features/home/widgets/whats_new_item_widget.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/widgets/image_cached_widget.dart';

/// Section de l'accueil : la dernière lecture, présentée comme une publication (couverture et titres).
class ResumeReadingSection extends StatefulWidget {
  const ResumeReadingSection({super.key});

  @override
  State<ResumeReadingSection> createState() => _ResumeReadingSectionState();
}

class _ResumeReadingSectionState extends State<ResumeReadingSection> {
  Map<String, dynamic>? _last;
  Publication? _publication;
  Media? _media;
  /// Image propre au document (publication téléchargée), comme dans les favoris.
  String? _documentImage;
  int _request = 0;

  @override
  void initState() {
    super.initState();
    HistoryDatabase.changes.addListener(_load);
    // Le catalogue doit être ouvert : on laisse le démarrage se terminer
    Future.delayed(const Duration(seconds: 2), _load);
  }

  @override
  void dispose() {
    HistoryDatabase.changes.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) return;
    final request = ++_request;
    try {
      final history = await HistoryDatabase().loadAllHistory(null);
      final last = history.firstOrNull;
      Publication? publication;
      Media? media;
      if (last != null && (last['Type'] == 'video' || last['Type'] == 'audio')) {
        media = await MediatorDatabase().getMediaItem(
          keySymbol: last['KeySymbol'] as String?,
          track: last['Track'] as int?,
          documentId: last['DocumentId'] as int?,
          issueTagNumber: last['IssueTagNumber'] as int?,
          mepsLanguage: last['MepsLanguageId'] as int?,
          isVideo: last['Type'] == 'video',
        );
      } else if (last != null && last['KeySymbol'] != null) {
        publication = await CatalogDatabase().searchPub(last['KeySymbol'] as String, (last['IssueTagNumber'] as int?) ?? 0, last['MepsLanguageId'] as int);
      }
      String? documentImage;
      final documentId = last?['DocumentId'] as int?;
      if (last?['Type'] == 'document' && publication != null && documentId != null) {
        documentImage = await resolveDocumentImagePath(publication, documentId);
      }
      // Une visite plus récente a pu relancer la lecture entre-temps
      if (mounted && request == _request) {
        setState(() {
          _last = last;
          _publication = publication;
          _media = media;
          _documentImage = documentImage;
        });
      }
    } catch (_) {
      // Sans historique lisible, la section reste simplement absente
    }
  }

  Widget _thumbnail(Map<String, dynamic> last, double size) {
    final IconData icon = switch (last['Type']) {
      'chapter' => JwIcons.bible,
      'video' => JwIcons.video,
      'audio' => JwIcons.headphones__simple,
      'datedText' => JwIcons.calendar,
      _ => JwIcons.document_text,
    };
    final path = _documentImage;
    final image = path != null
        ? Image.file(File(path), width: size, height: size, fit: BoxFit.cover)
        : null;
    final url = _publication?.imageSqr ?? _media?.images?.squareImageUrl ?? _media?.images?.squareFullSizeImageUrl ?? _media?.imagePath;
    return ClipRRect(
      borderRadius: BorderRadius.circular(kRoundedBorderRadius),
      child: image ??
          (url != null && url.isNotEmpty
              ? ImageCachedWidget(imageUrl: url, icon: icon, height: size, width: size)
              : Container(
                  width: size,
                  height: size,
                  color: Theme.of(context).brightness == Brightness.dark ? AppColors.grey4F4F4F : AppColors.grey8E8E8E,
                  child: Icon(icon, size: size * 0.5, color: AppColors.white),
                )),
    );
  }

  @override
  Widget build(BuildContext context) {
    final last = _last;
    if (last == null) return const SizedBox.shrink();
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final double padding = AppDimensions.getContentPadding();
    // Même gabarit que les lignes « Nouveautés »
    final double imageSize = whatsNewImageSize();
    final Color subtitleColor = isDark ? AppColors.greyC0C0C0 : AppColors.grey5B5B5B;
    final String publicationTitle = _media != null
        ? _media!.getCategoryName()
        : '${last['PublicationIssueTitle'] ?? ''}'.isNotEmpty
        ? '${last['PublicationIssueTitle']}'
        : '${last['PublicationTitle'] ?? ''}';
    final visited = DateTime.tryParse('${last['LastVisited'] ?? ''}');

    return Padding(
      padding: EdgeInsets.fromLTRB(padding, AppSpacing.s8, padding, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () => HistoryDatabase().showHistoryDialog(context),
            child: HomeSectionTitleRow(text: i18n().resume_title),
          ),
          const SizedBox(height: AppSpacing.s4),
          InkWell(
            onTap: () => HistoryDatabase.openHistoryItem(context, last),
            child: Padding(
              padding: const EdgeInsets.only(top: AppSpacing.s4, bottom: AppSpacing.s10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsetsDirectional.only(start: 5, end: 10),
                    child: _thumbnail(last, imageSize),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(top: 2, end: 30),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (publicationTitle.isNotEmpty)
                            Text(
                              publicationTitle.toUpperCase(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 12, color: subtitleColor),
                            ),
                          const SizedBox(height: AppSpacing.s4),
                          Text(
                            '${last['DisplayTitle'] ?? ''}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 16.5, height: 1.1, color: isDark ? AppColors.linkBlueDark : AppColors.linkBlueLight),
                          ),
                          if (visited != null) ...[
                            const SizedBox(height: AppSpacing.s4),
                            Text(timeAgo(visited), style: TextStyle(fontSize: 11, color: subtitleColor)),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
