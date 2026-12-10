import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'package:everary/app/services/system/path_service.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/storage/database_paths.dart';
import 'package:everary/data/models/meps_language.dart';
import 'package:everary/data/models/publication/pdf_publication.dart';

/// PDF importés et rangés comme des publications.
///
/// La base ne garde que le nom du fichier : le dossier est toujours [pdfDirectory].
class PdfPublicationsDatabase {
  static final PdfPublicationsDatabase _instance = PdfPublicationsDatabase._internal();
  factory PdfPublicationsDatabase() => _instance;
  PdfPublicationsDatabase._internal();

  late Database database;
  late Directory pdfDirectory;

  /// Incrémenté à chaque ajout / suppression : les pages de la bibliothèque l'écoutent pour se recharger.
  final ValueNotifier<int> revision = ValueNotifier(0);

  Future<void> initialize() async {
    pdfDirectory = Directory(p.join(PathService().publicationsDirectory.path, 'pdf'));
    if (!await pdfDirectory.exists()) await pdfDirectory.create(recursive: true);

    database = await openDatabase(
      getPdfPublicationsDatabasePath(),
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE PdfPublication (
            Id INTEGER PRIMARY KEY AUTOINCREMENT,
            KeySymbol TEXT NOT NULL,
            MepsLanguageId INTEGER NOT NULL,
            CategoryId INTEGER NOT NULL,
            AttributeId INTEGER NOT NULL DEFAULT 0,
            Year INTEGER NOT NULL DEFAULT 0,
            Title TEXT NOT NULL,
            FileName TEXT NOT NULL,
            ImportedOn TEXT NOT NULL,
            UNIQUE (KeySymbol, MepsLanguageId)
          )
        ''');
        await db.execute('CREATE INDEX IX_PdfPublication_Language ON PdfPublication (MepsLanguageId, CategoryId)');
      },
    );
  }

  List<PdfPublication> _map(List<Map<String, dynamic>> rows) =>
      rows.map(PdfPublication.fromRow).whereType<PdfPublication>().toList();

  Future<List<PdfPublication>> getFromCategory(int categoryId, MepsLanguage language, {int? year}) async {
    try {
      final rows = await database.query(
        'PdfPublication',
        where: year == null
            ? 'CategoryId = ? AND MepsLanguageId = ?'
            : 'CategoryId = ? AND MepsLanguageId = ? AND Year = ?',
        whereArgs: [categoryId, language.languageId, ?year],
        orderBy: 'Title COLLATE NOCASE',
      );
      return _map(rows);
    } catch (e, s) {
      AppLogger.logger.e('Erreur lecture des PDF', error: e, stackTrace: s);
      return [];
    }
  }

  /// Catégories contenant au moins un PDF dans cette langue.
  Future<Set<int>> getCategoryIds(MepsLanguage language) async {
    try {
      final rows = await database.rawQuery(
        'SELECT DISTINCT CategoryId FROM PdfPublication WHERE MepsLanguageId = ?',
        [language.languageId],
      );
      return rows.map((r) => r['CategoryId'] as int).toSet();
    } catch (_) {
      return {};
    }
  }

  Future<Set<int>> getYears(int categoryId, int mepsLanguageId) async {
    try {
      final rows = await database.rawQuery(
        'SELECT DISTINCT Year FROM PdfPublication WHERE CategoryId = ? AND MepsLanguageId = ?',
        [categoryId, mepsLanguageId],
      );
      return rows.map((r) => r['Year'] as int).toSet();
    } catch (_) {
      return {};
    }
  }

  Future<PdfPublication?> getBySymbol(String keySymbol, MepsLanguage language) async {
    final rows = await database.query(
      'PdfPublication',
      where: 'KeySymbol = ? AND MepsLanguageId = ?',
      whereArgs: [keySymbol, language.languageId],
      limit: 1,
    );
    return _map(rows).firstOrNull;
  }

  /// Copie [source] dans [pdfDirectory] et l'enregistre (remplace un PDF du même symbole / langue).
  Future<PdfPublication?> importPdf({
    required File source,
    required String keySymbol,
    required MepsLanguage language,
    required int categoryId,
    required int attributeId,
    required int year,
    required String title,
  }) async {
    final fileName = '${keySymbol}_${language.symbol}.pdf';
    final target = File(p.join(pdfDirectory.path, fileName));
    if (p.equals(source.path, target.path) == false) {
      await source.copy(target.path);
    }

    await database.insert(
      'PdfPublication',
      {
        'KeySymbol': keySymbol,
        'MepsLanguageId': language.languageId,
        'CategoryId': categoryId,
        'AttributeId': attributeId,
        'Year': year,
        'Title': title,
        'FileName': fileName,
        'ImportedOn': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    revision.value++;
    return getBySymbol(keySymbol, language);
  }

  Future<void> delete(PdfPublication pdf) async {
    await database.delete('PdfPublication', where: 'Id = ?', whereArgs: [pdf.id]);
    try {
      if (await pdf.file.exists()) await pdf.file.delete();
    } catch (_) {}
    revision.value++;
  }
}
