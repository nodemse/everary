import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';
import 'package:everary/shared/widgets/app_dropdown_menu.dart';
import 'package:sqflite/sqflite.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/data/databases/catalog_database.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/data/repositories/publication_repository.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';

/// Représente une publication + document choisis par l'utilisateur pour une
/// séance (cours biblique ou visite). C'est cette sélection qui est ensuite
/// transformée en ligne `Location` (Type=0) par PredicationRepository.
class PublicationDocumentSelection {
  final String keySymbol;
  final int issueTagNumber;
  final int? mepsLanguageId;
  final int documentId;
  final String publicationTitle;
  final String documentTitle;

  const PublicationDocumentSelection({
    required this.keySymbol,
    required this.issueTagNumber,
    required this.mepsLanguageId,
    required this.documentId,
    required this.publicationTitle,
    required this.documentTitle,
  });

  String get displayTitle => '$publicationTitle — $documentTitle';
}

/// Ouvre un dialogue de sélection Publication -> Document, en réutilisant la
/// même logique que l'ancien formulaire de visites (CatalogDatabase pour la
/// liste des publications, puis la base de la publication téléchargée pour
/// la liste des documents).
///
/// NB : on suppose que la table `Document` de chaque publication expose les
/// colonnes `DocumentId` et `Title`. Si ta base de publication utilise un
/// autre nom de colonne pour l'identifiant (ex: `MepsDocumentId`), ajuste la
/// ligne `documents = ...` plus bas.
Future<PublicationDocumentSelection?> showPublicationDocumentPicker(
  BuildContext context, {
  PublicationDocumentSelection? initial,
}) async {
  final catalogDb = CatalogDatabase().database;
  final publications = await catalogDb.rawQuery('''
    SELECT * FROM Publication
    WHERE MepsLanguageId = ? AND IssueTagNumber = 0
    ORDER BY Title ASC
  ''', [EverarySettings().libraryLanguage.value.languageId]);

  // Récupération des publications téléchargées sous forme d'objets Publication
  final List<Publication> downloadedPublications = PublicationRepository().getAllDownloadedPublications();

  Publication? selectedPublication;
  Publication? selectedDownloadedPub;
  List<Map<String, dynamic>> documents = [];
  Map<String, dynamic>? selectedDocument;

  // Pré-sélection si on édite/continue une séance existante.
  if (initial != null) {
    final foundPubMap = publications.firstWhere(
      (p) => p['KeySymbol'] == initial.keySymbol,
      orElse: () => <String, dynamic>{},
    );
    
    if (foundPubMap.isNotEmpty) {
      selectedPublication = Publication.fromJson(foundPubMap);

      // Chercher si elle fait partie des publications téléchargées
      selectedDownloadedPub = downloadedPublications.firstWhereOrNull(
        (pub) => pub.keySymbol == selectedPublication!.keySymbol,
      );

      if (selectedDownloadedPub != null && selectedDownloadedPub.databasePath != null) {
        final pubDb = await openReadOnlyDatabase(selectedDownloadedPub.databasePath!, singleInstance: false);
        final docs = await pubDb.rawQuery('SELECT * FROM Document ORDER BY Title ASC');
        await pubDb.close();
        documents = docs;

        selectedDocument = documents.firstWhere(
          (d) => d['DocumentId'] == initial.documentId,
          orElse: () => <String, dynamic>{},
        );
        if (selectedDocument.isEmpty) selectedDocument = null;
      }
    }
  }

  return showAppDialog<PublicationDocumentSelection>(
    context: context,
    titleText: i18n().predication_choose_publication,
    maxWidth: kMaxDialogWidth,
    content: StatefulBuilder(
      builder: (context, setDialogState) {
        Future<void> onPublicationSelected(Map<String, dynamic> pubMap) async {
          selectedPublication = Publication.fromJson(pubMap);
          selectedDocument = null;
          documents = [];
          setDialogState(() {});

          selectedDownloadedPub = downloadedPublications.firstWhereOrNull(
            (pub) => pub.keySymbol == selectedPublication!.keySymbol,
          );

          if (selectedDownloadedPub != null && selectedDownloadedPub!.databasePath != null) {
            final pubDb = await openReadOnlyDatabase(selectedDownloadedPub!.databasePath!, singleInstance: false);
            final docs = await pubDb.rawQuery('SELECT * FROM Document ORDER BY Title ASC');
            await pubDb.close();
            documents = docs;
          }
          setDialogState(() {});
        }

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppDropdownMenu<Map<String, dynamic>>(
              initialSelection: publications.firstWhereOrNull(
                (p) => p['KeySymbol'] == selectedPublication?.keySymbol,
              ),
              label: Text(i18n().predication_publication),
              expandedInsets: EdgeInsets.zero,
              dropdownMenuEntries: publications.map((publication) {
                return DropdownMenuEntry<Map<String, dynamic>>(
                  value: publication,
                  label: publication['Title'] as String,
                );
              }).toList(),
              onSelected: (value) {
                if (value != null) onPublicationSelected(value);
              },
            ),
            const SizedBox(height: AppSpacing.s12),
            if (documents.isNotEmpty)
              AppDropdownMenu<Map<String, dynamic>>(
                initialSelection: selectedDocument,
                enableSearch: false,
                selectOnly: true,
                label: Text(i18n().predication_document_chapter),
                expandedInsets: EdgeInsets.zero,
                dropdownMenuEntries: documents.map((document) {
                  return DropdownMenuEntry<Map<String, dynamic>>(
                    value: document,
                    label: document['Title'] as String,
                  );
                }).toList(),
                onSelected: (value) {
                  setDialogState(() => selectedDocument = value);
                },
              )
            else if (selectedPublication != null)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.s4),
                child: Text(
                  i18n().predication_publication_not_downloaded,
                  style: const TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ),
          ],
        );
      },
    ),
    buttons: [
      AppDialogButton(
        label: i18n().action_cancel_uppercase,
        closeDialog: true,
      ),
      AppDialogButton(
        label: i18n().action_done_uppercase,
        closeDialog: false,
        onPressed: (buildContext) {
          if (selectedPublication == null || selectedDocument == null) return;
          final publication = selectedPublication!;
          final document = selectedDocument!;
          
          Navigator.pop(
            buildContext,
            PublicationDocumentSelection(
              keySymbol: publication.keySymbol,
              issueTagNumber: publication.issueTagNumber,
              mepsLanguageId: publication.mepsLanguage.languageId,
              documentId: document['DocumentId'] as int,
              publicationTitle: publication.getTitle(),
              documentTitle: document['Title'] as String,
            ),
          );
        },
      ),
    ],
  );
}