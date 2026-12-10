import 'dart:io';

import 'package:collection/collection.dart';
import 'package:path/path.dart' as p;

import 'package:everary/data/databases/pdf_publications_database.dart';
import 'package:everary/data/meps/meps_languages.dart';
import 'package:everary/data/models/meps_language.dart';
import 'package:everary/data/models/publication/publication_attribute.dart';
import 'package:everary/data/models/publication/publication_category.dart';

/// PDF importé par l'utilisateur et rangé comme une publication
/// (catégorie + sous-catégorie), affiché dans la bibliothèque.
///
/// Le fichier d'origine doit être nommé `symbole_langue.pdf` (ex. `lff_F.pdf`).
class PdfPublication {
  final int id;
  final String keySymbol;
  final MepsLanguage mepsLanguage;
  /// null = PDF « hors catégorie » ([noCategoryId]) : conservé mais absent de la bibliothèque
  /// (PDF téléchargés depuis un lien et ouverts directement).
  final PublicationCategory? category;
  final PublicationAttribute attribute;
  final int year;
  final String title;
  final String fileName;
  final String importedOn;

  const PdfPublication({
    required this.id,
    required this.keySymbol,
    required this.mepsLanguage,
    required this.category,
    required this.attribute,
    required this.year,
    required this.title,
    required this.fileName,
    required this.importedOn,
  });

  /// Identifiant de catégorie des PDF rangés hors bibliothèque (aucune vraie catégorie n'a l'id 0).
  static const int noCategoryId = 0;

  File get file => File(p.join(PdfPublicationsDatabase().pdfDirectory.path, fileName));

  static PdfPublication? fromRow(Map<String, dynamic> row) {
    final language = MepsLanguages.fromId(row['MepsLanguageId'] as int?);
    final int categoryId = row['CategoryId'] as int? ?? noCategoryId;
    final category = PublicationCategory.all.firstWhereOrNull((c) => c.id == categoryId);
    if (language == null || (category == null && categoryId != noCategoryId)) return null;

    return PdfPublication(
      id: row['Id'] as int,
      keySymbol: row['KeySymbol'] as String,
      mepsLanguage: language,
      category: category,
      attribute: PublicationAttribute.getAttributeById(row['AttributeId'] as int? ?? 0) ?? PublicationAttribute.all.first,
      year: row['Year'] as int? ?? 0,
      title: row['Title'] as String? ?? '',
      fileName: row['FileName'] as String,
      importedOn: row['ImportedOn'] as String? ?? '',
    );
  }

  /// `symbole_langue.pdf` → (symbole, langue). Le symbole peut lui-même contenir des « _ ».
  static ({String keySymbol, MepsLanguage language})? parseFileName(String name) {
    final base = p.basename(name);
    if (p.extension(base).toLowerCase() != '.pdf') return null;

    final stem = p.basenameWithoutExtension(base);
    final sep = stem.lastIndexOf('_');
    if (sep <= 0 || sep == stem.length - 1) return null;

    final keySymbol = stem.substring(0, sep).trim();
    final language = MepsLanguages.fromSymbol(stem.substring(sep + 1).trim());
    if (keySymbol.isEmpty || language == null) return null;

    return (keySymbol: keySymbol, language: language);
  }
}
