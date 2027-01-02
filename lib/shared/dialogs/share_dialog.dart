import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart';

import 'package:everary/app/services/system/rear_display_service.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/uri/jworg_uri.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/data/jwpub/jwpub_export.dart';
import 'package:everary/data/models/media/audio.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/features/document/models/document.dart'; // adapte si le chemin diffère
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart'; // adapte si le chemin diffère
import 'package:everary/shared/dialogs/messages.dart';
import 'package:everary/shared/dialogs/qr_code_dialog.dart';
import 'package:everary/shared/widgets/image_cached_widget.dart'; // adapte si le chemin diffère

// ─────────────────────────────────────────────────────────────────────────────
// Libellés FR en dur (aucune clé i18n n'existe encore pour ces textes)
// ─────────────────────────────────────────────────────────────────────────────
const String _kShareLink = 'Partager le lien';
const String _kCopyLink = 'Copier le lien';
const String _kQrCode = 'Code QR';
const String _kShareVia = 'Partager via…';
const String _kExportFiles = 'Exporter les fichiers';
const String _kPublication = 'Publication';
const String _kVideo = 'Vidéo';
const String _kAudio = 'Audio';
const String _kLinkCopied = 'Lien copié';
const String _kParagraph = 'Paragraphe';

/// Une ligne de la section « Exporter les fichiers ».
class ShareExportOption {
  final String label; // ex : Publication
  final String subtitle; // ex : JWPUB · 3 Mo
  final IconData icon;
  final Future<void> Function() onTap;

  const ShareExportOption({
    required this.label,
    required this.subtitle,
    required this.onTap,
    this.icon = JwIcons.document_text,
  });
}

String _joinInfo(String type, int size) {
  return size <= 0 ? type : '$type · ${formatFileSize(size)}';
}

// ─────────────────────────────────────────────────────────────────────────────
// Dialog générique
// ─────────────────────────────────────────────────────────────────────────────

/// Dialog de partage. La section « Exporter les fichiers » n'apparaît que si
/// [exports] n'est pas vide ; la section lien n'apparaît que si [link] n'est pas vide.
///
/// [id] : identifiant du paragraphe (optionnel). S'il est renseigné, il est
/// indiqué dans l'en-tête du dialog pour montrer que le lien cible ce paragraphe.
Future<void> showShareDialog(
  BuildContext context, {
  required String title,
  String? subtitle,
  String? imageUrl,
  IconData icon = JwIcons.document_text,
  required String link,
  String? qrImagePath,
  int? id,
  List<ShareExportOption> exports = const [],
}) {
  return showAppDialog(
    context: context,
    useHorizontalPadding: true,
    adaptHeightToContent: true,
    titleText: i18n().action_share,
    content: _ShareDialogContent(
      title: title,
      subtitle: subtitle,
      imageUrl: imageUrl,
      icon: icon,
      link: link,
      qrImagePath: qrImagePath,
      id: id,
      exports: exports,
    ),
    buttons: [
      AppDialogButton(label: i18n().action_close_upper),
    ],
  );
}

