import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';

import 'bible_refs.dart';
import 'crypto.dart';
import 'html_processor.dart';
import 'image_info.dart';
import 'models.dart';
import 'schema_sql.dart';
import 'sql_executor.dart';

class BuildResult {
  /// Contenu du fichier `.jwpub` (zip).
  final Uint8List jwpub;
  final String fileName;
  final List<BuildIssue> issues;
  final Map<String, dynamic> manifest;
  const BuildResult(this.jwpub, this.fileName, this.issues, this.manifest);
  bool get hasErrors => issues.any((i) => i.error);
}

/// Construit un `.jwpub` complet : base SQLite (schéma de référence) + images + manifest.
class JwpubBuilder {
  final SqlOpener openDb;
  final Directory workDir;
  final BibleRefParser? bibleParser;
  final VerseIdResolver? resolveVerse;

  /// Base des `MepsDocumentId` (par défaut dérivée du symbole/année pour éviter les collisions).
  final int? mepsDocumentIdBase;

  JwpubBuilder({required this.openDb, required this.workDir, this.bibleParser, this.resolveVerse, this.mepsDocumentIdBase});

  Future<BuildResult> build(PublicationMeta meta, List<DocumentDraft> docs, List<MediaFile> mediaFiles) async {
    final issues = <BuildIssue>[];
    if (docs.isEmpty) throw ArgumentError('La publication ne contient aucun document.');
    if (!RegExp(r'^[A-Za-z0-9\-]+$').hasMatch(meta.symbol)) {
      throw ArgumentError('Symbole invalide « ${meta.symbol} » : lettres, chiffres et tirets uniquement.');
    }

    final media = {for (final m in mediaFiles) m.fileName: m};
    final key = derivePubKey(meta.mepsLanguageIndex, meta.symbol, meta.year, meta.issueTagNumber);
    final proc = HtmlProcessor(bibleParser: bibleParser, media: media, bibleVersion: meta.bibleVersion, resolveVerse: resolveVerse);

    // 1) HTML -> documents traités
    final processed = <ProcessedDocument>[];
    for (final d in docs) {
      final r = await proc.process(d.html, docTitle: d.title);
      processed.add(r);
      issues.addAll(r.issues);
    }

    // 2) Base SQLite
    await workDir.create(recursive: true);
    final dbName = '${meta.fileName}.db';
    final dbPath = '${workDir.path}/$dbName';
    final f = File(dbPath);
    if (f.existsSync()) f.deleteSync();
    final db = await openDb(dbPath);
    try {
      for (final s in kJwpubSchemaStatements) {
        await db.execute(s);
      }
      await db.begin();
      await _fill(db, meta, docs, processed, media, key, issues);
      await db.commit();
    } finally {
      await db.close();
    }
    final dbBytes = f.readAsBytesSync();

    // 3) contents (zip, entrées non compressées comme dans les publications officielles)
    final contents = Archive();
    void add(String name, Uint8List bytes) => contents.addFile(ArchiveFile(name, bytes.length, bytes)..compression = CompressionType.none);
    add(dbName, dbBytes);
    final used = <String>{
      for (final p in processed)
        for (final m in p.media) m.fileName,
    };
    for (final m in mediaFiles) {
      // On embarque les images utilisées + couverture/vignettes/bandeaux (catalogue)
      if (used.contains(m.fileName) || _manifestImageType(m.fileName) != null) add(m.fileName, m.bytes);
    }
    final contentsZip = Uint8List.fromList(ZipEncoder().encode(contents));
    final expanded = contents.files.fold<int>(0, (s, e) => s + e.size);

    // 4) manifest.json
    final manifest = _manifest(meta, dbBytes, contentsZip, expanded, media);
    final top = Archive();
    final manifestBytes = Uint8List.fromList(utf8.encode(const JsonEncoder.withIndent('\t').convert(manifest)));
    top.addFile(ArchiveFile('manifest.json', manifestBytes.length, manifestBytes));
    top.addFile(ArchiveFile('contents', contentsZip.length, contentsZip)..compression = CompressionType.none);
    final jwpub = Uint8List.fromList(ZipEncoder().encode(top));
    return BuildResult(jwpub, meta.jwpubName, issues, manifest);
  }

