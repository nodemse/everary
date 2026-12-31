import 'package:everary/core/ui/app_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart' show DateFormat;

import 'package:everary/core/ui/everary_theme.dart';
import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/image_utils.dart';
import 'package:everary/core/utils/string_utils.dart';
import 'package:everary/data/models/meps_language.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/services/app_data_service.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/widgets/skeleton_widgets.dart';

/// Sur téléphone, la hauteur suit le texte : une hauteur fixe laissait un grand vide sous la barre du haut.
double? _fixedHeight(double height) => AppDimensions.isLargeScreen() ? height : null;

EdgeInsets get _padding =>
    EdgeInsets.symmetric(horizontal: AppSpacing.s16, vertical: AppDimensions.isLargeScreen() ? AppSpacing.s2 : AppSpacing.s12);

class DailyTextWidget extends StatelessWidget {
  const DailyTextWidget({super.key});

  @override
  Widget build(BuildContext context) {
    // Le skeleton est géré ICI (comme WhatsNewSection) : HomeContent n'a rien à savoir.
    return ValueListenableBuilder<bool>(
      valueListenable: debugForceSkeletons,
      builder: (context, force, _) =>
          force
              ? _buildLoading(context, AppDimensions.dailyTextItemHeight())
              : _buildContent(context),
    );
  }

  Widget _buildContent(BuildContext context) {
    return ValueListenableBuilder<Publication?>(
      valueListenable: AppDataService().dailyTextPublication,
      builder: (context, pub, _) {
        final double dailyTextItemHeight = AppDimensions.dailyTextItemHeight();

        if (pub == null) {
          // Le catalogue n'est pas encore lu : on affiche le texte du jour mis en cache
          // (même jour + même langue) pour qu'il soit visible dès la 1re frame.
          return ValueListenableBuilder<String>(
            valueListenable: AppDataService().dailyTextHtml,
            builder: (context, cachedText, _) {
              if (cachedText.isEmpty) return _WelcomeSection(dailyTextItemHeight: dailyTextItemHeight);
              return _buildCachedContent(context, cachedText, dailyTextItemHeight);
            },
          );
        }

        return ValueListenableBuilder<bool>(
          valueListenable: pub.isDownloadedNotifier,
          builder: (context, isDownloaded, _) {
            return ValueListenableBuilder<String>(
              valueListenable: AppDataService().dailyTextHtml,
              builder: (context, htmlText, _) {
                return _buildDailyTextContent(
                  context: context,
                  pub: pub,
                  isDownloaded: isDownloaded,
                  htmlText: htmlText,
                  height: dailyTextItemHeight,
                );
              },
            );
          },
        );
      },
    );
  }

  /// Chargement : la date (avec ses icônes) est TOUJOURS affichée, seules les lignes du verset sont un skeleton.
  Widget _buildLoading(BuildContext context, double height) {
    return Container(
      width: double.infinity,
      height: _fixedHeight(height),
      padding: _padding,
      color: EveraryThemes.pageBackground(context, Theme.of(context).brightness == Brightness.dark ? AppColors.grey121212 : AppColors.white),
      child: const Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _DailyTextDateHeader(),
          SizedBox(height: AppSpacing.s4),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.s16, vertical: AppSpacing.s4),
            child: DailyTextSkeleton(),
          ),
        ],
      ),
    );
  }

  Widget _buildCachedContent(BuildContext context, String text, double height) {
    return Container(
      width: double.infinity,
      height: _fixedHeight(height),
      padding: _padding,
      color: EveraryThemes.pageBackground(context, Theme.of(context).brightness == Brightness.dark ? AppColors.grey121212 : AppColors.white),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const _DailyTextDateHeader(),
          const SizedBox(height: AppSpacing.s4),
          Text(text, maxLines: 4, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, height: 1.2)),
        ],
      ),
    );
  }

  Widget _buildDailyTextContent({
    required BuildContext context,
    required Publication pub,
    required bool isDownloaded,
    required String htmlText,
    required double height,
  }) {
    final now = DateTime.now();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return InkWell(
      onTap: () {
        if (isDownloaded) {
          showPageDailyText(pub);
        } else {
          pub.download(context);
        }
      },
      child: Container(
        width: double.infinity,
        height: _fixedHeight(height),
        padding: _padding,
        color: EveraryThemes.pageBackground(context, isDark ? AppColors.grey121212 : AppColors.white),
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Publication téléchargée : la date est toujours visible (même pendant la lecture du texte).
                isDownloaded
                    ? const _DailyTextDateHeader()
                    : Text(
                        i18n().message_welcome_to_everary,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).primaryColor,
                        ),
                      ),
                const SizedBox(height: AppSpacing.s4),
                isDownloaded
                    ? htmlText.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.symmetric(horizontal: AppSpacing.s16, vertical: AppSpacing.s4),
                        child: DailyTextSkeleton(),
                      )
                    : Text(
                  htmlText,
                  maxLines: 4,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 17, height: 1.2, fontFamily: 'Wt-ClearText-Italic', fontFamilyFallback: kVerseFontFallback, color: isDark ? AppColors.white : AppColors.black)
                )
                    : Text(
                  i18n().message_download_daily_text(
                      DateFormat('yyyy').format(now)),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 17, height: 1.2),
                ),
              ],
            ),
        
            // BARRE DE PROGRESSION
            _DailyTextProgressBar(pub: pub),
          ],
        ),
      ),
    );
  }
}

