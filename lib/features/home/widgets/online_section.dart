import 'package:material_ui/material_ui.dart';
import 'package:everary/core/constants/constants.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/api/jw_api.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/theme_extensions.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/widgets/desktop_scroll_arrows.dart';
import 'package:everary/shared/widgets/skeleton_widgets.dart';

class OnlineSection extends StatefulWidget {
  const OnlineSection({super.key});

  @override
  State<OnlineSection> createState() => OnlineSectionState();
}

class OnlineSectionState extends State<OnlineSection> {
  @override
  Widget build(BuildContext context) {
    final double contentPadding = AppDimensions.getContentPadding();
    final double itemHeight = AppDimensions.itemHeight();
    final double itemSpacing = AppDimensions.itemSpacing();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: contentPadding),
          child: Text(
            i18n().navigation_online,
            style: context.appStyles.labelTitle
          ),
        ),
        const SizedBox(height: kSpacingTitle),
        // Les icônes sont des assets (pas de chargement) : le skeleton ne sert qu'au mode
        // debugForceSkeletons, pour juger de l'ensemble de la Home. Le titre reste réel.
        ValueListenableBuilder<bool>(
          valueListenable: debugForceSkeletons,
          builder: (context, force, _) {
            if (force) {
              return SkeletonRow(
                itemHeight: itemHeight,
                itemWidth: itemHeight,
                textHeight: 30,
                padding: contentPadding,
                spacing: itemSpacing,
                count: _iconLinks(context).length,
              );
            }

            return SizedBox(
              height: itemHeight + 30, // Augmenté pour tenir compte du texte sur 2 lignes
              child: DesktopScrollArrows(
                arrowAreaHeight: itemHeight, // flèches centrées sur l'image
                builder: (context, controller) => ListView.separated(
                  controller: controller,
                  scrollDirection: Axis.horizontal,
                  padding: EdgeInsets.symmetric(horizontal: contentPadding),
                  itemCount: _iconLinks(context).length,
                  separatorBuilder: (_, _) => SizedBox(width: itemSpacing),
                  itemBuilder: (context, index) {
                    final iconLinkInfo = _iconLinks(context)[index];
                    return getOnlineIconWidget(
                      imagePath: iconLinkInfo.imagePath,
                      url: iconLinkInfo.url,
                      description: iconLinkInfo.description,
                      itemHeight: itemHeight,
                    );
                  },
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget getOnlineIconWidget({
    required String imagePath,
    required String url,
    required String description,
    required double itemHeight,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () async {
          final uri = Uri.parse(url);
          await launchUrl(uri);
        },
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(kRoundedBorderRadius),
              child: Image.asset(
                imagePath,
                width: EverarySettings().isNewDesign ? AppDimensions.thumbnailSize() : itemHeight,
                height: EverarySettings().isNewDesign ? AppDimensions.thumbnailSize() : itemHeight,
              ),
            ),
            const SizedBox(height: AppSpacing.s2), // Espacement entre l'image et le texte
            SizedBox(
              width: itemHeight,
              height: 28, // Hauteur fixe (≈ 2 lignes)
              child: Text(
                description,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 10),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Décode les 5 icônes à l'avance (appelé par la Home après sa 1re frame).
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
  return [
    IconLinkInfo(
      'assets/icons/nav_jworg.png',
      i18n().navigation_official_website,
      JwApi.jwOrgUrl(ietfCode: lang.primaryIetfCode ?? lang.isoAlpha2Code ?? 'en'),
    ),
    IconLinkInfo('assets/icons/nav_jwb.png', i18n().navigation_online_broadcasting, JwApi.jwOrgBroadcastingUrl(wtlocale: lang.symbol)),
    IconLinkInfo('assets/icons/nav_onlinelibrary.png', i18n().navigation_online_library, JwApi.wolOnlineLibraryUrl(wtlocale: lang.symbol)),
    IconLinkInfo('assets/icons/ic_jw_hub.png', 'JW Hub', 'https://hub.jw.org/home/${lang.primaryIetfCode}'),
    IconLinkInfo('assets/icons/ic_jw_documents.png', 'JW Documents', 'https://docs.jw.org/${lang.primaryIetfCode}'),
    IconLinkInfo('assets/icons/ic_jw_stream.png', 'JW Stream', 'https://stream.jw.org/home'),
    IconLinkInfo('assets/icons/nav_donation.png', i18n().navigation_online_donation, JwApi.jwOrgDonationUrl(symbol: lang.symbol)),
    IconLinkInfo(isDark ? 'assets/icons/nav_github_light.png' : 'assets/icons/nav_github_dark.png', i18n().navigation_online_gitub, 'https://github.com/${Constants.githubOwner}/${Constants.appRepo}'),
  ];
}