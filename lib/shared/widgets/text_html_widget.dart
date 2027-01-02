import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/app_colors.dart';

class TextHtmlWidget extends StatelessWidget {
  final String text;
  final TextStyle style;
  final int? maxLines;
  final TextOverflow? overflow;
  final TextAlign? textAlign;
  final bool isSearch;
  final bool inOneLine;
  final bool isWolContent;

  const TextHtmlWidget({
    super.key,
    required this.text,
    this.style = const TextStyle(),
    this.maxLines,
    this.overflow,
    this.textAlign,
    this.isSearch = true,
    this.inOneLine = false,
    this.isWolContent = false,
    this.fontFamily = 'NotoSans',
    this.fontFamilyFallback,
  });

  final String fontFamily;
  final List<String>? fontFamilyFallback;

  @override
  Widget build(BuildContext context) {
    // Si inOneLine est vrai, on nettoie globalement les retours à la ligne dès le début
    String cleanedText = inOneLine 
        ? text.replaceAll('\n', ' ').replaceAll(RegExp(r'\s+'), ' ') 
        : text;

    return RichText(
      maxLines: maxLines,
      overflow: overflow ?? TextOverflow.clip,
      textAlign: textAlign ?? TextAlign.start,
      text: TextSpan(
        style: style.copyWith(
          fontFamily: fontFamily,
          fontFamilyFallback: fontFamilyFallback,
        ),
        children: _parseHtml(context, cleanedText, style, inOneLine),
      ),
    );
  }

  /// Parser récursif pour transformer du pseudo-HTML simple en TextSpan.
  List<InlineSpan> _parseHtml(BuildContext context, String input, TextStyle baseStyle, bool inOneLine) {
    const allowedTags = {'strong', 'em', 'sup', 'span', 'p', 'a'};

    final tagReg = RegExp(
      r'<(\/?)([a-zA-Z0-9]+)(?: class="([^"]+)")?([^>]*)?>',
      caseSensitive: false,
    );

    final List<InlineSpan> spans = [];
    
    // Nettoyage de base des entités
    input = input.replaceAll('&nbsp;', ' ').replaceAll('&rlm;&rlm;', '');

    int index = 0;
    while (index < input.length) {
      final match = tagReg.matchAsPrefix(input, index);
      if (match == null) {
        final nextTag = input.indexOf('<', index);
        final textPart = nextTag == -1
            ? input.substring(index)
            : input.substring(index, nextTag);

        if (textPart.isNotEmpty) {
          spans.add(TextSpan(text: textPart, style: baseStyle));
        }
        index = nextTag == -1 ? input.length : nextTag;
      } 
      else {
        final isClosing = match.group(1) == '/';
        final tag = match.group(2)!.toLowerCase();
        final classAttr = match.group(3);

        if (!allowedTags.contains(tag)) {
          index = match.end;
          continue;
        }

        if (!isClosing) {
          final closeTag = '</$tag>';
          final startContent = match.end;
          final endIndex = _findClosingTag(input, startContent, tag);

          if (endIndex == -1) {
            index = match.end;
            continue;
          }

          final inner = input.substring(startContent, endIndex);

          // Appliquer le style
          TextStyle newStyle = baseStyle;
          if (tag == 'strong') {
            newStyle = isSearch && !isWolContent
                ? newStyle.copyWith(
                    fontWeight: FontWeight.bold,
                    backgroundColor: Theme.of(context).brightness == Brightness.dark
                        ? AppColors.yellow86761E
                        : AppColors.yellowFFF9BB,
                  )
                : newStyle.copyWith(fontWeight: FontWeight.bold);
          } 
          else if (tag == 'em') {
            newStyle = newStyle.copyWith(fontStyle: FontStyle.italic);
          } 
          else if (tag == 'span' && classAttr == 'altsize') {
            newStyle = newStyle.copyWith(fontSize: (newStyle.fontSize ?? 14) * 0.8);
          }

          if(tag == 'a') {
            newStyle = newStyle = newStyle.copyWith(color: Theme.of(context).brightness == Brightness.dark ? AppColors.linkBlueDark : AppColors.linkBlueLight);
          }

          // Gestion des cas spéciaux
          if (tag == 'sup') {
            final innerSpans = _parseHtml(context, inner, baseStyle.copyWith(fontSize: (baseStyle.fontSize ?? 14) * 0.7), inOneLine);
            spans.add(WidgetSpan(
              alignment: PlaceholderAlignment.top,
              child: Transform.translate(
                offset: const Offset(0, -4),
                child: RichText(text: TextSpan(children: innerSpans)),
              ),
            ));
            index = endIndex + closeTag.length;
            continue;
          }

          if (tag == 'p') {
            // Récursion avec le paramètre inOneLine
            spans.addAll(_parseHtml(context, inner, baseStyle, inOneLine));
            
            // On n'ajoute le saut de ligne QUE si inOneLine est faux
            if (!inOneLine) {
              spans.add(const TextSpan(text: '\n'));
            }
            index = endIndex + closeTag.length;
            continue;
          }

          if (classAttr != null) {
            // On gère le cas où il y a plusieurs classes : "bold large"
            final classes = classAttr.split(' ');
            for (final className in classes) {
              if(className == 'mk') {
                newStyle = isSearch && isWolContent
                ? newStyle.copyWith(
                    fontWeight: FontWeight.bold,
                    backgroundColor: Theme.of(context).brightness == Brightness.dark
                        ? AppColors.yellow86761E
                        : AppColors.yellowFFF9BB,
                  ) : newStyle.copyWith(fontWeight: FontWeight.bold);
              }
            }
          }

          // Récursion standard pour <strong>, <em>, <span>
          spans.addAll(_parseHtml(context, inner, newStyle, inOneLine));
          index = endIndex + closeTag.length;
        } 
        else {
          index = match.end;
        }
      }
    }
    return spans;
  }

  int _findClosingTag(String input, int start, String tag) {
    final openTag = RegExp('<$tag(\\s+[^>]*)?>', caseSensitive: false);
    final closeTag = RegExp('</$tag>', caseSensitive: false);

    int depth = 1;
    int index = start;
    while (index < input.length) {
      final openMatch = openTag.matchAsPrefix(input, index);
      final closeMatch = closeTag.matchAsPrefix(input, index);

      if (openMatch != null) {
        depth++;
        index = openMatch.end;
      } else if (closeMatch != null) {
        depth--;
        if (depth == 0) return index;
        index = closeMatch.end;
      } else {
        index++;
      }
    }
    return -1;
  }
}
