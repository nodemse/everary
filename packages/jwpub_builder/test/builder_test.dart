import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:jwpub_builder/jwpub_builder.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';

class _Sqlite3Exec implements SqlExecutor {
  final Database db;
  _Sqlite3Exec(this.db);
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

// 1×1 JPEG valide
final _jpeg = base64Decode('/9j/4AAQSkZJRgABAQEASABIAAD/2wBDAP//////////////////////////////////////////////////////////////////////////////////////wgALCAABAAEBAREA/8QAFBABAAAAAAAAAAAAAAAAAAAAAP/aAAgBAQABPxA=');

void main() {
  templatesTest();
  final parser = BibleRefParser(const [
    BibleBookRef(43, ['Jean', 'Jn']),
    BibleBookRef(39, ['Malachie', 'Mal']),
    BibleBookRef(46, ['1 Corinthiens', '1 Co']),
  ]);

  test('chiffrement : aller-retour + dérivation de clé identique à gwt (3_gwt_2026)', () {
    final k = derivePubKey(3, 'gwt', 2026, 0);
    expect(k.key.length, 16);
    final blob = encryptContent('<p>Éphésiens « test » — ’</p>', k);
    expect(decryptContent(blob, k), '<p>Éphésiens « test » — ’</p>');
  });

  test('parseur biblique', () {
    final r = parser.find('Voir Jean 17:17, Mal. 2:13-16 et 1 Corinthiens 13:4–7 ; Jeanne 3:4');
    expect(r.map((e) => e.coordinates).toList(), ['43:17:17-43:17:17', '39:2:13-39:2:16', '46:13:4-46:13:7']);
  });

  test('génère un .jwpub complet et relisible', () async {
    final tmp = Directory.systemTemp.createTempSync('jwpub_test');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final builder = JwpubBuilder(
      openDb: (path) async => _Sqlite3Exec(sqlite3.open(path)),
      workDir: tmp,
      bibleParser: parser,
      resolveVerse: (b, c, v, c2, v2) async => (first: b * 1000 + c * 10 + v, last: b * 1000 + c2 * 10 + v2),
    );
    final meta = PublicationMeta(title: 'Test éditeur', symbol: 'tst', year: 2026);
    final docs = [
      DocumentDraft(id: 'a', title: 'Couverture', kind: DocKind.cover, html: '<header><h1 class="coverTtl">TEST ÉDITEUR</h1></header>'),
      DocumentDraft(
        id: 'b',
        title: 'Premier article',
        kind: DocKind.studyArticle,
        tocGroup: 'Chapitres',
        html: '''<header><p class="contextTtl">CHAPITRE 1</p><h1>Premier article</h1></header>
<div class="bodyTxt">
<p class="qu"><strong>1-2.</strong> Que dit Jean 17:17 ?</p>
<p><span class="parNum" data-pnum="9"></span>La vérité (Mal. 2:13) est précieuse.<span class="fn" data-fnid="7">x</span></p>
<p><span class="parNum"></span>Deuxième paragraphe avec éléments <strong>gras</strong> et <em>italique</em>.</p>
<div id="f1"><figure><img src="file:///x/y/images/pic.jpg" alt="Une image"><figcaption class="figcaption"><p>Légende de l’image (voir Jean 3:16).</p></figcaption></figure></div>
</div>
<div class="groupFootnote"><div class="fn-ref" data-fnid="7"><p><a class="fn-symbol">z</a> Texte de la note.</p></div></div>''',
      ),
    ];
    final r = await builder.build(meta, docs, [MediaFile(fileName: 'pic.jpg', bytes: Uint8List.fromList(_jpeg), mime: 'image/jpeg', width: 1, height: 1)]);
    for (final i in r.issues) {
      // ignore: avoid_print
      print(i);
    }
    expect(r.hasErrors, isFalse);

    // --- relecture comme le fait Everary ---
    final top = ZipDecoder().decodeBytes(r.jwpub);
    expect(top.files.map((f) => f.name).toList(), ['manifest.json', 'contents']);
    final manifest = jsonDecode(utf8.decode(top.findFile('manifest.json')!.content));
    expect(manifest['publication']['symbol'], 'tst');
    final contents = ZipDecoder().decodeBytes(top.findFile('contents')!.content);
    expect(contents.findFile('tst_F.db'), isNotNull);
    expect(contents.findFile('pic.jpg'), isNotNull);
    final dbFile = File('${tmp.path}/read.db')..writeAsBytesSync(contents.findFile('tst_F.db')!.content as List<int>);
    final db = sqlite3.open(dbFile.path);
    addTearDown(db.dispose);

    final k = derivePubKey(3, 'tst', 2026, 0);
    final rows = db.select('SELECT DocumentId, Class, Content, ContentLength, ParagraphCount FROM Document ORDER BY DocumentId');
    expect(rows.length, 2);
    final html = decryptContent(Uint8List.fromList(rows[1]['Content'] as List<int>), k);
    expect(rows[1]['ContentLength'], utf8.encode(html).length);
    expect(html, contains('href="jwpub://b/NWTR/43:17:17-43:17:17"'));
    expect(html, contains('href="jwpub://b/NWTR/39:2:13-39:2:13"'));
    expect(html, contains('src="jwpub-media://pic.jpg"'));
    expect(html, contains('class="groupFootnote"'));
    expect(html, contains('data-rel-pid'));

    // positions d'octets des paragraphes = vrais <p> du HTML déchiffré
    final bytes = utf8.encode(html);
    final pars = db.select('SELECT ParagraphIndex, BeginPosition, EndPosition FROM DocumentParagraph WHERE DocumentId=1 ORDER BY ParagraphIndex');
    expect(pars.length, rows[1]['ParagraphCount']);
    for (final p in pars) {
      final s = utf8.decode(bytes.sublist(p['BeginPosition'] as int, p['EndPosition'] as int));
      expect(s, contains('data-pid="${p['ParagraphIndex']}"'));
      expect(s.startsWith('<'), isTrue);
      expect(s.endsWith('>'), isTrue);
    }

    expect(db.select('SELECT * FROM Footnote').length, 1);
    final fn = decryptContent(Uint8List.fromList(db.select('SELECT Content FROM Footnote').first['Content'] as List<int>), k);
    expect(fn, contains('Texte de la note.'));
    expect(fn, isNot(contains('fn-symbol')));
    final q = db.select('SELECT * FROM Question');
    expect(q.length, 1);
    expect(q.first['TargetParagraphNumberLabel'], 1);
    expect(db.select('SELECT * FROM BibleCitation').length, 3); // Jean 17:17, Mal 2:13, Jean 3:16 (légende)
    expect(db.select('SELECT * FROM Multimedia WHERE FilePath="pic.jpg"').length, 1);
    expect(db.select('SELECT * FROM DocumentMultimedia').length, 1);
    final toc = db.select('SELECT Title, ParentPublicationViewItemId, DefaultDocumentId FROM PublicationViewItem ORDER BY PublicationViewItemId');
    expect(toc.map((e) => e['Title']).toList(), ['Couverture', 'Chapitres', 'Premier article']);
    expect(db.select('PRAGMA integrity_check').first.values.first, 'ok');
    // les 51 tables du schéma de référence existent
    final names = db.select("SELECT name FROM sqlite_master WHERE type='table'").map((e) => e['name']).toSet();
    expect(names.containsAll(kJwpubTableNames), isTrue);
  });
}

void templatesTest() {
  test('chaque modèle de document passe le processeur sans erreur', () async {
    final proc = HtmlProcessor(bibleParser: BibleRefParser(kFrenchBibleBooks));
    for (final k in DocKind.values) {
      final r = await proc.process(documentTemplate(k, title: 'T'), docTitle: k.label);
      expect(r.issues.where((i) => i.error), isEmpty, reason: k.label);
      expect(r.paragraphs, isNotEmpty, reason: k.label);
    }
    expect(proc.autoLinkOnly('<p>Voir Rév. 21:4 et Ps 83:18</p>'), allOf(contains('66:21:4-66:21:4'), contains('19:83:18-19:83:18')));
  });
}
