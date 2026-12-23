// ignore_for_file: invalid_use_of_internal_member, implementation_imports
import 'dart:io';
import 'dart:math' as math;

import 'package:everary/core/ui/app_fonts.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:material_ui/material_ui.dart';
// API multi-fenêtres (expérimentale) de Flutter 3.50 : WindowController / Window.
import 'package:flutter/src/widgets/_window.dart' as fw;
import 'package:everary/core/ui/app_colors.dart';
import 'package:media_kit/media_kit.dart' show Track;
import 'package:media_kit_video/media_kit_video.dart';
import 'package:path/path.dart' as p;

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/app/services/system/path_service.dart';
import 'package:everary/app/services/system/secondary_display_service.dart';
import 'package:everary/core/api/jw_api.dart';
import 'package:everary/shared/widgets/state_widgets.dart';
import 'package:everary/shared/widgets/zoomable_image.dart';

// ── Ressources (à déclarer dans pubspec.yaml, voir les explications) ──────────
const String _kBoldFont = 'Wt-ClearText-Bold'; // texte de l'année
const String _kVerseFont = 'Wt-ClearText'; // versets
const String _kVerseBackgroundAsset = 'assets/webapp/images/background_verse.png';

const Color _kTextColor = Color(0xFFF7F7F5);
const Color _kVerseTitleColor = Color(0xFFA1B1C7);
const Color _kLogoColor = Color(0xFF333333);

/// À placer au-dessus de l'application (voir main.dart) :
///
/// ```dart
/// runApp(SecondaryDisplayHost(child: EveraryApp(...)));
/// ```
///
/// Quand [SecondaryDisplayService.controllerNotifier] contient un contrôleur,
/// la fenêtre secondaire est rendue dans sa propre vue native, mais dans le
/// même moteur / isolate que l'application principale.
class SecondaryDisplayHost extends StatelessWidget {
  final Widget child;

  const SecondaryDisplayHost({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<fw.WindowController?>(
      valueListenable: SecondaryDisplayService.controllerNotifier,
      child: child,
      builder: (context, controller, child) {
        return ViewAnchor(
          view: controller == null
              ? null
              : fw.Window(
                  controller: controller,
                  child: const _SecondaryApp(),
                ),
          child: child!,
        );
      },
    );
  }
}

/// La fenêtre secondaire est au-dessus du MaterialApp principal dans l'arbre :
/// elle a donc besoin de son propre MaterialApp (Directionality, Theme...).
class _SecondaryApp extends StatelessWidget {
  const _SecondaryApp();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: const SecondaryWindow(),
    );
  }
}

class SecondaryWindow extends StatefulWidget {
  const SecondaryWindow({super.key});

  @override
  State<SecondaryWindow> createState() => _SecondaryWindowState();
}

class _SecondaryWindowState extends State<SecondaryWindow> {
  List<String> _yearLines = const [];
  bool _isLoading = true;

  /// Langue du texte de l'année ; `null` = inactif (rien n'est affiché).
  String? _currentLocale;

  @override
  void initState() {
    super.initState();
    _currentLocale = SecondaryDisplayService.effectiveYearTextLocale;
    SecondaryDisplayService.yearTextLocaleNotifier.addListener(_onLocaleChanged);
    SecondaryDisplayService.yearTextModeNotifier.addListener(_onLocaleChanged);
    // Mode « Réunions » : le texte de l'année suit la langue de la rubrique Réunions.
    EverarySettings().workshipLanguage.addListener(_onLocaleChanged);
    _loadYearText();
  }

  @override
  void dispose() {
    SecondaryDisplayService.yearTextLocaleNotifier.removeListener(_onLocaleChanged);
    SecondaryDisplayService.yearTextModeNotifier.removeListener(_onLocaleChanged);
    EverarySettings().workshipLanguage.removeListener(_onLocaleChanged);
    super.dispose();
  }

  void _onLocaleChanged() {
    final String? locale = SecondaryDisplayService.effectiveYearTextLocale;
    if (locale == _currentLocale) return;
    _currentLocale = locale;
    _loadYearText();
  }

