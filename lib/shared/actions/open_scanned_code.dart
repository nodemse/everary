import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/system/deeplink_service.dart';
import 'package:everary/core/uri/uri_handler.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';

/// Contenu d'un code QR : ouvert dans l'application quand elle sait l'afficher (jw.org, Everary),
/// sinon dans le navigateur ou l'application concernée ; un simple texte est affiché et copiable.
Future<void> openScannedCode(BuildContext context, String data) async {
  final String text = data.trim();
  final Uri? uri = Uri.tryParse(text.startsWith('www.') ? 'https://$text' : text);

  if (uri != null && uri.hasScheme) {
    final String host = uri.host.toLowerCase();
    if (uri.scheme == 'everary' || host == 'jw.org' || host == 'www.jw.org') {
      await DeeplinkService().handleIncomingUri(uri);
      return;
    }
    if (await openInBrowser(uri)) return;
  }
  if (!context.mounted) return;
  await showAppDialog<void>(
    context: context,
    titleText: i18n().action_scan_qr_code,
    useHorizontalPadding: true,
    content: SelectableText(text),
    buttons: [
      AppDialogButton(label: i18n().action_copy, onPressed: (_) => Clipboard.setData(ClipboardData(text: text))),
    ],
  );
}
