// Vérifie que le .jwpub généré est relu correctement par le DÉCODEUR D'EVERARY (jwpub_decode.dart) :
// flutter test test/publication_editor_roundtrip_test.dart
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:everary/data/jwpub/jwpub_decode.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jwpub_builder/jwpub_builder.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Même rôle que SqfliteExecutor (editor_export_service.dart), sans tirer toute l'app (clés secrètes absentes en test).
class _Exec implements SqlExecutor {
  final Database db;
  _Exec(this.db);
  static Future<_Exec> open(String path) async {
    final db = await openDatabase(path, singleInstance: false);
    await db.rawQuery('PRAGMA journal_mode=OFF');
    await db.rawQuery('PRAGMA synchronous=OFF');
    return _Exec(db);
  }

  @override
  Future<void> execute(String sql, [List<Object?> args = const []]) => db.execute(sql, args);
  @override
  Future<int> insert(String sql, [List<Object?> args = const []]) => db.rawInsert(sql, args);
  @override
  Future<void> begin() async {}
  @override
  Future<void> commit() async {}
  @override
  Future<void> close() => db.close();
}

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  test('jwpub généré -> relu avec le décodeur d’Everary', () async {
    final tmp = Directory.systemTemp.createTempSync('everary_rt');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final meta = PublicationMeta(title: 'Aller-retour', symbol: 'rt', year: 2026);
    final docs = [
      DocumentDraft(id: '1', title: 'Chapitre 1', html: '<header><h1>Chapitre 1</h1></header><div class="bodyTxt"><p><span class="parNum"></span>Voir Jean 17:17 et Ps 83:18.</p></div>'),
    ];
    final built = await JwpubBuilder(
      openDb: _Exec.open,
      workDir: tmp,
      bibleParser: BibleRefParser(kFrenchBibleBooks),
      resolveVerse: (b, c, v, c2, v2) async => (first: b * 100000 + c * 100 + v, last: b * 100000 + c2 * 100 + v2),
    ).build(meta, docs, const []);
    expect(built.hasErrors, isFalse);

    final top = ZipDecoder().decodeBytes(built.jwpub);
    final contents = ZipDecoder().decodeBytes(top.findFile('contents')!.content);
    final dbPath = '${tmp.path}/read.db';
    File(dbPath).writeAsBytesSync(contents.findFile('rt_F.db')!.content);
    final db = await openDatabase(dbPath, readOnly: true, singleInstance: false);
    final row = (await db.rawQuery('SELECT Content FROM Document WHERE DocumentId = 0')).first;
    final pub = (await db.rawQuery('SELECT MepsLanguageIndex, Symbol, Year, IssueTagNumber FROM Publication')).first;
    // exactement comme Everary : hash = SHA-256(langue_symbole_année) XOR constante
    final hash = getPublicationHash(pub['MepsLanguageIndex'] as int, pub['Symbol'] as String, pub['Year'] as int, int.parse(pub['IssueTagNumber'] as String));
    final html = decodeBlobContent(Uint8List.fromList(row['Content'] as List<int>), hash);
    expect(html, contains('jwpub://b/NWTR/43:17:17-43:17:17'));
    expect(html, contains('jwpub://b/NWTR/19:83:18-19:83:18'));
    expect(utf8.encode(html).length, (await db.rawQuery('SELECT ContentLength FROM Document')).first['ContentLength']);
    await db.close();
  });
}