  Future<void> _loadYearText() async {
    final String? locale = _currentLocale;
    if (locale == null) {
      if (mounted) {
        setState(() {
          _yearLines = const [];
          _isLoading = false;
        });
      }
      return;
    }
    try {
      final String? html = await fetchYearText(wtlocale: locale);
      // La langue a pu changer pendant le chargement.
      if (!mounted || locale != _currentLocale) return;
      setState(() {
        if (html != null) _yearLines = _htmlToLines(html);
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Erreur de chargement du texte de l\'année ($locale) : $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// Retourne le HTML brut du texte de l'année (cache disque, puis API).
  Future<String?> fetchYearText({String? year, required String wtlocale}) async {
    year ??= DateTime.now().year.toString();
    final Directory directory = Directory(p.join(PathService().yearTextDirectory.path, year));
    final File file = File(p.join(directory.path, wtlocale));

    if (await file.exists()) {
      return file.readAsString();
    }

    final yearTextUri = JwApi.wolYeartextUri(wtlocale: wtlocale);
    final response = await JwApi.httpGetUri(yearTextUri);
    final String? yearText = response.data['content'];
    if (yearText == null) return null;

    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }
    await file.writeAsString(yearText);
    return yearText;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.black,
      body: Stack(
        children: [
          // ── Texte de l'année / verset ──
          Positioned.fill(
            child: ValueListenableBuilder<SecondaryVerse?>(
              valueListenable: SecondaryDisplayService.verseNotifier,
              builder: (context, verse, _) {
                return AnimatedSwitcher(
                  duration: const Duration(milliseconds: 500),
                  child: verse != null
                      ? _VerseView(key: ValueKey(verse), verse: verse)
                      : _currentLocale == null
                          // Texte de l'année inactif : écran noir.
                          ? ColoredBox(key: const ValueKey('year-off'), color: AppColors.black)
                          : _YearTextView(key: const ValueKey('year-text'), lines: _yearLines),
                );
              },
            ),
          ),
          if (_isLoading) getLoadingWidget(AppColors.white),

          // ── Vidéo / image (au-dessus du texte) ──
          ValueListenableBuilder<SecondaryMedia?>(
            valueListenable: SecondaryDisplayService.mediaNotifier,
            builder: (context, media, _) {
              return Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 400),
                    child: media == null
                        ? const SizedBox.expand(key: ValueKey('no-media'))
                        : _MediaLayer(key: ValueKey(media), media: media),
                  ),
                ),
              );
            },
          ),

          // ── Double-clic : plein écran ↔ fenêtre ──
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onDoubleTap: SecondaryDisplayService.toggleFullscreen,
            ),
          ),
        ],
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// Texte de l'année
// ═════════════════════════════════════════════════════════════════════════════

class _YearTextView extends StatelessWidget {
  final List<String> lines;

  const _YearTextView({super.key, required this.lines});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.black,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final double w = constraints.maxWidth;
          final double h = constraints.maxHeight;
          final double minSide = math.min(w, h);

          final double fontSize = w * 0.037;
          final double logoBox = math.max(50.0, minSide * 0.17);
          final double logoFont = minSide * 0.21;

          final TextStyle style = TextStyle(
            fontFamily: _kBoldFont,
            fontFamilyFallback: kVerseFontFallback,
            fontSize: fontSize,
            color: _kTextColor,
            letterSpacing: -0.16,
          );

