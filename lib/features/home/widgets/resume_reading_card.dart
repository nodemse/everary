import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/databases/catalog_database.dart';
import 'package:everary/data/databases/history_database.dart';
import 'package:everary/data/databases/mediator_database.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/features/home/widgets/home_section_title.dart';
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
      // Une visite plus récente a pu relancer la lecture entre-temps
      if (mounted && request == _request) {
        setState(() {
          _last = last;
          _publication = publication;
          _media = media;
        });
      }
    } catch (_) {
      // Sans historique lisible, la section reste simplement absente
    }
  }

  @override
  Widget build(BuildContext context) {
    final last = _last;
    if (last == null) return const SizedBox.shrink();
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final bool jw = EverarySettings().isNewDesign;
    final double padding = AppDimensions.getContentPadding();
    final double height = AppDimensions.itemHeight();
    final IconData icon = switch (last['Type']) {
      'chapter' => JwIcons.bible,
      'video' => JwIcons.video,
      'audio' => JwIcons.headphones__simple,
      'datedText' => JwIcons.calendar,
      _ => JwIcons.document,
    };
    final String publicationTitle = _media != null
        ? _media!.getCategoryName()
        : '${last['PublicationIssueTitle'] ?? ''}'.isNotEmpty
        ? '${last['PublicationIssueTitle']}'
        : '${last['PublicationTitle'] ?? ''}';

    return Padding(
      padding: EdgeInsets.fromLTRB(padding, AppSpacing.s8, padding, AppSpacing.s8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => HistoryDatabase().showHistoryDialog(context),
            child: HomeSectionTitleRow(text: i18n().resume_title),
          ),
          const SizedBox(height: AppSpacing.s4),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Material(
              color: jw ? Colors.transparent : (isDark ? AppColors.grey292929 : AppColors.white),
              child: InkWell(
                onTap: () => HistoryDatabase.openHistoryItem(context, last),
                child: SizedBox(
                  height: height,
                  child: Row(
                    children: [
                      ImageCachedWidget(imageUrl: _publication?.imageSqr ?? _media?.images?.squareImageUrl ?? _media?.images?.squareFullSizeImageUrl ?? _media?.imagePath, icon: icon, height: height, width: height),
                      const SizedBox(width: AppSpacing.s10),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${last['DisplayTitle'] ?? ''}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 15,
                                height: 1.15,
                                color: jw ? (isDark ? AppColors.linkBlueDark : AppColors.linkBlueLight) : (isDark ? AppColors.white : AppColors.black),
                              ),
                            ),
                            if (publicationTitle.isNotEmpty) ...[
                              const SizedBox(height: AppSpacing.s4),
                              Text(
                                publicationTitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 11, color: isDark ? AppColors.greyC0C0C0 : AppColors.grey5B5B5B),
                              ),
                            ],
                          ],
                        ),
                      ),
                      Icon(JwIcons.chevron_right, color: Theme.of(context).secondaryHeaderColor),
                      const SizedBox(width: AppSpacing.s8),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