class _ShareDialogContent extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? imageUrl;
  final IconData icon;
  final String link;
  final String? qrImagePath;
  final int? id;
  final List<ShareExportOption> exports;

  const _ShareDialogContent({
    required this.title,
    required this.subtitle,
    required this.imageUrl,
    required this.icon,
    required this.link,
    required this.qrImagePath,
    required this.id,
    required this.exports,
  });

  @override
  Widget build(BuildContext context) {
    const double imageSize = 56;
    final bool hasImage = imageUrl != null && imageUrl!.isNotEmpty;

    // Le défilement (paysage…) est géré par showAppDialog (adaptHeightToContent)
    return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── En-tête : image + titre ──
          Row(
            children: [
              if (hasImage) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: ImageCachedWidget(
                    imageUrl: imageUrl!,
                    icon: icon,
                    height: imageSize,
                    width: imageSize,
                  ),
                ),
                const SizedBox(width: 12),
              ] else ...[
                // Pas d'image : on affiche l'icône à la place, dans une vignette de même taille
                Container(
                  width: imageSize,
                  height: imageSize,
                  decoration: BoxDecoration(
                    color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF3A3A3A) : const Color(0xFFE0E0E0),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Icon(icon, size: 28, color: Theme.of(context).brightness == Brightness.dark ? Colors.white70 : Colors.black54),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (subtitle != null && subtitle!.isNotEmpty)
                      Text(subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
                    Text(title, maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                    if (id != null)
                      Text('$_kParagraph $id', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
                  ],
                ),
              ),
            ],
          ),

          // ── Section : lien ──
          if (link.isNotEmpty) ...[
            const SizedBox(height: 20),
            const _SectionTitle(_kShareLink),
            _ShareTile(
              icon: JwIcons.link, // adapte si l'icône a un autre nom
              label: _kCopyLink,
              onTap: () async {
                await Clipboard.setData(ClipboardData(text: link));
                if (context.mounted) Navigator.of(context).pop();
                showBottomMessage(_kLinkCopied);
              },
            ),
            _ShareTile(
              icon: JwIcons.qr_code,
              label: _kQrCode,
              onTap: () async {
                final BuildContext parent = Navigator.of(context).context;
                Navigator.of(context).pop();
                showQrCodeDialog(parent, title, link, imagePath: qrImagePath);
              },
            ),
            // Option pour afficher le QR sur l'écran arrière (Xiaomi 18 Pro)
            if (isMobile() && RearDisplayService.instance.isAvailable && false)
              _ShareTile(
                icon: Icons.phone_android,
                label: 'QR sur écran arrière',
                onTap: () async {
                  await RearDisplayService.instance.showQrCode(link, label: title);
                  if (context.mounted) Navigator.of(context).pop();
                  showBottomMessage('QR affiché sur l\'écran arrière');
                },
              ),
            _ShareTile(
              icon: JwIcons.share,
              label: _kShareVia,
              onTap: () async {
                Navigator.of(context).pop();
                SharePlus.instance.share(ShareParams(title: title, uri: Uri.tryParse(link)));
              },
            ),
          ],

          // ── Section : fichiers (uniquement si téléchargé) ──
          if (exports.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 12),
            const _SectionTitle(_kExportFiles),
            for (final option in exports) _ExportTile(option: option),
          ],
        ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Text(text, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
      );
}

class _ShareTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? subtitle;
  final VoidCallback onTap;
  final bool busy;

  const _ShareTile({required this.icon, required this.label, required this.onTap, this.subtitle, this.busy = false});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: busy ? null : onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            SizedBox(
              width: 24,
              height: 24,
              child: busy ? const CircularProgressIndicator(strokeWidth: 2) : Icon(icon, size: 22),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: const TextStyle(fontSize: 15)),
                  if (subtitle != null && subtitle!.isNotEmpty)
                    Text(subtitle!, style: const TextStyle(fontSize: 12)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Ligne d'export avec indicateur de chargement (le zip d'un .jwpub peut prendre quelques secondes).
class _ExportTile extends StatefulWidget {
  final ShareExportOption option;
  const _ExportTile({required this.option});

  @override
  State<_ExportTile> createState() => _ExportTileState();
}

