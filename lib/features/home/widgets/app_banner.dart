import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/config/app_config_service.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/models/app_config.dart';
import 'package:everary/data/services/app_data_service.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/widgets/text_html_widget.dart';

/// Bannières de l'accueil, comme JW Library : bleu nuit sur toute la largeur, texte blanc centré.
(Color, Color) _bannerColors(BuildContext context) => (const Color(0xFF0B214A), AppColors.white);

class AppBanner extends StatefulWidget {
  const AppBanner({super.key});

  @override
  AppBannerState createState() => AppBannerState();
}

class AppBannerState extends State<AppBanner> {
  PageController? _pageController;
  Timer? _timer;

  final ValueNotifier<int> _currentPage = ValueNotifier(0);

  @override
  void dispose() {
    _timer?.cancel();
    _pageController?.dispose();
    super.dispose();
  }

  /// Gère le défilement automatique des alertes
  void _startTimer(int alertsLength) {
    _timer?.cancel();

    if (alertsLength <= 1) return;

    _timer = Timer.periodic(const Duration(seconds: 5), (timer) {
      if (!mounted || _pageController == null || !_pageController!.hasClients) return;

      if (_currentPage.value < alertsLength - 1) {
        _currentPage.value++;
      } else {
        _currentPage.value = 0;
      }

      _pageController!.animateToPage(
        _currentPage.value,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final alertsBanner = ValueListenableBuilder<List<dynamic>>(
      valueListenable: AppDataService().alerts,
      builder: (context, alerts, _) {
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 600),
          reverseDuration: const Duration(milliseconds: 400),
          transitionBuilder: (Widget child, Animation<double> animation) {
            // Animation de position (Glissement vers le bas)
            final offsetAnimation = Tween<Offset>(
              begin: const Offset(0.0, -1.0),
              end: const Offset(0.0, 0.0),
            ).animate(CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
            ));

            return ClipRect(
              child: FadeTransition(
                opacity: animation, // Effet de fondu (Fade)
                child: SlideTransition(
                  position: offsetAnimation,
                  child: SizeTransition(
                    sizeFactor: animation, // La bannière pousse le contenu
                    axisAlignment: -1.0,
                    child: child,
                  ),
                ),
              ),
            );
          },
          // Utilise une clé unique pour que l'AnimatedSwitcher détecte le changement
          child: alerts.isEmpty
              ? const SizedBox.shrink(key: ValueKey('empty_banner'))
              : _buildBannerContent(alerts),
        );
      },
    );

    // Bannière du message de l'API (au-dessus des alertes jw.org)
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const _AppMessageBanner(),
        alertsBanner,
      ],
    );
  }

  /// Construit le corps de la bannière quand il y a des alertes
  Widget _buildBannerContent(List<dynamic> alerts) {
    // Initialisation ou mise à jour du controller
    _pageController ??= PageController(initialPage: _currentPage.value);

    // Relance le timer après le rendu
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _startTimer(alerts.length);
    });

    final (background, foreground) = _bannerColors(context);

    // Proportions de JW Library : 64 px de haut, texte normal aligné au début, sur deux lignes
    final double height = 64 * math.max(1.0, MediaQuery.textScalerOf(context).scale(14) / 14);

    return GestureDetector(
      key: const ValueKey('active_banner'),
      onTap: () {
        showPageAlerts(alerts: alerts);
      },
      child: Container(
        color: background,
        height: height,
        alignment: Alignment.center,
        child: Container(
          constraints: const BoxConstraints(maxWidth: kMaxMenuItemWidth),
          padding: const EdgeInsetsDirectional.only(start: 29, end: 29),
          child: Row(
            children: [
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  scrollDirection: Axis.vertical,
                  itemCount: alerts.length,
                  onPageChanged: (index) => _currentPage.value = index,
                  itemBuilder: (context, index) => Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextHtmlWidget(
                      // Sans gras, comme JW Library
                      text: (alerts[index]['title'] ?? '').toString().replaceAll(RegExp(r'</?(strong|b)\b[^>]*>'), ''),
                      style: TextStyle(color: foreground, fontSize: 14, height: 1.4),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 2,
                      isSearch: false,
                    ),
                  ),
                ),
              ),
              if (alerts.length > 1) ...[
                const SizedBox(width: AppSpacing.s12),
                ValueListenableBuilder(
                  valueListenable: _currentPage,
                  builder: (context, currentPage, _) => Text(
                    i18n().label_breaking_news_count(_currentPage.value + 1, alerts.length),
                    style: TextStyle(color: foreground, fontSize: 12),
                  ),
                ),
              ],
              const SizedBox(width: AppSpacing.s16),
              Icon(JwIcons.chevron_right, color: foreground, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bannière d'information venant de l'API (messages.banner). Un tap ouvre le détail (HTML) dans un dialog.
class _AppMessageBanner extends StatelessWidget {
  const _AppMessageBanner();

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<BannerMessage?>(
      valueListenable: AppConfigService().banner,
      builder: (context, banner, _) {
        final (background, foreground) = _bannerColors(context);
        return AnimatedSize(
          duration: const Duration(milliseconds: 300),
          alignment: Alignment.topCenter,
          child: banner == null
              ? const SizedBox(width: double.infinity)
              : GestureDetector(
                  onTap: banner.hasContent ? () => AppConfigService().showMessageHtml(context, banner.title, banner.content) : null,
                  child: Container(
                    width: double.infinity,
                    constraints: const BoxConstraints(minHeight: 64),
                    padding: EdgeInsets.symmetric(horizontal: math.max(29.0, (MediaQuery.sizeOf(context).width - kMaxMenuItemWidth) / 2), vertical: AppSpacing.s6),
                    decoration: BoxDecoration(
                      color: background,
                      border: Border(bottom: BorderSide(color: Theme.of(context).dividerColor)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextHtmlWidget(
                            text: banner.title,
                            style: TextStyle(color: foreground, fontSize: 14, height: 1.4),
                            overflow: TextOverflow.ellipsis,
                            maxLines: 2,
                            isSearch: false,
                          ),
                        ),
                        if (banner.hasContent) ...[
                          const SizedBox(width: AppSpacing.s8),
                          Icon(JwIcons.chevron_right, color: foreground, size: 18),
                        ],
                      ],
                    ),
                  ),
                ),
        );
      },
    );
  }
}
