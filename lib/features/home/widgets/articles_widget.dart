import 'dart:io';
import 'dart:ui' as ui;
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/data/services/app_data_service.dart';
import 'package:everary/data/services/articles_service.dart';
import 'package:everary/features/home/tabs/articles_page.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/dialogs/language_dialogs.dart';
import 'package:everary/shared/widgets/skeleton_widgets.dart';

// ── Constantes issues du CSS ────────────────────────────────────────────────

const Color _kDarkBase = Color.fromRGBO(41, 41, 41, 1);
const Color _kLightBase = Color.fromRGBO(241, 241, 241, 1);
const Color _kLightText = Color(0xFF121212);

/// min-height du billboard en mode large (>= 760).
const double _kWideMinHeight = 380;

/// min-height de l'image en mode portrait (.billboard-media.lss).
const double _kPortraitImageHeight = 280;

/// Breakpoints du CSS.
const double _kBreakWide = 760;
const double _kBreakBig = 960;

// ── Thème du billboard (parsé depuis article.theme) ─────────────────────────
// Exemples : box-light-bottom, transparent-dark-left, xGradient-dark-right,
// yGradient-light-bottom, angle-dark-left, noImage-center

enum _Kind { noImage, box, transparent, xGradient, yGradient, angle }

enum _Pos { left, center, right, bottom }

class _BillboardTheme {
  final _Kind kind;
  final bool isDark;
  final _Pos pos;

  const _BillboardTheme(this.kind, this.isDark, this.pos);

  factory _BillboardTheme.parse(String raw) {
    final t = raw.toLowerCase();

    final _Kind kind;
    if (t.contains('noimage')) {
      kind = _Kind.noImage;
    } else if (t.contains('ygradient')) {
      kind = _Kind.yGradient;
    } else if (t.contains('xgradient')) {
      kind = _Kind.xGradient;
    } else if (t.contains('angle')) {
      kind = _Kind.angle;
    } else if (t.contains('box')) {
      kind = _Kind.box;
    } else {
      kind = _Kind.transparent;
    }

    final _Pos pos;
    if (t.contains('right')) {
      pos = _Pos.right;
    } else if (t.contains('center')) {
      pos = _Pos.center;
    } else if (t.contains('bottom')) {
      pos = _Pos.bottom;
    } else {
      pos = _Pos.left;
    }

    return _BillboardTheme(kind, t.contains('dark'), pos);
  }

  Color get base => isDark ? _kDarkBase : _kLightBase;
  Color get textColor => isDark ? Colors.white : _kLightText;

  /// text-shadow: 1px 1px 1px rgba(base, 0.9)
  List<Shadow> get shadows => [
        Shadow(
          color: base.withValues(alpha: 0.9),
          offset: const Offset(1, 1),
          blurRadius: 1,
        ),
      ];
}

// ── Tailles de texte ────────────────────────────────────────────────────────

class _TextSizes {
  final double title;
  final double contextTitle;
  final double desc;
  final double button;

  const _TextSizes({
    required this.title,
    required this.contextTitle,
    required this.desc,
    required this.button,
  });

  /// Mode portrait (< 760) : .billboardTitle 1.7497em ≈ 28px, description 1em = 16px.
  factory _TextSizes.portrait(double w) => const _TextSizes(
        title: 28,
        contextTitle: 16,
        desc: 16,
        button: 18,
      );

  /// Mode large : .billboardTitle 2.108em, .billboardDescription 1.205em (>= 960).
  factory _TextSizes.wide(bool isBig) => _TextSizes(
        title: 33.7,
        contextTitle: 16,
        desc: isBig ? 19.3 : 16,
        button: 18,
      );
}

// ── Widget principal ────────────────────────────────────────────────────────

class ArticlesWidget extends StatefulWidget {
  const ArticlesWidget({super.key});

  @override
  State<ArticlesWidget> createState() => ArticlesWidgetState();
}

class ArticlesWidgetState extends State<ArticlesWidget> {
  int _currentArticleIndex = 0;