class _ExportTileState extends State<_ExportTile> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    return _ShareTile(
      icon: widget.option.icon,
      label: widget.option.label,
      subtitle: widget.option.subtitle,
      busy: _busy,
      onTap: () async {
        setState(() => _busy = true);
        try {
          await widget.option.onTap();
        } finally {
          if (mounted) setState(() => _busy = false);
        }
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Raccourcis : publication, média, document
// ─────────────────────────────────────────────────────────────────────────────

Future<void> showPublicationShareDialog(BuildContext context, Publication pub) {
  final bool canExport = pub.isDownloadedNotifier.value && pub.path != null;

  return showShareDialog(
    context,
    title: pub.getTitle(),
    imageUrl: pub.imageSqr ?? '',
    icon: pub.category.icon,
    link: pub.shareLink(hide: true),
    qrImagePath: pub.isDownloadedNotifier.value ? pub.imageSqr ?? pub.networkImageSqr : pub.networkImageSqr,
    exports: canExport
        ? [
            ShareExportOption(
              label: _kPublication,
              subtitle: _joinInfo('JWPUB', pub.size),
              onTap: () async {
                final result = await jwpubForSharing(pub);
                if (result == null) {
                  showBottomMessage('Impossible de créer le fichier JWPUB');
                  return;
                }
                if (!result.signed) showBottomMessage('Fichier JWPUB partagé sans signature officielle');
                await SharePlus.instance.share(ShareParams(title: pub.getTitle(), files: [XFile(result.file.path)]));
              },
            ),
          ]
        : const [],
  );
}

/// [ts] : position de lecture (ex. depuis le lecteur) pour partager le lien à ce moment précis.
Future<void> showMediaShareDialog(BuildContext context, Media media, {String? ts}) async {
  final String naturalKey = await media.getNaturalKey();
  final String wtlocale = media.mepsLanguage.symbol;

  String link = '';
  if (naturalKey.isNotEmpty) {
    link = (ts == null
            ? JwOrgUri.mediaItem(wtlocale: wtlocale, lank: naturalKey)
            : JwOrgUri.mediaItem(wtlocale: wtlocale, lank: naturalKey, ts: ts))
        .toString();
  }

  final bool isAudio = media is Audio;
  final String imageUrl = media.imagePath ??
      media.images?.squareImageUrl ??
      media.images?.squareFullSizeImageUrl ??
      media.images?.wideImageUrl ??
      media.images?.wideFullSizeImageUrl ??
      '';

  final String? filePath = media.filePath;
  final bool canExport = media.isDownloadedNotifier.value && filePath != null && filePath.isNotEmpty;
  final String ext = canExport ? p.extension(filePath).replaceFirst('.', '').toUpperCase() : '';

  if (!context.mounted) return;
  return showShareDialog(
    context,
    title: media.title,
    subtitle: media.getCategoryName(),
    imageUrl: imageUrl,
    icon: isAudio ? JwIcons.headphones : JwIcons.video, // adapte aux noms réels de JwIcons
    link: link,
    exports: canExport
        ? [
            ShareExportOption(
              label: isAudio ? _kAudio : _kVideo,
              subtitle: _joinInfo(ext.isEmpty ? (isAudio ? 'MP3' : 'MP4') : ext, media.fileSize ?? 0),
              onTap: () async {
                await SharePlus.instance.share(
                  ShareParams(title: media.title, files: [XFile(filePath)]),
                );
              },
            ),
          ]
        : const [],
  );
}

/// Un document n'a que la section lien (pas d'export de fichier).
/// [id] : identifiant du paragraphe ou du verset, pour partager un lien ciblé.
Future<void> showDocumentShareDialog(BuildContext context, Document document, {int? id}) {
  // Pour les versets bibliques, on affiche le titre avec le numéro de verset (ex: "Matthieu 24:14")
  final String title;
  final int? displayId;

  if (document.isBibleChapter() && id != null) {
    // Format "Matthieu 24:14" au lieu de "Matthieu 24" + "paragraphe 14"
    title = '${document.getDisplayTitle()}:$id';
    displayId = null; // Ne pas afficher "paragraphe" en plus
  } else {
    title = document.getDisplayTitle();
    displayId = id;
  }

  return showShareDialog(
    context,
    title: title,
    subtitle: document.publication.getTitle(),
    imageUrl: document.getImagePath() ?? document.publication.imageSqr ?? '',
    icon: document.publication.category.icon,
    link: document.share(hide: true, id: id),
    id: displayId,
  );
}