// ── WIDGET EXTENSION : PROGRESSION DE TÉLÉCHARGEMENT (Évite les saccades UI) ──
class _DailyTextProgressBar extends StatelessWidget {
  final Publication pub;

  const _DailyTextProgressBar({required this.pub});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: pub.isDownloadingNotifier,
      builder: (context, downloading, _) {
        if (!downloading) return const SizedBox.shrink();

        return PositionedDirectional(
          bottom: 0,
          start: 0,
          end: 0,
          child: ValueListenableBuilder<double>(
            valueListenable: pub.progressNotifier,
            builder: (context, progress, _) {
              return LinearProgressIndicator(
                value: progress == -1 ? null : progress,
                minHeight: 2,
                valueColor: AlwaysStoppedAnimation(Theme.of(context).primaryColor), backgroundColor: Colors.transparent,
              );
            },
          ),
        );
      },
    );
  }
}

// ── WIDGET EXTENSION : ÉCRAN DE BIENVENUE EN CAS D'ABSENCE DE DONNÉES ──
class _WelcomeSection extends StatelessWidget {
  final double dailyTextItemHeight;

  const _WelcomeSection({required this.dailyTextItemHeight});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: _fixedHeight(dailyTextItemHeight),
      color: EveraryThemes.pageBackground(context, Theme.of(context).brightness == Brightness.dark ? AppColors.grey121212 : AppColors.white),
      padding: _padding,
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            i18n().message_welcome_to_everary,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).primaryColor,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.s8),
          Text(
            i18n().message_app_for_jehovah_witnesses,
            style: TextStyle(fontSize: 16, color: textColor(context)),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}


// ── EN-TÊTE : DATE + ICÔNES (toujours affichée, jamais de skeleton) ──
class _DailyTextDateHeader extends StatelessWidget {
  const _DailyTextDateHeader();

  @override
  Widget build(BuildContext context) {
    // Le widget est `const` : sans écoute, la date restait dans l'ancienne langue.
    return ValueListenableBuilder<MepsLanguage>(
      valueListenable: EverarySettings().dailyTextLanguage,
      builder: (context, language, _) => _row(context, language),
    );
  }

  Widget _row(BuildContext context, MepsLanguage language) {
    final locale = language.getSafeLocale();
    // Nouveau design : date, calendrier et flèche dans la même couleur « lien ».
    final Color? linkColor = EverarySettings().isNewDesign
        ? (Theme.of(context).brightness == Brightness.dark ? AppColors.linkBlueDark : AppColors.linkBlueLight)
        : null;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(JwIcons.calendar, size: 24, color: linkColor),
        const SizedBox(width: AppSpacing.s8),
        Text(
          capitalize(DateFormat('EEEE d MMMM', locale.languageCode).format(DateTime.now())),
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            // Nouveau design : date en couleur « lien », comme les titres des publications.
            color: linkColor ?? Theme.of(context).primaryColor,
          ),
        ),
        const SizedBox(width: AppSpacing.s4),
        Icon(JwIcons.chevron_right, size: 24, color: linkColor),
      ],
    );
  }
}