  // ----------------------------------------------------------------------------------------------------

  int _base(PublicationMeta m) {
    if (mepsDocumentIdBase != null) return mepsDocumentIdBase!;
    final h = sha1.convert(utf8.encode('${m.symbol}_${m.year}_${m.issueTagNumber}')).bytes;
    final n = (h[0] << 8 | h[1]) % 8000;
    return 1200000000 + n * 100000;
  }

  String? _manifestImageType(String name) {
    if (name.contains('_cvr')) return 'c';
    if (name.contains('_sqr-')) return 't';
    if (name.contains('_lsr-')) return 'lsr';
    if (name.contains('_pnr-')) return 'pnr';
    return null;
  }

  Map<String, dynamic> _manifest(PublicationMeta m, Uint8List db, Uint8List contentsZip, int expanded, Map<String, MediaFile> media) {
    final now = DateTime.now().toUtc();
    final ts = '${now.toIso8601String().split('.').first}Z';
    final images = <Map<String, dynamic>>[];
    for (final mf in media.values) {
      final t = _manifestImageType(mf.fileName);
      if (t == null) continue;
      final size = readImageSize(mf.bytes);
      final w = mf.width ?? size?.width ?? 0;
      final h = mf.height ?? size?.height ?? 0;
      images.add({'signature': '${sha1.convert(mf.bytes)}:$w:$h', 'fileName': mf.fileName, 'type': t, 'attribute': 'r', 'width': w, 'height': h});
    }
    final issueId = m.issueTagNumber;
    return {
      'name': m.jwpubName,
      'hash': sha256.convert(contentsZip).toString(),
      'timestamp': ts,
      'version': 1,
      'expandedSize': expanded,
      'contentFormat': 'z-a',
      'htmlValidated': false,
      'mepsPlatformVersion': '2.10',
      'mepsBuildNumber': m.mepsBuildNumber,
      'publication': {
        'fileName': '${m.fileName}.db',
        'type': 1,
        'title': m.title,
        'shortTitle': m.shortTitle,
        'displayTitle': '${m.shortTitle}  (${m.symbol})',
        'referenceTitle': m.shortTitle,
        'undatedReferenceTitle': m.shortTitle,
        'titleRich': m.title,
        'displayTitleRich': '${m.shortTitle}  (${m.symbol})',
        'referenceTitleRich': m.shortTitle,
        'undatedReferenceTitleRich': m.shortTitle,
        'symbol': m.symbol,
        'uniqueEnglishSymbol': m.symbol,
        'uniqueSymbol': m.symbol,
        'undatedSymbol': m.symbol,
        'englishSymbol': m.symbol,
        'language': m.mepsLanguageIndex,
        'hash': sha1.convert(db).toString(),
        'timestamp': ts,
        'minPlatformVersion': 1,
        'schemaVersion': 9,
        'year': m.year,
        'issueId': issueId,
        'issueNumber': 0,
        'variation': '',
        'publicationType': m.publicationType,
        'rootSymbol': m.symbol,
        'rootYear': m.year,
        'rootLanguage': 0,
        'images': images,
        'categories': [m.categorySymbol],
        'attributes': [],
        'issueAttributes': [],
        'issueProperties': {
          'title': '',
          'undatedTitle': '',
          'coverTitle': '',
          'titleRich': '',
          'undatedTitleRich': '',
          'coverTitleRich': '',
          'symbol': '',
          'undatedSymbol': '',
        },
      },
    };
  }