  @override
  Widget build(BuildContext context) {
    // Le skeleton est géré ICI (comme WhatsNewSection) : HomeContent n'a rien à savoir.
    return ValueListenableBuilder<bool>(
      valueListenable: debugForceSkeletons,
      builder: (context, force, _) =>
          force ? const ArticleSkeleton() : _buildArticles(context),
    );
  }

  Widget _buildArticles(BuildContext context) {
    return ValueListenableBuilder<List<Article>>(
      valueListenable: AppDataService().articles,
      builder: (context, articles, _) {
        if (articles.isEmpty) {
          // Pas encore chargé : on réserve la place (squelette) ; chargé et vide : rien.
          return ValueListenableBuilder<bool>(
            valueListenable: AppDataService().articlesLoaded,
            builder: (context, loaded, _) => loaded ? const SizedBox.shrink() : const ArticleSkeleton(),
          );
        }

        final index = _currentArticleIndex.clamp(0, articles.length - 1);
        final article = articles[index];

        if (article.title.isEmpty) return const SizedBox.shrink();

        final theme = _BillboardTheme.parse(article.theme);

        return LayoutBuilder(
          builder: (context, constraints) {
            final double width = constraints.maxWidth;
            final bool isWide = width >= _kBreakWide;
            final String imagePath = _imagePathFor(article, width);

            final Widget body;
            if (theme.kind == _Kind.noImage) {
              body = _buildNoImage(
                article: article,
                width: width,
                length: articles.length,
                index: index,
              );
            } else if (!isWide) {
              body = _buildPortrait(
                article: article,
                imagePath: imagePath,
                width: width,
                theme: theme,
                length: articles.length,
                index: index,
              );
            } else {
              body = _buildWide(
                article: article,
                imagePath: imagePath,
                width: width,
                theme: theme,
                length: articles.length,
                index: index,
              );
            }

            // Un tap sur l'article (hors flèches / langue / bouton) ouvre la page de tous les articles.
            return GestureDetector(
              behavior: HitTestBehavior.deferToChild,
              onTap: () => showPage(const ArticlesPage()),
              child: body,
            );
          },
        );
      },
    );
  }

  // ── Choix de l'image (lss < 760 ≤ lsr < 960 ≤ pnr) ────────────────────────

  String _imagePathFor(Article article, double width) {
    final String pnr = article.imagePnr?.path ?? '';
    final String lsr = article.imageLsr?.path ?? '';
    final String lss = article.imageLss?.path ?? '';

    final List<String> order = width >= _kBreakBig
        ? [pnr, lsr, lss]
        : width >= _kBreakWide
            ? [lsr, pnr, lss]
            : [lss, lsr, pnr];

    return order.firstWhere((p) => p.isNotEmpty, orElse: () => '');
  }

  // ═══════════════════════════════════════════════════════════════════════════
  //  MODE PORTRAIT (< 760) — inchangé : boîte semi-transparente par-dessus
  // ═══════════════════════════════════════════════════════════════════════════

