import 'dart:typed_data';

/// Types de documents (`Document.Class`) pris en charge par l'éditeur.
enum DocKind {
  cover('39', 'Couverture'),
  titlePage('18', 'Page de titre'),
  contents('68', 'Sommaire'),
  article('11', 'Article'),
  feature('10', 'Chronique / encadré'),
  studyArticle('40', 'Article d’étude');

  final String docClass;
  final String label;
  const DocKind(this.docClass, this.label);

  static DocKind fromClass(String c) => DocKind.values.firstWhere((k) => k.docClass == c, orElse: () => DocKind.article);
}

/// Métadonnées de la publication.
class PublicationMeta {
  String title;
  String shortTitle;
  String symbol; // ex. « gwt »
  int year;
  int mepsLanguageIndex; // 3 = français
  String languageSymbol; // 'F' (suffixe du fichier : gwt_F.jwpub)
  int issueTagNumber; // 0 pour un livre
  String publicationType; // 'Book', 'Brochure', 'Watchtower'…
  String categorySymbol; // 'bk', 'br'…
  String bibleVersion; // 'NWTR' : version des citations
  int mepsBuildNumber;

  PublicationMeta({
    this.title = 'Nouvelle publication',
    String? shortTitle,
    this.symbol = 'new',
    int? year,
    this.mepsLanguageIndex = 3,
    this.languageSymbol = 'F',
    this.issueTagNumber = 0,
    this.publicationType = 'Book',
    this.categorySymbol = 'bk',
    this.bibleVersion = 'NWTR',
    this.mepsBuildNumber = 14563,
  })  : shortTitle = shortTitle ?? title,
        year = year ?? DateTime.now().year;

  String get fileName => '${symbol}_$languageSymbol';
  String get jwpubName => '$fileName.jwpub';

  Map<String, dynamic> toJson() => {
        'title': title,
        'shortTitle': shortTitle,
        'symbol': symbol,
        'year': year,
        'mepsLanguageIndex': mepsLanguageIndex,
        'languageSymbol': languageSymbol,
        'issueTagNumber': issueTagNumber,
        'publicationType': publicationType,
        'categorySymbol': categorySymbol,
        'bibleVersion': bibleVersion,
        'mepsBuildNumber': mepsBuildNumber,
      };

  factory PublicationMeta.fromJson(Map<String, dynamic> j) => PublicationMeta(
        title: j['title'] ?? 'Nouvelle publication',
        shortTitle: j['shortTitle'],
        symbol: j['symbol'] ?? 'new',
        year: j['year'],
        mepsLanguageIndex: j['mepsLanguageIndex'] ?? 3,
        languageSymbol: j['languageSymbol'] ?? 'F',
        issueTagNumber: j['issueTagNumber'] ?? 0,
        publicationType: j['publicationType'] ?? 'Book',
        categorySymbol: j['categorySymbol'] ?? 'bk',
        bibleVersion: j['bibleVersion'] ?? 'NWTR',
        mepsBuildNumber: j['mepsBuildNumber'] ?? 14563,
      );
}

/// Un document de la publication (une page de la table des matières).
class DocumentDraft {
  String id;
  String title;
  String? tocTitle;
  String? contextTitle;
  DocKind kind;
  String html; // HTML tel que produit par l'éditeur
  bool inToc;
  String? tocGroup; // titre du regroupement dans la table des matières

  DocumentDraft({
    required this.id,
    required this.title,
    this.tocTitle,
    this.contextTitle,
    this.kind = DocKind.article,
    this.html = '',
    this.inToc = true,
    this.tocGroup,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'tocTitle': tocTitle,
        'contextTitle': contextTitle,
        'kind': kind.docClass,
        'html': html,
        'inToc': inToc,
        'tocGroup': tocGroup,
      };

  factory DocumentDraft.fromJson(Map<String, dynamic> j) => DocumentDraft(
        id: j['id'],
        title: j['title'] ?? '',
        tocTitle: j['tocTitle'],
        contextTitle: j['contextTitle'],
        kind: DocKind.fromClass(j['kind'] ?? '11'),
        html: j['html'] ?? '',
        inToc: j['inToc'] ?? true,
        tocGroup: j['tocGroup'],
      );
}

/// Image fournie à la publication (le nom devient `jwpub-media://<fileName>` dans le HTML).
class MediaFile {
  final String fileName;
  final Uint8List bytes;
  final String mime;
  final int? width;
  final int? height;

  /// 15 = couverture, 9 = vignette carrée, 8 = contenu (valeurs de `Multimedia.CategoryType`).
  final int categoryType;

  const MediaFile({
    required this.fileName,
    required this.bytes,
    required this.mime,
    this.width,
    this.height,
    this.categoryType = 8,
  });
}

/// Problème rencontré pendant la génération (non bloquant sauf `error`).
class BuildIssue {
  final String documentTitle;
  final String message;
  final bool error;
  const BuildIssue(this.documentTitle, this.message, {this.error = false});
  @override
  String toString() => '${error ? 'ERREUR' : 'Avertissement'} [$documentTitle] $message';
}