  Future<void> _fill(
    SqlExecutor db,
    PublicationMeta m,
    List<DocumentDraft> docs,
    List<ProcessedDocument> proc,
    Map<String, MediaFile> media,
    PubKey key,
    List<BuildIssue> issues,
  ) async {
    String slug(String s) => s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-').replaceAll(RegExp(r'^-+|-+$'), '');

    await db.insert('INSERT INTO android_metadata (locale) VALUES (?)', ['en_US']);
    await db.insert(
      'INSERT INTO Publication (PublicationId, VersionNumber, Type, Title, TitleRich, RootSymbol, RootYear, RootMepsLanguageIndex, ShortTitle, ShortTitleRich, DisplayTitle, DisplayTitleRich, ReferenceTitle, ReferenceTitleRich, UndatedReferenceTitle, UndatedReferenceTitleRich, Symbol, UndatedSymbol, UniqueSymbol, EnglishSymbol, UniqueEnglishSymbol, IssueTagNumber, IssueNumber, Variation, Year, VolumeNumber, MepsLanguageIndex, PublicationType, PublicationCategorySymbol, BibleVersionForCitations, HasPublicationChapterNumbers, HasPublicationSectionNumbers, FirstDatedTextDateOffset, LastDatedTextDateOffset, MepsBuildNumber) '
      'VALUES (1, 9, 1, ?, NULL, ?, ?, 0, ?, NULL, ?, NULL, ?, NULL, ?, NULL, ?, ?, ?, ?, ?, ?, 0, \'\', ?, 0, ?, ?, ?, ?, 0, 0, 19691231, 19691231, ?)',
      [
        m.title,
        m.symbol,
        m.year,
        m.shortTitle,
        '${m.shortTitle}  (${m.symbol})',
        m.shortTitle,
        m.shortTitle,
        m.symbol,
        m.symbol,
        m.symbol,
        m.symbol,
        m.symbol,
        '${m.issueTagNumber}',
        m.year,
        m.mepsLanguageIndex,
        m.publicationType,
        m.categorySymbol,
        m.bibleVersion,
        m.mepsBuildNumber,
      ],
    );
    await db.insert('INSERT INTO PublicationCategory (PublicationId, Category) VALUES (1, ?)', [m.categorySymbol]);
    await db.insert('INSERT INTO PublicationYear (PublicationId, Year) VALUES (1, ?)', [m.year]);

    // --- Multimédia : une ligne par fichier utilisé (dédupliqué) ---
    final mmId = <String, int>{};
    Future<int> mediaRow(String fileName, String alt, ProcessedDocument p, MediaUse use) async {
      final existing = mmId[fileName];
      if (existing != null) return existing;
      final mf = media[fileName];
      if (mf == null) return 0;
      final size = readImageSize(mf.bytes);
      final isSvg = mf.mime == 'image/svg+xml';
      final capBlob = use.captionHtml == null ? null : encryptContent(use.captionHtml!, key);
      final id = await db.insert(
        'INSERT INTO Multimedia (LinkMultimediaId, DataType, MajorType, MinorType, Width, Height, MimeType, Label, LabelRich, Caption, CaptionRich, CaptionContent, CreditLine, CreditLineRich, CreditLineContent, CategoryType, FilePath, KeySymbol, Track, MepsDocumentId, MepsLanguageIndex, IssueTagNumber, SuppressZoom, SizeConstraint, Specialty, Edition) '
        'VALUES (NULL, 0, ?, ?, ?, ?, ?, ?, NULL, ?, NULL, ?, \'\', NULL, NULL, ?, ?, NULL, NULL, NULL, ?, 0, 0, NULL, NULL, NULL)',
        [
          isSvg ? 3 : 1,
          isSvg ? 4 : 1,
          isSvg ? null : (mf.width ?? size?.width),
          isSvg ? null : (mf.height ?? size?.height),
          mf.mime,
          alt,
          use.captionText,
          capBlob,
          mf.categoryType,
          mf.fileName,
          fileName.contains('_univ_') ? null : m.mepsLanguageIndex,
        ],
      );
      return mmId[fileName] = id;
    }

    final base = _base(m);
    final hyperlinkIds = <String, int>{};
    var tocParents = <String, int>{};
    int? lastGroupId;
    String? lastGroup;

    // --- Vue / table des matières ---
    await db.insert('INSERT INTO PublicationView (PublicationViewId, Name, Symbol) VALUES (1, ?, ?)', ['JW App Publication', 'jwpub']);
    await db.insert('INSERT INTO PublicationViewSchema (SchemaType, DataType) VALUES (0, ?)', ['name']);

    Future<int> viewItem(int parent, String title, int? defaultDoc, bool group) async {
      final id = await db.insert(
        'INSERT INTO PublicationViewItem (PublicationViewId, ParentPublicationViewItemId, Title, TitleRich, SchemaType, ChildTemplateSchemaType, DefaultDocumentId) VALUES (1, ?, ?, NULL, 0, ?, ?)',
        [parent, title, group ? 0 : null, defaultDoc ?? -1],
      );
      await db.insert('INSERT INTO PublicationViewItemField (PublicationViewItemId, Value, ValueRich, Type) VALUES (?, ?, NULL, ?)', [id, title, 'name']);
      if (!group && defaultDoc != null) {
        await db.insert('INSERT INTO PublicationViewItemDocument (PublicationViewItemId, DocumentId) VALUES (?, ?)', [id, defaultDoc]);
      }
      return id;
    }

    // --- Documents ---
    for (var i = 0; i < docs.length; i++) {
      final d = docs[i];
      final p = proc[i];
      final title = d.title.isNotEmpty ? d.title : (p.title.isNotEmpty ? p.title : 'Document ${i + 1}');
      final blob = encryptContent(p.html, key);
      final contentLen = utf8.encode(p.html).length;
      final mepsId = base + i;

      // Notes
      int? firstFn, lastFn;
      for (final fn in p.footnotes) {
        final id = await db.insert(
          'INSERT INTO Footnote (DocumentId, FootnoteIndex, Type, Content, BibleVerseId, ParagraphOrdinal) VALUES (?, ?, 0, ?, NULL, ?)',
          [i, fn.index, encryptContent(fn.html, key), fn.paragraphOrdinal],
        );
        firstFn ??= id;
        lastFn = id;
      }
      // Citations
      int? firstBc, lastBc;
      final docHyperlinks = <List<Object?>>[];
      for (final c in p.citations) {
        var hid = hyperlinkIds[c.link];
        if (hid == null) {
          hid = await db.insert(
            'INSERT INTO Hyperlink (Link, MajorType, KeySymbol, Track, MepsDocumentId, MepsLanguageIndex, IssueTagNumber, Specialty, Edition) VALUES (?, NULL, NULL, NULL, NULL, 3, 0, NULL, NULL)',
            [c.link],
          );
          hyperlinkIds[c.link] = hid;
        }
        final bcId = await db.insert(
          'INSERT INTO BibleCitation (DocumentId, BlockNumber, ElementNumber, FirstBibleVerseId, LastBibleVerseId, BibleVerseId, ParagraphOrdinal, MarginalClassification, SortPosition, HyperlinkId) VALUES (?, ?, ?, ?, ?, NULL, ?, 0, ?, ?)',
          [i, c.block, c.element, c.firstVerseId, c.lastVerseId, c.paragraphOrdinal, c.sortPosition, hid],
        );
        firstBc ??= bcId;
        lastBc = bcId;
        docHyperlinks.add([i, hid, c.paragraphOrdinal, c.paragraphOrdinal, c.sortPosition]);
      }
      for (final h in docHyperlinks) {
        await db.insert(
          'INSERT INTO DocumentHyperlink (DocumentId, HyperlinkId, BeginParagraphOrdinal, EndParagraphOrdinal, SortPosition) VALUES (?, ?, ?, ?, ?)',
          h,
        );
      }

      await db.insert(
        'INSERT INTO Document (DocumentId, PublicationId, MepsDocumentId, MepsLanguageIndex, Class, Type, SectionNumber, ChapterNumber, Title, TitleRich, TocTitle, TocTitleRich, ContextTitle, ContextTitleRich, FeatureTitle, FeatureTitleRich, Subtitle, SubtitleRich, FeatureSubtitle, FeatureSubtitleRich, Content, FirstFootnoteId, LastFootnoteId, FirstBibleCitationId, LastBibleCitationId, ParagraphCount, HasMediaLinks, HasLinks, FirstPageNumber, LastPageNumber, ContentLength, PreferredPresentation, ContentReworkedDate, HasPronunciationGuide) '
        'VALUES (?, 1, ?, ?, ?, 0, 0, NULL, ?, NULL, ?, NULL, ?, NULL, NULL, NULL, NULL, NULL, NULL, NULL, ?, ?, ?, ?, ?, ?, ?, ?, NULL, NULL, ?, ?, NULL, 0)',
        [
          i,
          mepsId,
          m.mepsLanguageIndex,
          d.kind.docClass,
          title,
          d.tocTitle ?? title,
          d.contextTitle,
          blob,
          firstFn,
          lastFn,
          firstBc,
          lastBc,
          p.paragraphs.length,
          p.media.isEmpty ? 0 : 1,
          (p.citations.isEmpty && p.otherLinks.isEmpty) ? 0 : 1,
          contentLen,
          'text',
        ],
      );
      await db.insert('INSERT INTO TextUnit (TextUnitId, Type, Id) VALUES (?, ?, ?)', [i, 'Document', i]);
      await db.insert('INSERT INTO DocumentMetadata (DocumentId, MetadataKey, Value, ValueRich) VALUES (?, ?, ?, NULL)', [i, 'MEPS:Title', title]);
      await db.insert('INSERT INTO DocumentMetadata (DocumentId, MetadataKey, Value, ValueRich) VALUES (?, ?, ?, NULL)', [
        i,
        'MEPS:PreferredPresentation',
        'text',
      ]);
      await db.insert('INSERT INTO DocumentMetadata (DocumentId, MetadataKey, Value, ValueRich) VALUES (?, ?, ?, NULL)', [
        i,
        'WEB:URLSegment',
        slug(title).isEmpty ? 'doc-$i' : slug(title),
      ]);

      for (final pp in p.paragraphs) {
        await db.insert(
          'INSERT INTO DocumentParagraph (DocumentId, ParagraphIndex, ParagraphNumberLabel, BeginPosition, EndPosition) VALUES (?, ?, NULL, ?, ?)',
          [i, pp.pid, pp.begin, pp.end],
        );
      }
      for (final q in p.questions) {
        await db.insert(
          'INSERT INTO Question (DocumentId, QuestionIndex, Content, ParagraphOrdinal, TargetParagraphOrdinal, TargetParagraphNumberLabel) VALUES (?, ?, ?, ?, ?, ?)',
          [i, q.index, encryptContent(q.html, key), q.paragraphOrdinal, q.targetOrdinal, q.targetLabel],
        );
      }
      for (final use in p.media) {
        final id = await mediaRow(use.fileName, use.alt, p, use);
        if (id == 0) continue;
        await db.insert('INSERT INTO DocumentMultimedia (DocumentId, MultimediaId, BeginParagraphOrdinal, EndParagraphOrdinal) VALUES (?, ?, ?, ?)', [
          i,
          id,
          use.paragraphOrdinal,
          use.paragraphOrdinal,
        ]);
      }

      // Table des matières
      if (d.inToc) {
        var parent = -1;
        final g = d.tocGroup;
        if (g != null && g.isNotEmpty) {
          if (g != lastGroup) {
            lastGroupId = await viewItem(-1, g, null, true);
            lastGroup = g;
            tocParents[g] = lastGroupId;
          }
          parent = lastGroupId!;
        } else {
          lastGroup = null;
        }
        await viewItem(parent, d.tocTitle ?? title, i, false);
      }
    }

    // Couverture/vignettes : lignes Multimedia « catalogue » non liées à un document (utile aux écrans de bibliothèque)
    for (final mf in media.values) {
      if (mmId.containsKey(mf.fileName)) continue;
      final t = _manifestImageType(mf.fileName);
      if (t == null) continue;
      final size = readImageSize(mf.bytes);
      await db.insert(
        'INSERT INTO Multimedia (DataType, MajorType, MinorType, Width, Height, MimeType, Label, Caption, CreditLine, CategoryType, FilePath, MepsLanguageIndex, IssueTagNumber, SuppressZoom) VALUES (0, 1, 1, ?, ?, ?, ?, \'\', \'\', ?, ?, ?, 0, 0)',
        [
          mf.width ?? size?.width,
          mf.height ?? size?.height,
          mf.mime,
          m.title,
          mf.categoryType,
          mf.fileName,
          mf.fileName.contains('_univ_') ? null : m.mepsLanguageIndex,
        ],
      );
    }
  }
}
