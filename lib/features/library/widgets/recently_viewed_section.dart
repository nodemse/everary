import 'dart:io';

import 'package:everary/shared/widgets/everary_ui.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/core/utils/string_utils.dart';
import 'package:everary/data/databases/catalog_database.dart';
import 'package:everary/data/databases/history_database.dart';
import 'package:everary/data/databases/mediator_database.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/confirm_dialog.dart';
import 'package:everary/shared/widgets/app_popup_menu_item.dart';
import 'package:everary/shared/widgets/image_cached_widget.dart';

/// « Consultés récemment » comme JW Library : l'historique groupé par jour, le plus récent
/// d'abord, avec vignette, publication, titre, état de téléchargement, langue et menu « ⋯ ».
/// Sert à la page Bibliothèque et à la fenêtre ouverte depuis les barres de titre.
class RecentlyViewedList extends StatefulWidget {
  const RecentlyViewedList({super.key, this.header, this.bottomBarIndex, this.max = 30, this.onOpen});

  /// Titre de la section ; absent dans la fenêtre, qui a déjà le sien.
  final Widget? header;
  final int? bottomBarIndex;
  final int max;

  /// Remplace l'ouverture directe (la fenêtre doit d'abord se fermer).
  final ValueChanged<Map<String, dynamic>>? onOpen;

  @override
  State<RecentlyViewedList> createState() => _RecentlyViewedListState();
}

class _RecentlyViewedListState extends State<RecentlyViewedList> {
  List<Map<String, dynamic>> _items = const [];

  @override
  void initState() {
    super.initState();
    HistoryDatabase.changes.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    HistoryDatabase.changes.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final history = await HistoryDatabase().loadAllHistory(widget.bottomBarIndex);
    if (mounted) setState(() => _items = history.take(widget.max).toList());
  }

  String _dayLabel(DateTime date) {
    final today = DateTime.now();
    final days = DateTime(date.year, date.month, date.day).difference(DateTime(today.year, today.month, today.day)).inDays;
    if (days == 0) return i18n().day_today;
    return capitalize(DateFormat.yMMMMd(getSafeLocale()).format(date));
  }

  @override
  Widget build(BuildContext context) {
    if (_items.isEmpty) return const SizedBox.shrink();

    final grouped = <String, List<Map<String, dynamic>>>{};
    for (final item in _items) {
      final date = DateTime.tryParse(item['LastVisited'] ?? '')?.toLocal();
      grouped.putIfAbsent(date == null ? '' : _dayLabel(date), () => []).add(item);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ?widget.header,
        for (final entry in grouped.entries) ...[
          _daySeparator(context, entry.key),
          for (final item in entry.value) _HistoryTile(key: ValueKey(item['HistoryId']), item: item, onOpen: widget.onOpen),
        ],
      ],
    );
  }

  Widget _daySeparator(BuildContext context, String label) {
    final Color color = subduedColor(context);
    final Widget line = Expanded(child: Divider(color: color, height: 1, thickness: 0.6));
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s12),
      child: Row(
        children: [
          line,
          Padding(padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16), child: Text(label, style: TextStyle(fontSize: 14, color: color))),
          line,
        ],
      ),
    );
  }
}

class _HistoryTile extends StatefulWidget {
  const _HistoryTile({super.key, required this.item, this.onOpen});

  final Map<String, dynamic> item;
  final ValueChanged<Map<String, dynamic>>? onOpen;

  @override
  State<_HistoryTile> createState() => _HistoryTileState();
}

class _HistoryTileState extends State<_HistoryTile> {
  static const double _thumb = 64;

  Publication? _publication;
  String? _mediaImage;

  Map<String, dynamic> get item => widget.item;
  bool get _isMedia => item['Type'] == 'video' || item['Type'] == 'audio';

  @override
  void initState() {
    super.initState();
    _resolve();
  }

  Future<void> _resolve() async {
    if (_isMedia) {
      final media = await MediatorDatabase().getMediaItem(
        keySymbol: item['KeySymbol'] as String?,
        track: item['Track'] as int?,
        documentId: item['DocumentId'] as int?,
        issueTagNumber: item['IssueTagNumber'] as int?,
        mepsLanguage: item['MepsLanguageId'],
        isVideo: item['Type'] == 'video',
      );
      if (mounted) setState(() => _mediaImage = media?.imagePath);
      return;
    }
    final String? symbol = item['KeySymbol'] as String?;
    if (symbol == null) return;
    final publication = await CatalogDatabase().searchPub(symbol, item['IssueTagNumber'] as int? ?? 0, item['MepsLanguageId']);
    if (mounted) setState(() => _publication = publication);
  }

