// Usage : dart run tool/build_cli.dart <project.json> <sortie.jwpub> [dossier_images]
// project.json : {"meta":{…}, "documents":[{…DocumentDraft…}]}
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:jwpub_builder/jwpub_builder.dart';
import 'package:sqlite3/sqlite3.dart';

class _Exec implements SqlExecutor {
  final Database db;
  _Exec(this.db);
  @override
  Future<void> execute(String sql, [List<Object?> args = const []]) async => db.execute(sql, args);
  @override
  Future<int> insert(String sql, [List<Object?> args = const []]) async {
    db.execute(sql, args);
    return db.lastInsertRowId;
  }

  @override
  Future<void> begin() async => db.execute('BEGIN');
  @override
  Future<void> commit() async => db.execute('COMMIT');
  @override
  Future<void> close() async => db.dispose();
}

Future<void> main(List<String> a) async {
  final j = jsonDecode(File(a[0]).readAsStringSync());
  final meta = PublicationMeta.fromJson(j['meta']);
  final docs = [for (final d in j['documents']) DocumentDraft.fromJson(d)];
  final media = <MediaFile>[];
  if (a.length > 2) {
    for (final f in Directory(a[2]).listSync().whereType<File>()) {
      final name = f.uri.pathSegments.last;
      final bytes = Uint8List.fromList(f.readAsBytesSync());
      final s = readImageSize(bytes);
      media.add(MediaFile(fileName: name, bytes: bytes, mime: mimeForFileName(name), width: s?.width, height: s?.height, categoryType: name.contains('_cvr') ? 15 : name.contains('_sqr') ? 9 : 8));
    }
  }
  final tmp = Directory.systemTemp.createTempSync('jwpub_cli');
  final r = await JwpubBuilder(openDb: (p) async => _Exec(sqlite3.open(p)), workDir: tmp, bibleParser: BibleRefParser(kFrenchBibleBooks)).build(meta, docs, media);
  File(a[1]).writeAsBytesSync(r.jwpub);
  for (final i in r.issues) {
    stderr.writeln(i);
  }
  stdout.writeln('OK ${a[1]} (${r.jwpub.length} octets)');
  tmp.deleteSync(recursive: true);
}
