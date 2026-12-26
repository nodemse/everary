import 'dart:async';

import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/api/jw_api.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/uri/jworg_uri.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/data/databases/mediator_database.dart';
import 'package:everary/data/models/media/audio.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/models/media/video.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/widgets/dialog_search_field.dart';
import 'package:everary/shared/widgets/image_cached_widget.dart';
import 'package:everary/shared/widgets/media_duration_badge.dart';

typedef PickedMedia = ({String title, String url});

/// Choix d'une vidéo ou d'un audio : sans recherche, les médias déjà parcourus ; avec une recherche,
/// les vidéos et les audios de jw.org.
Future<PickedMedia?> pickCollectionMedia(BuildContext context) => showAppDialog<PickedMedia>(
  context: context,
  titleText: i18n().plan_add_media,
  content: const _MediaPicker(),
  buttons: [AppDialogButton(label: i18n().action_cancel_uppercase)],
);

typedef _Result = ({String title, String url, String image, bool audio, String duration});

class _MediaPicker extends StatefulWidget {
  const _MediaPicker();

  @override
  State<_MediaPicker> createState() => _MediaPickerState();
}

class _MediaPickerState extends State<_MediaPicker> {
  final String _language = EverarySettings().libraryLanguage.value.symbol;
  final TextEditingController _controller = TextEditingController();
  List<Media> _local = [];
  List<_Result> _results = [];
  Timer? _debounce;
  String _query = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadLocal();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _loadLocal() async {
    final medias = await MediatorDatabase().getAllMedias(languageSymbol: _language);
    if (!mounted) return;
    setState(() {
      // Les vidéos d'abord, les plus récentes en tête
      _local = medias
        ..sort((a, b) {
          if ((a is Video) != (b is Video)) return a is Video ? -1 : 1;
          return (b.firstPublished ?? '').toString().compareTo((a.firstPublished ?? '').toString());
        });
      if (_query.isEmpty) _showLocal();
      _loading = false;
    });
  }

  String _url(String lank) => JwOrgUri.mediaItem(wtlocale: _language, lank: lank).toString();

  void _showLocal() {
    final query = _query.toLowerCase();
    final seen = <String>{};
    _results = [
      for (final m in _local.where((m) => m.title.toLowerCase().contains(query)).take(80))
        // Le même média est rangé dans plusieurs rubriques : une seule ligne
        if ((m.naturalKey ?? '').isNotEmpty && seen.add('${m.title}|${m.duration.round()}|${m is Audio}'))
          (
            title: m.title,
            url: _url(m.naturalKey!),
            image: m.imagePath ?? m.images?.squareImageUrl ?? m.images?.wideImageUrl ?? '',
            audio: m is Audio,
            duration: formatDuration(m.duration),
          ),
    ];
  }

  void _search(String text) {
    _debounce?.cancel();
    setState(() {
      _query = text.trim();
      _showLocal();
    });
    if (_query.length < 3) return;
    _loading = true;
    _debounce = Timer(const Duration(milliseconds: 500), () => _searchOnline(_query));
  }

  Future<void> _searchOnline(String query) async {
    setState(() => _loading = true);
    final responses = await Future.wait([
      for (final path in const ['videos', 'audio']) JwApi.jwOrgSearch(query: query, path: path, langSymbol: _language, limit: 24),
    ]);
    if (!mounted || query != _query) return;
    final seen = <String>{};
    final found = <_Result>[
      for (var i = 0; i < responses.length; i++)
        for (final item in (responses[i]['results'] as List).cast<Map<String, dynamic>>())
          if ((item['lank'] ?? '').toString().isNotEmpty && seen.add('${item['lank']}'))
            (
              title: (item['title'] ?? '').toString(),
              url: _url(item['lank'].toString()),
              image: (item['imageUrl'] ?? '').toString(),
              audio: i == 1,
              duration: (item['duration'] ?? '').toString(),
            ),
    ];
    setState(() {
      // Hors ligne : la liste locale reste affichée
      if (found.isNotEmpty) _results = found;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final Color titleColor = Theme.of(context).brightness == Brightness.dark ? AppColors.linkBlueDark : AppColors.linkBlueLight;
    return SizedBox(
      height: 420,
      child: Column(
        children: [
          DialogSearchField(controller: _controller, hintText: i18n().search_hint, onChanged: _search),
          SizedBox(height: 2, child: _loading ? const LinearProgressIndicator() : null),
          Expanded(
            child: _results.isEmpty && !_loading
                ? Center(child: Text(i18n().no_results))
                : ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: AppSpacing.s4),
              itemCount: _results.length,
              itemBuilder: (context, i) {
                final result = _results[i];
                return InkWell(
                  onTap: () => Navigator.of(context).pop((title: result.title, url: result.url)),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.s4),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(kRoundedBorderRadius),
                          child: Stack(
                            children: [
                              ImageCachedWidget(
                                imageUrl: result.image,
                                icon: result.audio ? JwIcons.headphones__simple : JwIcons.video,
                                width: 64,
                                height: 64,
                              ),
                              PositionedDirectional(
                                top: 0,
                                start: 0,
                                child: MediaDurationBadge(label: result.duration, audio: result.audio),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.s10),
                        Expanded(
                          child: Text(
                            result.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: titleColor, fontSize: 15),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
/// Vidéo d'un lien jw.org : celle déjà connue de l'application, sinon celle annoncée en ligne.
Future<Media?> resolveMediaLink(String lank, String wtlocale) async {
  final local = await MediatorDatabase().getMediaItemFromLank(lank, wtlocale);
  if (local != null) return local;
  final response = await JwApi.httpGet(JwApi.getMediaUrl(wtlocale, lank), responseType: ResponseType.json);
  if (response.statusCode != 200) return null;
  final data = (response.data['media'] as List?)?.firstOrNull as Map<String, dynamic>?;
  if (data == null || data['type'] == 'audio') return null;
  final files = data['files'] as List? ?? const [];
  if (files.isEmpty) return null;
  final images = data['images'] as Map<String, dynamic>?;
  return Video.fromJson(json: {
    'MepsLanguage': wtlocale,
    'Title': data['title'] ?? '',
    'Duration': data['duration'] ?? 0,
    'FirstPublished': data['firstPublished'] ?? '',
    'NaturalKey': data['languageAgnosticNaturalKey'] ?? lank,
    'FileUrl': files.last['progressiveDownloadURL'] ?? '',
    'ImagePath': images?['sqr']?['lg'] ?? images?['sqr']?['md'] ?? images?['lsr']?['md'] ?? '',
  });
}