          return Stack(
            children: [
              // Texte centré, une ligne par paragraphe (jamais coupée : réduite si besoin).
              Positioned.fill(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: w * 0.10),
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final line in lines)
                            Padding(
                              padding: EdgeInsets.symmetric(vertical: fontSize * 0.1),
                              child: Text(
                                line,
                                style: style,
                                textAlign: TextAlign.center,
                                softWrap: false,
                                textScaler: TextScaler.noScaling,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // Logo JW, en bas à droite.
              Positioned(
                right: w * 0.10,
                bottom: h * 0.12,
                width: logoBox,
                height: logoBox,
                child: ClipRect(
                  child: OverflowBox(
                    maxWidth: double.infinity,
                    maxHeight: double.infinity,
                    child: Icon(
                      JwIcons.jw_square__fill,
                      size: logoFont,
                      color: _kLogoColor,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// Verset
// ═════════════════════════════════════════════════════════════════════════════

class _VerseView extends StatelessWidget {
  final SecondaryVerse verse;

  const _VerseView({super.key, required this.verse});

  @override
  Widget build(BuildContext context) {
    final String title = _htmlToLines(verse.title).join(' ').toUpperCase();
    final String body = _htmlToLines(verse.html).join('\n');

    return LayoutBuilder(
      builder: (context, constraints) {
        final double w = constraints.maxWidth;
        final double h = constraints.maxHeight;
        final double boxWidth = w * 0.8;

        final double titleSize = (w * 0.035).clamp(20.0, 60.0);
        final double bodyStart = (w * 0.04).clamp(18.0, 80.0);

        final TextStyle titleStyle = TextStyle(
          fontFamily: _kVerseFont,
          fontFamilyFallback: kVerseFontFallback,
          fontSize: titleSize,
          color: _kVerseTitleColor,
        );

        // Hauteur occupée par le titre + son soulignement + les marges.
        final double titleHeight = _measureHeight(title, titleStyle, boxWidth) + titleSize * 0.1 + 2 + titleSize * 0.2;

        // Le verset est réduit tant qu'il dépasse de l'écran (comme avant, min. 15).
        final TextStyle bodyBase = const TextStyle(
          fontFamily: _kVerseFont,
          fontFamilyFallback: kVerseFontFallback,
          color: _kTextColor,
          height: 1.3,
        );
        double bodySize = bodyStart;
        final double bodyMaxHeight = h * 0.8 - titleHeight;
        while (bodySize > 15 &&
            _measureHeight(body, bodyBase.copyWith(fontSize: bodySize), boxWidth) + bodySize * 0.4 > bodyMaxHeight) {
          bodySize -= 2;
        }

        return Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              _kVerseBackgroundAsset,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const ColoredBox(color: Colors.black),
            ),
            Transform.translate(
              offset: Offset(0, -h * 0.05),
              child: Center(
                child: SizedBox(
                  width: boxWidth,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: double.infinity,
                        padding: EdgeInsets.only(bottom: titleSize * 0.1),
                        decoration: const BoxDecoration(
                          border: Border(bottom: BorderSide(color: Color(0x4DFFFFFF), width: 2)),
                        ),
                        child: Text(title, style: titleStyle, textScaler: TextScaler.noScaling),
                      ),
                      SizedBox(height: titleSize * 0.2 + bodySize * 0.4),
                      Text(
                        body,
                        textAlign: TextAlign.left,
                        textScaler: TextScaler.noScaling,
                        style: bodyBase.copyWith(fontSize: bodySize),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

double _measureHeight(String text, TextStyle style, double maxWidth) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
  )..layout(maxWidth: maxWidth);
  final double height = painter.height;
  painter.dispose();
  return height;
}

// ═════════════════════════════════════════════════════════════════════════════
// Vidéo / image
// ═════════════════════════════════════════════════════════════════════════════

/// Affiche la vidéo (même VideoController que la fenêtre principale) ou l'image.
class _MediaLayer extends StatelessWidget {
  final SecondaryMedia media;

  const _MediaLayer({super.key, required this.media});

  @override
  Widget build(BuildContext context) {
    final Widget content = switch (media) {
      SecondaryVideoMedia(:final controller) => _SecondaryVideo(controller: controller),
      // Lecture seule : l'image suit le zoom / la position de la fenêtre principale.
      SecondaryImageMedia(:final path) => ZoomableImage(
          provider: path.startsWith('http://') || path.startsWith('https://')
              ? NetworkImage(path) as ImageProvider
              : FileImage(File(path)),
          state: SecondaryDisplayService.imageViewNotifier,
          interactive: false,
        ),
    };

    return ColoredBox(color: AppColors.black, child: content);
  }
}

/// Vidéo partagée avec la fenêtre principale. Les sous-titres sont affichés
/// uniquement si une piste de sous-titres est sélectionnée dans le Player
/// (donc si ils sont activés dans l'application) ; ils suivent ses changements.
class _SecondaryVideo extends StatelessWidget {
  final VideoController controller;

  const _SecondaryVideo({required this.controller});

  @override
  Widget build(BuildContext context) {
    final player = controller.player;

    return StreamBuilder<Track>(
      stream: player.stream.track,
      initialData: player.state.track,
      builder: (context, snapshot) {
        final String subtitleId = snapshot.data?.subtitle.id ?? 'no';
        final bool subtitlesEnabled = subtitleId != 'no';

        return Video(
          controller: controller,
          controls: NoVideoControls,
          fit: BoxFit.contain,
          fill: AppColors.black,
          subtitleViewConfiguration: SubtitleViewConfiguration(visible: subtitlesEnabled),
        );
      },
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// HTML → texte (l'API renvoie du HTML ; on n'en garde que le texte)
// ═════════════════════════════════════════════════════════════════════════════

/// Convertit un fragment HTML en lignes de texte : un retour à la ligne par
/// `<br>` ou fin de paragraphe, balises supprimées, entités décodées.
/// Les espaces insécables (typographie française) sont conservés.
List<String> _htmlToLines(String html) {
  String s = html
      .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'</(p|div|li|h[1-6])\s*>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'<[^>]*>'), '');
  s = _decodeEntities(s);

  return s
      .split('\n')
      .map((line) => line.replaceAll(RegExp(r'[ \t\r]+'), ' ').trim())
      .where((line) => line.isNotEmpty)
      .toList();
}

String _decodeEntities(String s) {
  s = s.replaceAllMapped(RegExp(r'&#(x?)([0-9a-fA-F]+);'), (m) {
    final int? code = int.tryParse(m.group(2)!, radix: m.group(1) == 'x' ? 16 : 10);
    return code == null ? m.group(0)! : String.fromCharCode(code);
  });
  return s
      .replaceAll('&nbsp;', '\u00A0')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&apos;', "'")
      .replaceAll('&amp;', '&');
}