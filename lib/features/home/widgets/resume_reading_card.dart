import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/databases/catalog_database.dart';
import 'package:everary/data/databases/history_database.dart';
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
    try {
      final history = await HistoryDatabase().loadAllHistory(null);
      final last = history.where((e) => const {'chapter', 'document'}.contains(e['Type'])).firstOrNull;
      Publication? publication;
      if (last != null && last['KeySymbol'] != null) {
        publication = await CatalogDatabase().searchPub(last['KeySymbol'] as String, (last['IssueTagNumber'] as int?) ?? 0, last['MepsLanguageId'] as int);
      }
      if (mounted) {
        setState(() {
          _last = last;
          _publication = publication;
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
    final IconData icon = last['Type'] == 'chapter' ? JwIcons.bible : JwIcons.document;
    final String publicationTitle = '${last['PublicationIssueTitle'] ?? ''}'.isNotEmpty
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
                      ImageCachedWidget(imageUrl: _publication?.imageSqr, icon: icon, height: height, width: height),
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
