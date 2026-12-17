import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:jwpub_builder/jwpub_builder.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import 'package:everary/app/services/system/path_service.dart';

/// Un projet de publication en cours d'écriture : `<documents>/publication_projects/<id>/{project.json, images/}`.
class EditorProject {
  final String id;
  PublicationMeta meta;
  final List<DocumentDraft> docs;
  final Directory dir;

  EditorProject({required this.id, required this.meta, required this.docs, required this.dir});

  Directory get imagesDir => Directory(p.join(dir.path, 'images'));
  File get file => File(p.join(dir.path, 'project.json'));

  static Directory get root => Directory(p.join(PathService().documentsDirectory.path, 'publication_projects'));

  /// Nouveau projet : couverture + page de titre + un premier article.
  static Future<EditorProject> create(PublicationMeta meta) async {
    final id = const Uuid().v4();
    final dir = Directory(p.join(root.path, id));
    await Directory(p.join(dir.path, 'images')).create(recursive: true);
    final proj = EditorProject(id: id, meta: meta, docs: [], dir: dir);
    proj.docs.addAll([
      DocumentDraft(id: const Uuid().v4(), title: 'Couverture', kind: DocKind.cover, inToc: true, html: documentTemplate(DocKind.cover, publicationTitle: meta.title)),
      DocumentDraft(id: const Uuid().v4(), title: 'Page de titre', kind: DocKind.titlePage, inToc: false, html: documentTemplate(DocKind.titlePage, publicationTitle: meta.title)),
      DocumentDraft(id: const Uuid().v4(), title: 'Premier article', kind: DocKind.article, html: documentTemplate(DocKind.article, title: 'Premier article')),
    ]);
    await proj.save();
    return proj;
  }

  static Future<List<EditorProject>> loadAll() async {
    final r = root;
    if (!await r.exists()) return [];
    final out = <EditorProject>[];
    for (final e in r.listSync().whereType<Directory>()) {
      final f = File(p.join(e.path, 'project.json'));
      if (!f.existsSync()) continue;
      try {
        out.add(_fromJson(jsonDecode(await f.readAsString()), e));
      } catch (_) {/* projet illisible : ignoré */}
    }
    out.sort((a, b) => b.file.lastModifiedSync().compareTo(a.file.lastModifiedSync()));
    return out;
  }

  static EditorProject _fromJson(Map<String, dynamic> j, Directory dir) => EditorProject(
        id: j['id'],
        meta: PublicationMeta.fromJson(Map<String, dynamic>.from(j['meta'])),
        docs: [for (final d in j['documents']) DocumentDraft.fromJson(Map<String, dynamic>.from(d))],
        dir: dir,
      );

  Future<void> save() async {
    await dir.create(recursive: true);
    final tmp = File('${file.path}.tmp');
    await tmp.writeAsString(jsonEncode({'id': id, 'meta': meta.toJson(), 'documents': docs.map((d) => d.toJson()).toList()}));
    await tmp.rename(file.path); // écriture atomique : pas de projet à moitié écrit
  }

  Future<void> delete() async {
    if (await dir.exists()) await dir.delete(recursive: true);
  }

  // ---------------------------------------------------------------------------------------------- images

  Future<List<MediaFile>> loadMedia() async {
    if (!await imagesDir.exists()) return [];
    final out = <MediaFile>[];
    for (final f in imagesDir.listSync().whereType<File>()) {
      final name = p.basename(f.path);
      final bytes = Uint8List.fromList(await f.readAsBytes());
      final size = readImageSize(bytes);
      out.add(MediaFile(
        fileName: name,
        bytes: bytes,
        mime: mimeForFileName(name),
        width: size?.width,
        height: size?.height,
        categoryType: name.contains('_cvr') ? 15 : (name.contains('_sqr') ? 9 : 8),
      ));
    }
    return out;
  }

  /// Copie une image dans le projet et renvoie ses infos pour l'éditeur (nom stable : `<symbole>_univ_cnt_<n>.<ext>`).
  Future<Map<String, dynamic>> addImage(File src, {String? role}) async {
    await imagesDir.create(recursive: true);
    final ext = p.extension(src.path).toLowerCase().replaceFirst('.', '');
    final safeExt = ['jpg', 'jpeg', 'png', 'gif', 'webp', 'svg'].contains(ext) ? (ext == 'jpeg' ? 'jpg' : ext) : 'jpg';
    String name;
    if (role == 'cvr') {
      name = '${meta.symbol}_${meta.languageSymbol}_cvr.$safeExt';
    } else {
      var n = 1;
      do {
        name = '${meta.symbol}_univ_cnt_${n++}.$safeExt';
      } while (File(p.join(imagesDir.path, name)).existsSync());
    }
    final bytes = await src.readAsBytes();
    await File(p.join(imagesDir.path, name)).writeAsBytes(bytes, flush: true);
    final size = readImageSize(Uint8List.fromList(bytes));
    return {'fileName': name, 'width': size?.width, 'height': size?.height, 'alt': ''};
  }
}
