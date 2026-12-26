import 'package:everary/shared/widgets/dialog_search_field.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/features/jwhub/jwhub_docs.dart';
import 'package:everary/features/jwhub/jwhub_docs_api.dart';
import 'package:everary/features/jwhub/jwhub_docs_page.dart';
import 'package:everary/features/jwhub/jwhub_files.dart';
import 'package:everary/features/study/collections_page.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/messages.dart';
import 'package:everary/shared/widgets/state_widgets.dart';

void addJwDocsToCollection(BuildContext context, {required String url, required String title}) {
  final lank = jwDocsLank(url);
  addToCollection(context, {
    'kind': 'text',
    'title': title,
    'text': '',
    'url': lank == null ? url : jwDocsLink(lank, jwDocsLanguage(url)),
  });
}

/// Fenêtre « Langues » : la liste vient de docs.jw.org.
Future<void> showJwDocsLanguages(BuildContext context, {required String url, required String title, String menuTitle = '', required int categoryId, int attributeId = 0}) {
  return showDialog(
    context: context,
    builder: (_) => _LanguagesDialog(url: url, title: title, menuTitle: menuTitle, categoryId: categoryId, attributeId: attributeId, parent: context),
  );
}

class _LanguagesDialog extends StatefulWidget {
  final String url;
  final String title;
  final String menuTitle;
  final int categoryId;
  final int attributeId;

  /// Contexte de la page qui reste après la fermeture de la fenêtre.
  final BuildContext parent;

  const _LanguagesDialog({required this.url, required this.title, required this.menuTitle, required this.categoryId, required this.attributeId, required this.parent});

  @override
  State<_LanguagesDialog> createState() => _LanguagesDialogState();
}

class _LanguagesDialogState extends State<_LanguagesDialog> {
  late final String _lank = jwDocsLank(widget.url) ?? '';
  late final Future<List<Map>> _languages = _load();
  String _query = '';
  final TextEditingController _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  /// Page lue (cachée) pour y chercher les fichiers d'une langue.
  String? _downloading;

  Future<List<Map>> _load() async {
    final response = await jwDocsGet('/apis/content/v2/$_lank/languages?translatedNamesLang=${jwDocsLanguage(widget.url)}');
    final languages = (response['languages'] as List).cast<Map>();
    // Les langues où la publication existe d'abord
    return [...languages.where((l) => l['lank'] != null), ...languages.where((l) => l['lank'] == null)];
  }

  String _linkOf(Map language) => jwDocsLink(language['lank'] as String, language['languageCode'] as String);

  void _open(Map language) {
    Navigator.of(context).pop();
    openJwDocs(widget.parent, title: widget.title, url: _linkOf(language), icon: JwIcons.publications_pile, categoryId: widget.categoryId, attributeId: widget.attributeId);
  }

  void _download(JwDocsData data) {
    final link = _downloading!;
    setState(() => _downloading = null);
    if (data.files.isEmpty) {
      showBottomMessage(i18n().message_no_content);
      return;
    }
    Navigator.of(context).pop();
    showJwDownloadDialog(widget.parent, data.files, title: data.title, code: data.code, categoryId: widget.categoryId, attributeId: widget.attributeId, pageUrl: link);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Dialog(
      insetPadding: const EdgeInsets.all(AppSpacing.s20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560, maxHeight: 720),
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.s16),
              child: FutureBuilder<List<Map>>(
                future: _languages,
                builder: (context, snapshot) {
                  final all = snapshot.data;
                  final query = _query.trim().toLowerCase();
                  final shown = [
                    for (final l in all ?? const <Map>[])
                      if (query.isEmpty || '${l['name']} ${l['vernacularName']}'.toLowerCase().contains(query)) l,
                  ];
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(children: [
                        Expanded(child: Text(i18n().action_languages, style: theme.textTheme.titleLarge)),
                        IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.of(context).pop()),
                      ]),
                      if (widget.menuTitle.isNotEmpty) Text(widget.menuTitle, style: theme.textTheme.bodySmall),
                      Text(widget.title, style: TextStyle(color: theme.primaryColor)),
                      const SizedBox(height: AppSpacing.s8),
                      DialogSearchField(
                        controller: _search,
                        hintText: i18n().search_prompt_languages(all?.length ?? 0),
                        useHorizontalPadding: false,
                        onChanged: (value) => setState(() => _query = value),
                      ),
                      Expanded(
                        child: all == null
                            ? snapshot.hasError
                                ? Center(child: Text(i18n().message_no_content))
                                : getLoadingWidget(theme.primaryColor)
                            : ListView.builder(
                                itemCount: shown.length,
                                itemBuilder: (context, index) {
                                  final language = shown[index];
                                  final available = language['lank'] != null;
                                  final info = (language['additionalInfo'] as List? ?? const []).join(' · ');
                                  return ListTile(
                                    enabled: available,
                                    title: Text('${language['name']}'),
                                    subtitle: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text('${language['vernacularName']}'),
                                        if (info.isNotEmpty) Text(info, style: const TextStyle(fontStyle: FontStyle.italic, fontSize: 12)),
                                      ],
                                    ),
                                    trailing: available
                                        ? IconButton(
                                            icon: const Icon(JwIcons.cloud_arrow_down),
                                            tooltip: i18n().action_download,
                                            onPressed: () => setState(() => _downloading = _linkOf(language)),
                                          )
                                        : null,
                                    onTap: available ? () => _open(language) : null,
                                  );
                                },
                              ),
                      ),
                    ],
                  );
                },
              ),
            ),
            if (_downloading != null) ...[
              Positioned(
                left: 0,
                top: 0,
                width: 1,
                height: 1,
                child: JwDocsFetcher(
                  key: ValueKey(_downloading),
                  url: _downloading!,
                  onData: _download,
                  onBlocked: () {
                    setState(() => _downloading = null);
                    showBottomMessage(i18n().message_no_content);
                  },
                ),
              ),
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => _downloading = null),
                  child: getLoadingWidget(theme.primaryColor),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
