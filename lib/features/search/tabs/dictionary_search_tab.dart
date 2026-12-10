import 'package:material_ui/material_ui.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:everary/core/api/dictionary_api.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/features/search/controllers/search_page_controller.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/widgets/state_widgets.dart';

class DictionarySearchTab extends StatefulWidget {
  final SearchPageController model;

  const DictionarySearchTab({super.key, required this.model});

  @override
  _DictionarySearchTabState createState() => _DictionarySearchTabState();
}

class _DictionarySearchTabState extends State<DictionarySearchTab> {
  Future<void> _launchUrl(String url) async {
    final uri = Uri.parse(url);
    await launchUrl(uri, mode: LaunchMode.inAppBrowserView);
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDarkMode ? Colors.grey.shade900 : AppColors.white;
    final shadowColor = isDarkMode
        ? AppColors.black
        : Colors.grey.withValues(alpha: 0.3);

    return FutureBuilder<List<DictionaryEntry>>(
      future: widget.model.fetchDictionary(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return getLoadingWidget(Theme.of(context).primaryColor);
        } else if (snapshot.hasError) {
          return Center(child: Text('${i18n().error_generic} : ${snapshot.error}'));
        } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
          final query = widget.model.query;
          return Center(
            child: Text(i18n().no_definition_found(query)),
          );
        }

        final entries = snapshot.data!;

        return ListView.builder(
          padding: const EdgeInsets.all(AppSpacing.s12),
          itemCount: entries.length,
          itemBuilder: (context, index) {
            final entry = entries[index];
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.s16),
              child: InkWell(
                onTap: () => _launchUrl(entry.sourceUrl),
                borderRadius: BorderRadius.circular(AppRadius.r10),
                child: Container(
                  padding: const EdgeInsets.all(AppSpacing.s16),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(AppRadius.r10),
                    border: Border.all(
                      color: isDarkMode
                          ? Colors.grey.shade800
                          : Colors.grey.shade200,
                      width: 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: shadowColor,
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Mot + langue
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            entry.word,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 20,
                              color: Theme.of(context).primaryColor,
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.s8,
                              vertical: AppSpacing.s2,
                            ),
                            decoration: BoxDecoration(
                              color: isDarkMode
                                  ? Colors.grey.shade800
                                  : Colors.grey.shade200,
                              borderRadius: BorderRadius.circular(AppRadius.r4),
                            ),
                            child: Text(
                              entry.languageName,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: isDarkMode
                                    ? AppColors.greyC0C0C0
                                    : AppColors.grey111111,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.s12),

                      // Un bloc par nature grammaticale (nom, verbe, adjectif...)
                      ...entry.meanings.map((meaning) {
                        return Padding(
                          padding: const EdgeInsets.only(
                            bottom: AppSpacing.s10,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (meaning.partOfSpeech.isNotEmpty)
                                Text(
                                  meaning.partOfSpeech,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                    color: Colors.grey.shade600,
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                              const SizedBox(height: AppSpacing.s4),
                              ...meaning.definitions
                                  .where((d) => d.definition.isNotEmpty)
                                  .take(3)
                                  .toList()
                                  .asMap()
                                  .entries
                                  .map((e) {
                                    final i = e.key;
                                    final def = e.value;
                                    return Padding(
                                      padding: const EdgeInsets.only(
                                        top: AppSpacing.s4,
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '${i + 1}. ${def.definition}',
                                            style: const TextStyle(
                                              fontSize: 15,
                                            ),
                                          ),
                                          if (def.example != null &&
                                              def.example!.isNotEmpty)
                                            Padding(
                                              padding: const EdgeInsets.only(
                                                top: AppSpacing.s2,
                                                left: AppSpacing.s12,
                                              ),
                                              child: Text(
                                                '« ${def.example} »',
                                                style: TextStyle(
                                                  fontSize: 13,
                                                  color: Colors.grey.shade500,
                                                  fontStyle: FontStyle.italic,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    );
                                  }),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
