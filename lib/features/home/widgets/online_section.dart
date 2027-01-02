import 'package:everary/core/ui/icons.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/layout/page_layout.dart';
import 'package:material_ui/material_ui.dart';
import 'package:everary/core/constants/constants.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/api/jw_api.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/theme_extensions.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/widgets/skeleton_widgets.dart';

class OnlineSection extends StatefulWidget {
  const OnlineSection({super.key});

  @override
  State<OnlineSection> createState() => OnlineSectionState();
}

class OnlineSectionState extends State<OnlineSection> {
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
    valueListenable: PageLayout.online.changes,
    builder: (context, _, _) => _section(context),
  );

  Widget _section(BuildContext context) {
    final double contentPadding = AppDimensions.getContentPadding();
    const double itemHeight = 40;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: contentPadding),
          child: Row(
            children: [
              Expanded(child: Text('Accès rapide', style: context.appStyles.labelTitle)),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: i18n().layout_customize,
                icon: const Icon(JwIcons.gear, size: 20),
                onPressed: () => showPage(CustomizeLayoutPage(PageLayout.online)),
              ),
            ],
          ),
        ),
        const SizedBox(height: kSpacingTitle),
        // Les icônes sont des assets (pas de chargement) : le skeleton ne sert qu'au mode
        // debugForceSkeletons, pour juger de l'ensemble de la Home. Le titre reste réel.
        ValueListenableBuilder<bool>(
          valueListenable: debugForceSkeletons,
          builder: (context, force, _) {
            final links = _iconLinks(context);
            // Lignes « icône 40 px + nom », comme JW Library
            return Column(
              children: [
                for (final link in links)
                  force ? const SizedBox(height: itemHeight + 16) : _linkRow(link, contentPadding),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _linkRow(IconLinkInfo link, double contentPadding) {
    return InkWell(
      onTap: () => launchUrl(Uri.parse(link.url)),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: contentPadding, vertical: 8),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(kRoundedBorderRadius),
              child: Image.asset(link.imagePath, width: 40, height: 40, cacheWidth: 256),
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(link.description, style: const TextStyle(fontSize: 16))),
          ],
        ),
      ),
    );
  }
}

/// Décode les icônes à l'avance (appelé par la Home après sa 1re frame).
void precacheOnlineIcons(BuildContext context) {
  for (final link in _iconLinks(context)) {
    precacheImage(AssetImage(link.imagePath), context);
  }
}

class IconLinkInfo {
  final String imagePath;
  final String description;
  final String url;

  IconLinkInfo(this.imagePath, this.description, this.url);
}

List<IconLinkInfo> _iconLinks(BuildContext context) {
  final lang = EverarySettings().libraryLanguage.value;
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final links = <String, IconLinkInfo>{
    'jworg': IconLinkInfo(
      'assets/icons/nav_jworg.png',
      i18n().navigation_official_website,
      JwApi.jwOrgUrl(ietfCode: lang.primaryIetfCode ?? lang.isoAlpha2Code ?? 'en'),
    ),
    'broadcasting': IconLinkInfo('assets/icons/nav_jwb.png', i18n().navigation_online_broadcasting, JwApi.jwOrgBroadcastingUrl(wtlocale: lang.symbol)),
    'library': IconLinkInfo('assets/icons/nav_onlinelibrary.png', i18n().navigation_online_library, JwApi.wolOnlineLibraryUrl(wtlocale: lang.symbol)),
    'hub': IconLinkInfo('assets/icons/ic_jw_hub.png', 'JW Hub', 'https://hub.jw.org/home/${lang.primaryIetfCode}'),
    'documents': IconLinkInfo('assets/icons/ic_jw_documents.png', 'JW Documents', 'https://docs.jw.org/${lang.primaryIetfCode}'),
    'stream': IconLinkInfo('assets/icons/ic_jw_stream.png', 'JW Stream', 'https://stream.jw.org/home'),
    'donation': IconLinkInfo('assets/icons/nav_donation.png', i18n().navigation_online_donation, JwApi.jwOrgDonationUrl(symbol: lang.symbol)),
    'everary': IconLinkInfo(
      'assets/icons/everary.png',
      'Everary',
      'https://nodemse.github.io/everary/${EverarySettings().locale.languageCode == 'fr' ? 'fr' : 'en'}/',
    ),
    'github': IconLinkInfo(isDark ? 'assets/icons/nav_github_light.png' : 'assets/icons/nav_github_dark.png', i18n().navigation_online_gitub, 'https://github.com/${Constants.githubOwner}/${Constants.appRepo}'),
  };
  final layout = PageLayout.online.load();
  return [
    for (final id in layout.order)
      if (!layout.hidden.contains(id)) links[id]!,
  ];
}