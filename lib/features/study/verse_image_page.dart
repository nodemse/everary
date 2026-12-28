import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/core/ui/icons.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/data/everary/bible_ref.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/widgets/everary_ui.dart';

/// Fond des versets sur le second écran, proposé en premier.
const String _screenBackground = 'assets/webapp/images/background_verse.png';

const List<({List<Color> colors, Color text, String? image})> _styles = [
  (colors: [Color(0xFF1B2233), Color(0xFF05070C)], text: Color(0xFFF7F7F5), image: _screenBackground),
  (colors: [Color(0xFF4A6DA7), Color(0xFF243B66)], text: Colors.white, image: null),
  (colors: [Color(0xFFF6EEDC), Color(0xFFE8D7B4)], text: Color(0xFF4A3218), image: null),
  (colors: [Color(0xFF2F6B45), Color(0xFF123322)], text: Colors.white, image: null),
  (colors: [Color(0xFF9C4668), Color(0xFF4B1F33)], text: Colors.white, image: null),
  (colors: [Color(0xFF111111), Color(0xFF000000)], text: Color(0xFFEDEDED), image: null),
  (colors: [Color(0xFFFFFFFF), Color(0xFFF1F1F1)], text: Color(0xFF222222), image: null),
];

/// Image d'un verset à partager.
class VerseImagePage extends StatefulWidget {
  const VerseImagePage({super.key, required this.reference});
  final BibleRef reference;

  @override
  State<VerseImagePage> createState() => _VerseImagePageState();
}

class _VerseImagePageState extends State<VerseImagePage> {
  final GlobalKey _boundary = GlobalKey();
  late final Future<String> _text = widget.reference.text();
  int _style = 0;
  bool _story = false;

  Future<void> _share() async {
    final render = _boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await render.toImage(pixelRatio: 1080 / render.size.width);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    final Uint8List bytes = data!.buffer.asUint8List();
    final name = 'verset-${widget.reference.key.replaceAll(':', '-')}.png';
    if (isDesktop()) {
      await FilePicker.saveFile(fileName: name, bytes: bytes);
    } else {
      final file = File(p.join((await getTemporaryDirectory()).path, name));
      await file.writeAsBytes(bytes);
      await SharePlus.instance.share(ShareParams(files: [XFile(file.path)]));
    }
  }

  @override
  Widget build(BuildContext context) {
    final style = _styles[_style];
    return EveraryPage(
      title: i18n().img_title,
      subTitle: widget.reference.label,
      body: FutureBuilder<String>(
        future: _text,
        builder: (context, snapshot) {
          final text = snapshot.data;
          if (text == null) return const Center(child: CircularProgressIndicator());
          if (text.isEmpty) return Center(child: Text(i18n().rp_no_bible));
          return Column(
            children: [
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.s16),
                    child: AspectRatio(
                      aspectRatio: _story ? 9 / 16 : 1,
                      child: FittedBox(
                        child: RepaintBoundary(
                          key: _boundary,
                          child: Container(
                            width: 360,
                            height: _story ? 640 : 360,
                            padding: const EdgeInsets.all(30),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: style.colors),
                              image: style.image == null ? null : DecorationImage(image: AssetImage(style.image!), fit: BoxFit.cover),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Expanded(
                                  child: Center(
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: SizedBox(
                                        width: 300,
                                        child: Text(
                                          '« $text »',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(color: style.text, fontSize: 24, height: 1.45, fontWeight: FontWeight.w500),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Text(
                                  widget.reference.label,
                                  style: TextStyle(color: style.text.withValues(alpha: 0.85), fontSize: 16, fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Wrap(
                spacing: AppSpacing.s12,
                children: [
                  for (var i = 0; i < _styles.length; i++)
                    InkWell(
                      onTap: () => setState(() => _style = i),
                      child: CircleAvatar(
                        radius: 18,
                        backgroundColor: i == _style ? Theme.of(context).primaryColor : Colors.grey,
                        child: CircleAvatar(
                          radius: 16,
                          backgroundColor: _styles[i].colors.first,
                          backgroundImage: _styles[i].image == null ? null : AssetImage(_styles[i].image!),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.s12),
              Wrap(
                spacing: AppSpacing.s8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  ChoiceChip(label: Text(i18n().img_square), selected: !_story, onSelected: (_) => setState(() => _story = false)),
                  ChoiceChip(label: Text(i18n().img_story), selected: _story, onSelected: (_) => setState(() => _story = true)),
                  FilledButton.icon(onPressed: _share, icon: const Icon(JwIcons.share), label: Text(i18n().img_share)),
                ],
              ),
              const SizedBox(height: AppSpacing.s16),
            ],
          );
        },
      ),
    );
  }
}