  Widget _image(String? path, IconData fallback) {
    final Widget placeholder = ColoredBox(color: AppColors.coverPlaceholder, child: Icon(fallback, color: AppColors.white, size: 30));
    if (path == null || path.isEmpty) return placeholder;
    if (path.startsWith('http')) return ImageCachedWidget(imageUrl: path, icon: fallback, width: _thumb, height: _thumb);
    return Image.file(File(path), fit: BoxFit.cover, cacheWidth: 192, errorBuilder: (_, _, _) => placeholder);
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color muted = subduedColor(context);
    final Publication? publication = _publication;
    final String? local = publication?.imageSqr;
    final String? image = _isMedia ? _mediaImage : (local != null && File(local).existsSync() ? local : publication?.networkImageSqr);

    final String source = item['Type'] == 'video'
        ? i18n().label_videos
        : item['Type'] == 'audio'
            ? i18n().pub_type_audio_programs
            : '${item['PublicationIssueTitle'] ?? item['PublicationTitle'] ?? publication?.getShortTitle() ?? item['KeySymbol'] ?? ''}';

    return Directionality(
      textDirection: item['IsRTL'] == 1 ? TextDirection.rtl : TextDirection.ltr,
      child: InkWell(
        onTap: () => widget.onOpen != null ? widget.onOpen!(item) : HistoryDatabase.openHistoryItem(context, item),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.s8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.r4),
                child: SizedBox(width: _thumb, height: _thumb, child: _image(image, HistoryDatabase().getIcon(item, publication))),
              ),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(source, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, height: 1.3, color: muted)),
                    Text(
                      '${item['DisplayTitle'] ?? ''}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 16, height: 1.3, color: isDark ? AppColors.linkBlueDark : AppColors.linkBlueLight),
                    ),
                    _status(publication, muted),
                  ],
                ),
              ),
              _menu(context, publication),
            ],
          ),
        ),
      ),
    );
  }

  /// Icône d'état (téléchargée, à mettre à jour, en ligne) puis la langue.
  Widget _status(Publication? publication, Color muted) {
    final String language = '${item['LanguageVernacularName'] ?? ''}';
    Widget row(IconData? icon) => Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[Icon(icon, size: 13, color: muted), Text(' · ', style: TextStyle(fontSize: 12, color: muted))],
              Flexible(child: Text(language, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: muted))),
            ],
          ),
        );
    if (publication == null) return row(null);
    return ListenableBuilder(
      listenable: Listenable.merge([publication.isDownloadedNotifier, publication.hasUpdateNotifier]),
      builder: (context, _) => row(publication.hasUpdateNotifier.value
          ? JwIcons.arrows_circular
          : publication.isDownloadedNotifier.value
              ? JwIcons.device_check__fill
              : JwIcons.cloud__fill),
    );
  }

  Widget _menu(BuildContext context, Publication? publication) {
    return PopupMenuButton<void>(
      icon: const Icon(JwIcons.three_dots_horizontal, size: 20),
      useRootNavigator: true,
      itemBuilder: (_) => [
        if (publication != null && publication.hasUpdateNotifier.value)
          appPopupMenuItem<void>(icon: JwIcons.arrows_circular, title: 'Mettre à jour', onTap: () => publication.update(context)),
        if (publication != null && !publication.isDownloadedNotifier.value)
          appPopupMenuItem<void>(icon: JwIcons.cloud_arrow_down, title: 'Télécharger', onTap: () => publication.download(context)),
        if (publication != null && publication.isDownloadedNotifier.value)
          appPopupMenuItem<void>(icon: JwIcons.trash, title: 'Supprimer le téléchargement', onTap: () => _confirmRemoveDownload(publication)),
        if (publication != null) appPopupMenuItem<void>(icon: JwIcons.share, title: i18n().action_share, onTap: () => publication.shareLink()),
        appPopupMenuItem<void>(
          icon: JwIcons.x,
          title: i18n().action_delete,
          onTap: () => HistoryDatabase().deleteHistory(item['HistoryId'] as int),
        ),
      ],
    );
  }

  void _confirmRemoveDownload(Publication publication) => showConfirmDialog(
        context,
        title: 'Supprimer le téléchargement',
        content: publication.getTitle(),
        confirmText: i18n().action_delete,
        onConfirm: () async => publication.remove(),
      );
}
