import 'dart:async';

import 'package:dio/dio.dart';

import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/api/jw_api.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/uri/jworg_uri.dart';
import 'package:everary/data/databases/mediator_database.dart';
import 'package:everary/data/models/media/audio.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/models/media/video.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/widgets/image_cached_widget.dart';

typedef PickedMedia = ({String title, String url});

/// Choix d'une vidéo (ou d'un audio déjà connu de l'application) : sans recherche, les médias
/// déjà parcourus ; avec une recherche, les vidéos de jw.org.
Future<PickedMedia?> pickCollectionMedia(BuildContext context) => showAppDialog<PickedMedia>(
  context: context,
  titleText: i18n().plan_add_media,
  maxWidth: 520,
  useHorizontalPadding: true,
  content: const _MediaPicker(),
  buttons: [AppDialogButton(label: i18n().action_cancel_uppercase)],
);

typedef _Result = ({String title, String url, String image, bool audio});

class _MediaPicker extends StatefulWidget {
  const _MediaPicker();

  @override
  State<_MediaPicker> createState() => _MediaPickerState();
}

class _MediaPickerState extends State<_MediaPicker> {
  final String _language = EverarySettings().libraryLanguage.value.symbol;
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

  void _showLocal() {
    final query = _query.toLowerCase();
    _results = [
      for (final m in _local.where((m) => m.title.toLowerCase().contains(query)).take(60))
        if ((m.naturalKey ?? '').isNotEmpty)
          (
            title: m.title,
            url: JwOrgUri.mediaItem(wtlocale: _language, lank: m.naturalKey!).toString(),
            image: m.imagePath ?? m.images?.squareImageUrl ?? m.images?.wideImageUrl ?? '',
            audio: m is Audio,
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
    _debounce = Timer(const Duration(milliseconds: 500), () => _searchOnline(_query));
  }

  Future<void> _searchOnline(String query) async {
    setState(() => _loading = true);
    final response = await JwApi.jwOrgSearch(query: query, path: 'videos', langSymbol: _language, limit: 24);
    if (!mounted || query != _query) return;
    final found = <_Result>[
      for (final item in (response['results'] as List).cast<Map<String, dynamic>>())
        if (item['subtype'] == 'video' && (item['lank'] ?? '').toString().isNotEmpty)
          (
            title: (item['title'] ?? '').toString(),
            url: JwOrgUri.mediaItem(wtlocale: _language, lank: item['lank'].toString()).toString(),
            image: (item['imageUrl'] ?? '').toString(),
            audio: false,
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
    return SizedBox(
      height: 420,
      child: Column(
        children: [
          TextField(
            autofocus: true,
            onChanged: _search,
            decoration: InputDecoration(prefixIcon: const Icon(JwIcons.magnifying_glass), hintText: i18n().search_hint),
          ),
          SizedBox(height: 2, child: _loading ? const LinearProgressIndicator() : null),
          Expanded(
            child: ListView.builder(
              itemCount: _results.length,
              itemBuilder: (context, i) {
                final result = _results[i];
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(kRoundedBorderRadius),
                    child: ImageCachedWidget(imageUrl: result.image, icon: result.audio ? JwIcons.headphones__simple : JwIcons.video, width: 56, height: 56),
                  ),
                  title: Text(result.title, maxLines: 2, overflow: TextOverflow.ellipsis),
                  onTap: () => Navigator.of(context).pop((title: result.title, url: result.url)),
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
