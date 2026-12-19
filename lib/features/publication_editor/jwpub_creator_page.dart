import 'package:everary/app/shell/app_page.dart';
import 'package:everary/app/shell/main_app_bar.dart';
import 'package:everary/core/webview/webview_utils.dart';
import 'package:everary/main.dart' show webViewEnvironment;
import 'package:material_ui/material_ui.dart';
import 'package:webview_plus/webview_plus.dart';

/// Adresse de la version web du JWPub Creator.
const String kJwpubCreatorUrl = 'https://nodemse.github.io/jwpub-creator/';

/// Affiche simplement le JWPub Creator (version web) dans une WebView.
class JwpubCreatorPage extends StatelessWidget {
  const JwpubCreatorPage({super.key});

  @override
  Widget build(BuildContext context) {
    return AppPage(
      appBar: const MainAppBar(title: 'JWPub Creator'),
      body: WebviewWidget(
        webViewEnvironment: webViewEnvironment,
        initialSettings: getWebViewSettings(isWhite: true),
        initialUrl: kJwpubCreatorUrl,
      ),
    );
  }
}