  Widget _buildPortrait({
    required Article article,
    required String imagePath,
    required double width,
    required _BillboardTheme theme,
    required int length,
    required int index,
  }) {
    // CSS : .billboard-media-image { min-height: 280px } (lss) puis .billboard-content en dessous.
    const double imageHeight = _kPortraitImageHeight;
    final sizes = _TextSizes.portrait(width);

    // padding: 16px 16px (< 520) / 16px 24px (520–759)
    final double hPad = width >= 520 ? 24 : 16;

    final Widget text = _buildTextColumn(
      article: article,
      sizes: sizes,
      textColor: theme.textColor,
      shadows: theme.shadows,
      crossAxis: CrossAxisAlignment.start,
      textAlign: TextAlign.start,
      titleLines: 5,
      descLines: 8,
    );

    // yGradient-*-bottom : le contenu remonte de 230px sur l'image, avec dégradé.
    if (theme.kind == _Kind.yGradient) {
      final Color base = theme.base;
      return Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: imageHeight,
            child: _buildImageContainer(imagePath, imageHeight),
          ),
          Padding(
            padding: const EdgeInsets.only(top: imageHeight - 230),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 230),
              child: Stack(
                children: [
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: 200,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [base.withValues(alpha: 0.0), base],
                        ),
                      ),
                    ),
                  ),
                  Positioned.fill(top: 200, child: ColoredBox(color: base)),
                  Padding(
                    padding: EdgeInsets.fromLTRB(hPad, 100, hPad, 16),
                    child: text,
                  ),
                ],
              ),
            ),
          ),
          ..._buildNavigationArrows(length, index, imageHeight: imageHeight),
          const _LanguageButtonWidget(),
        ],
      );
    }

    // box / transparent / xGradient / angle : image au-dessus, bloc plein largeur en dessous
    // (background-color: rgba(base, .9), pas de boîte flottante).
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: imageHeight,
          child: Stack(
            fit: StackFit.expand,
            children: [
              _buildImageContainer(imagePath, imageHeight),
              ..._buildNavigationArrows(length, index, imageHeight: imageHeight),
              const _LanguageButtonWidget(),
            ],
          ),
        ),
        Container(
          width: double.infinity,
          color: theme.base.withValues(alpha: 0.9),
          padding: EdgeInsets.symmetric(horizontal: hPad, vertical: 16),
          child: text,
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  //  MODE LARGE (>= 760)
  // ═══════════════════════════════════════════════════════════════════════════

  Widget _buildWide({
    required Article article,
    required String imagePath,
    required double width,
    required _BillboardTheme theme,
    required int length,
    required int index,
  }) {
    final bool isBig = width >= _kBreakBig;
    final sizes = _TextSizes.wide(isBig);

    switch (theme.kind) {
      case _Kind.box:
        return _buildWideBox(
          article: article,
          imagePath: imagePath,
          isBig: isBig,
          sizes: sizes,
          theme: theme,
          length: length,
          index: index,
        );
      case _Kind.yGradient:
        return _buildWideYGradient(
          article: article,
          imagePath: imagePath,
          isBig: isBig,
          sizes: sizes,
          theme: theme,
          length: length,
          index: index,
        );
      case _Kind.noImage: // géré ailleurs
      case _Kind.transparent:
      case _Kind.xGradient:
      case _Kind.angle:
        return _buildWideOverlay(
          article: article,
          imagePath: imagePath,
          width: width,
          isBig: isBig,
          sizes: sizes,
          theme: theme,
          length: length,
          index: index,
        );
    }
  }

  // ── box-* : image en haut, bloc de texte plein largeur en dessous ─────────

  Widget _buildWideBox({
    required Article article,
    required String imagePath,
    required bool isBig,
    required _TextSizes sizes,
    required _BillboardTheme theme,
    required int length,
    required int index,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: _kWideMinHeight,
          child: Stack(
            fit: StackFit.expand,
            children: [
              _buildImageContainer(imagePath, _kWideMinHeight),
              ..._buildNavigationArrows(length, index),
              const _LanguageButtonWidget(),
            ],
          ),
        ),
        Container(
          width: double.infinity,
          color: theme.base.withValues(alpha: 0.9),
          padding: EdgeInsets.symmetric(horizontal: isBig ? 64 : 32, vertical: 24),
          child: _buildTextColumn(
            article: article,
            sizes: sizes,
            textColor: theme.textColor,
            shadows: theme.shadows,
            crossAxis: CrossAxisAlignment.start,
            textAlign: TextAlign.start,
            titleLines: 4,
            descLines: 6,
          ),
        ),
      ],
    );
  }

  // ── transparent-* / xGradient-* / angle-* : texte par-dessus l'image ──────

  Widget _buildWideOverlay({
    required Article article,
    required String imagePath,
    required double width,
    required bool isBig,
    required _TextSizes sizes,
    required _BillboardTheme theme,
    required int length,
    required int index,
  }) {
    final bool isCenter = theme.pos == _Pos.center;
    final bool isRight = theme.pos == _Pos.right;
    final bool rtl = Directionality.of(context) == TextDirection.rtl;

    // Fond (dégradé) de la zone de contenu
    CustomPainter? painter;
    final Color b90 = theme.base.withValues(alpha: 0.9);
    final Color b0 = theme.base.withValues(alpha: 0.0);

    double mirror(double angle) => rtl ? 360 - angle : angle;

    if (theme.kind == _Kind.xGradient && !isCenter) {
      painter = _CssGradientPainter(
        angleDeg: mirror(isRight ? 270 : 90),
        colors: [b90, b0],
        stops: const [0.0, 0.75],
      );
    } else if (theme.kind == _Kind.angle && !isCenter) {
      painter = _CssGradientPainter(
        angleDeg: mirror(isRight ? 257 : 103),
        colors: [b90, b90, b0, b0],
        stops: const [0.0, 0.48, 0.48, 1.0],
      );
    }

    // Bloc de texte
    final Widget textBlock;
    final Alignment? centerAlign;
    final AlignmentGeometry align;

    if (isCenter) {
      centerAlign = Alignment.center;
      align = Alignment.center;
      textBlock = Padding(
        padding: EdgeInsets.symmetric(horizontal: isBig ? 200 : 64, vertical: 56),
        child: _buildTextColumn(
          article: article,
          sizes: sizes,
          textColor: theme.textColor,
          shadows: theme.shadows,
          crossAxis: CrossAxisAlignment.center,
          textAlign: TextAlign.center,
          titleLines: 4,
          descLines: 6,
        ),
      );
    } else {
      centerAlign = null;
      align = isRight ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart;
      final double hMargin = isBig ? 90 : 50;
      final double textWidth = width * (isBig ? 0.32 : 0.34);
      textBlock = Padding(
        padding: EdgeInsets.symmetric(horizontal: hMargin, vertical: 16),
        child: SizedBox(
          width: textWidth,
          child: _buildTextColumn(
            article: article,
            sizes: sizes,
            textColor: theme.textColor,
            shadows: theme.shadows,
            crossAxis: CrossAxisAlignment.start,
            textAlign: TextAlign.start,
            titleLines: 4,
            descLines: 6,
          ),
        ),
      );
    }
    // (centerAlign gardé pour lisibilité, non utilisé ensuite)
    assert(centerAlign == null || centerAlign == Alignment.center);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(child: _buildImageContainer(imagePath, null)),
        CustomPaint(
          painter: painter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: _kWideMinHeight),
            child: Align(alignment: align, child: textBlock),
          ),
        ),
        ..._buildNavigationArrows(length, index),
        const _LanguageButtonWidget(),
      ],
    );
  }

  // ── yGradient-*-bottom : le texte remonte sur le bas de l'image ───────────

  Widget _buildWideYGradient({
    required Article article,
    required String imagePath,
    required bool isBig,
    required _TextSizes sizes,
    required _BillboardTheme theme,
    required int length,
    required int index,
  }) {
    const double h = _kWideMinHeight;
    final Color base = theme.base;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: h,
          child: _buildImageContainer(imagePath, h),
        ),
        // margin-top: -230px
        Padding(
          padding: const EdgeInsets.only(top: h - 230),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 230),
            child: Stack(
              children: [
                // linear-gradient(to bottom, transparent 0, base 200px)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: 200,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [base.withValues(alpha: 0.0), base],
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  top: 200,
                  child: ColoredBox(color: base),
                ),
                Align(
                  alignment: AlignmentDirectional.topStart,
                  child: FractionallySizedBox(
                    widthFactor: isBig ? 0.7 : 1.0,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(48, 100, 48, 16),
                      child: _buildTextColumn(
                        article: article,
                        sizes: sizes,
                        textColor: theme.textColor,
                        shadows: theme.shadows,
                        crossAxis: CrossAxisAlignment.start,
                        textAlign: TextAlign.start,
                        titleLines: 4,
                        descLines: 6,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        ..._buildNavigationArrows(length, index, imageHeight: h),
        const _LanguageButtonWidget(),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  //  noImage-center : pas d'image, dégradé blanc → #f1f1f1
  // ═══════════════════════════════════════════════════════════════════════════

  Widget _buildNoImage({
    required Article article,
    required double width,
    required int length,
    required int index,
  }) {
    final bool isWide = width >= _kBreakWide;
    final bool isBig = width >= _kBreakBig;
    final bool appDark = Theme.of(context).brightness == Brightness.dark;

    final Color textColor = appDark ? Colors.white : const Color(0xFF292929);
    final Color top = appDark ? const Color(0xFF202020) : Colors.white;
    final Color end = appDark ? const Color(0xFF292929) : _kLightBase;

    final EdgeInsets padding = isWide
        ? EdgeInsets.symmetric(horizontal: isBig ? 200 : 64, vertical: 56)
        : EdgeInsets.symmetric(horizontal: width >= 520 ? 32 : 16, vertical: 32);

    final sizes = isWide ? _TextSizes.wide(isBig) : _TextSizes.portrait(width);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: double.infinity,
          constraints: BoxConstraints(minHeight: isWide ? 188 : 186),
          padding: padding,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [top, top, end],
              stops: const [0.0, 0.6, 1.0],
            ),
          ),
          child: _buildTextColumn(
            article: article,
            sizes: sizes,
            textColor: textColor,
            crossAxis: CrossAxisAlignment.center,
            textAlign: TextAlign.center,
            titleLines: 4,
            descLines: 6,
          ),
        ),
        ..._buildNavigationArrows(length, index),
        _LanguageButtonWidget(color: textColor),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  //  Briques communes
  // ═══════════════════════════════════════════════════════════════════════════

  // ── Image de fond ─────────────────────────────────────────────────────────

  Widget _buildImageContainer(String imagePath, double? height) {
    return Container(
      width: double.infinity,
      height: height,
      decoration: BoxDecoration(
        image: imagePath.isNotEmpty
            ? DecorationImage(
                image: FileImage(File(imagePath)),
                fit: BoxFit.cover,
                alignment: Alignment.topCenter,
              )
            : null,
        color: Colors.grey[800],
      ),
    );
  }

  // ── Colonne de texte (contexte, titre, description, bouton) ──────────────

  Widget _buildTextColumn({
    required Article article,
    required _TextSizes sizes,
    required Color textColor,
    required CrossAxisAlignment crossAxis,
    required TextAlign textAlign,
    required int titleLines,
    required int descLines,
    List<Shadow>? shadows,
  }) {
    return Column(
      crossAxisAlignment: crossAxis,
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildText(article.contextTitle, sizes.contextTitle, FontWeight.normal, 1, textAlign, textColor, shadows),
        if (article.contextTitle.isNotEmpty) const SizedBox(height: AppSpacing.s4),
        _buildText(article.title, sizes.title, FontWeight.bold, titleLines, textAlign, textColor, shadows),
        if (article.description.isNotEmpty)
          _buildDescription(article.description, sizes.desc, textColor, textAlign, descLines, shadows),
        const SizedBox(height: AppSpacing.s12),
        _buildReadMoreButton(article, sizes.button),
      ],
    );
  }

  // ── Flèches de navigation ─────────────────────────────────────────────────
  // imageHeight != null : placement à mi-hauteur de l'image (portrait / yGradient)
  // imageHeight == null : centrées verticalement sur tout le conteneur

  List<Widget> _buildNavigationArrows(int length, int currentIndex, {double? imageHeight}) {
    Widget place({required bool atStart, required Widget child}) {
      if (imageHeight != null) {
        return PositionedDirectional(
          start: atStart ? 10 : null,
          end: atStart ? null : 10,
          top: (imageHeight / 2) - 25,
          child: child,
        );
      }
      return PositionedDirectional(
        start: atStart ? 10 : null,
        end: atStart ? null : 10,
        top: 0,
        bottom: 0,
        width: 50,
        child: Center(child: child),
      );
    }

    return [
      if (currentIndex < length - 1)
        place(
          atStart: true,
          child: GestureDetector(
            onTap: () => _navigate(1, length),
            child: const _ArrowButton(icon: JwIcons.chevron_left),
          ),
        ),
      if (currentIndex > 0)
        place(
          atStart: false,
          child: GestureDetector(
            onTap: () => _navigate(-1, length),
            child: const _ArrowButton(icon: JwIcons.chevron_right),
          ),
        ),
    ];
  }

  void _navigate(int direction, int length) {
    setState(() {
      _currentArticleIndex = (_currentArticleIndex + direction).clamp(0, length - 1);
    });
  }

  // ── Helpers texte et bouton ───────────────────────────────────────────────

  Widget _buildReadMoreButton(Article article, double fontSize) {
    if (article.buttonText.isEmpty) return const SizedBox.shrink();

    return ElevatedButton(
      onPressed: () async {
        await showArticleOrDocument(
          context,
          title: article.title,
          link: article.link,
          mepsDocumentId: article.mepsDocumentId,
          mepsLanguageId: EverarySettings().articlesLanguage.value.languageId,
          type: article.type,
          keySymbol: article.keySymbol,
          issueTagNumber: article.issueTagNumber,
          hasVideo: article.hasVideo,
        );
      },
      style: ElevatedButton.styleFrom(
        visualDensity: VisualDensity.compact,
        backgroundColor: AppColors.blue345996,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s20, vertical: AppSpacing.s12),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        minimumSize: Size.zero,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (article.hasVideo) ...[
            const Icon(JwIcons.play, color: Colors.white),
            const SizedBox(width: AppSpacing.s10),
          ],
          Flexible(
            child: Text(
              article.buttonText,
              style: TextStyle(color: Colors.white, fontSize: fontSize),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildText(
    String text,
    double fontSize,
    FontWeight weight,
    int maxLines,
    TextAlign textAlign,
    Color color,
    List<Shadow>? shadows,
  ) {
    if (text.isEmpty) return const SizedBox.shrink();
    return Text(
      text,
      style: TextStyle(
        fontSize: fontSize,
        fontWeight: weight,
        color: color,
        height: 1.1,
        shadows: shadows,
      ),
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
      textAlign: textAlign,
    );
  }

  Widget _buildDescription(
    String text,
    double fontSize,
    Color color,
    TextAlign textAlign,
    int maxLines,
    List<Shadow>? shadows,
  ) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.s8),
      child: Text(
        text,
        style: TextStyle(fontSize: fontSize, color: color, shadows: shadows),
        textAlign: textAlign,
        maxLines: maxLines,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

// ── Dégradé façon CSS linear-gradient(<angle>deg, ...) ──────────────────────

class _CssGradientPainter extends CustomPainter {
  final double angleDeg;
  final List<Color> colors;
  final List<double> stops;

  const _CssGradientPainter({
    required this.angleDeg,
    required this.colors,
    required this.stops,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double a = angleDeg * math.pi / 180;
    final double dx = math.sin(a);
    final double dy = -math.cos(a);

    // Longueur de la ligne de dégradé CSS
    final double len = (size.width * math.sin(a)).abs() + (size.height * math.cos(a)).abs();
    final Offset center = Offset(size.width / 2, size.height / 2);
    final Offset half = Offset(dx * len / 2, dy * len / 2);

    final shader = ui.Gradient.linear(center - half, center + half, colors, stops);
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(covariant _CssGradientPainter old) => true;
}

// ── Composants isolés ───────────────────────────────────────────────────────

class _ArrowButton extends StatelessWidget {
  final IconData icon;
  const _ArrowButton({required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 50,
      width: 50,
      decoration: BoxDecoration(
        color: Colors.grey[900]!.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(AppRadius.r8),
      ),
      child: Icon(icon, color: Colors.white, size: 40),
    );
  }
}

class _LanguageButtonWidget extends StatelessWidget {
  final Color color;
  const _LanguageButtonWidget({this.color = Colors.white});

  @override
  Widget build(BuildContext context) {
    return PositionedDirectional(
      end: 16,
      top: 10,
      child: ValueListenableBuilder(
        valueListenable: EverarySettings().articlesLanguage,
        builder: (context, mepsLanguage, _) => GestureDetector(
          onTap: () async {
            final language = await showLanguageDialog(
              context,
              firstSelectedLanguage: mepsLanguage.symbol,
              type: 'article',
            );
            if (language != null && language['Symbol'] != mepsLanguage.symbol) {
              await AppSharedPreferences().setArticlesLanguage(language);
              AppDataService().changeArticlesLanguageAndRefresh();
            }
          },
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.s6),
            color: Colors.black.withValues(alpha: 0.1),
            child: EverarySettings().isNewDesign
                ? Icon(JwIcons.language, color: color)
                : Text(
                    mepsLanguage.vernacularName ?? mepsLanguage.englishName ?? '',
                    style: TextStyle(color: color, fontWeight: FontWeight.bold),
                  ),
          ),
        ),
      ),
    );
  }
}