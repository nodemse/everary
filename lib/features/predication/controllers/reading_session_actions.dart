import 'package:material_ui/material_ui.dart';

import 'package:everary/data/repositories/predication_repository.dart';
import 'package:everary/features/predication/pages/publication_picker.dart';
import 'package:everary/features/workship/pages/attribution_picker_page.dart';
import 'package:everary/shared/dialogs/messages.dart';


/// À appeler depuis ta page de lecture (document_page) quand l'utilisateur
/// veut enregistrer ce qu'il vient de lire dans un cours biblique.
///
/// Tu fournis la publication/le document en cours de lecture ainsi que le
/// repère (paragraphe ou verset) sur lequel il se trouve — rien d'autre
/// n'est demandé à l'utilisateur à part "à qui l'attribuer".
///
/// Exemple d'appel depuis document_page :
/// ```dart
/// logBibleStudySessionFromReading(
///   context,
///   keySymbol: publication.keySymbol,
///   issueTagNumber: publication.issueTagNumber,
///   mepsLanguageId: publication.mepsLanguageId,
///   documentId: document.documentId,
///   publicationTitle: publication.title,
///   documentTitle: document.title,
///   blockType: 1, // 1 = paragraphe, 2 = verset
///   blockId: currentParagraphId,
/// );
/// ```
Future<void> logBibleStudySessionFromReading(
  BuildContext context, {
  required String keySymbol,
  required int issueTagNumber,
  int? mepsLanguageId,
  required int documentId,
  required String publicationTitle,
  required String documentTitle,
  required int blockType, // 1 = paragraphe, 2 = verset
  required int blockId,
}) async {
  final repository = PredicationRepository();
  final publication = PublicationDocumentSelection(
    keySymbol: keySymbol,
    issueTagNumber: issueTagNumber,
    mepsLanguageId: mepsLanguageId,
    documentId: documentId,
    publicationTitle: publicationTitle,
    documentTitle: documentTitle,
  );

  // Si un seul étudiant a une séance "à faire" dans cette publication, on lui
  // attribue directement la lecture, sans rien redemander.
  final active = await repository.getActiveStudiesForPublication(publication);

  int bibleStudyId;
  String personName;

  if (active.length == 1) {
    bibleStudyId = active.first['BibleStudyId'] as int;
    personName = '${active.first['FirstName']} ${active.first['LastName']}'.trim();
  } else {
    final existingStudies = await repository.getBibleStudiesWithStudents();
    if (!context.mounted) return;

    final target = await showAttributionPicker(
      context,
      title: 'Attribuer ce cours biblique à qui ?',
      existingItems: existingStudies,
      idKey: 'BibleStudyId',
    );
    if (target == null) return;

    if (target.existingId != null) {
      bibleStudyId = target.existingId!;
      final row = existingStudies.firstWhere((r) => r['BibleStudyId'] == bibleStudyId);
      personName = '${row['FirstName']} ${row['LastName']}'.trim();
    } else if (target.newPersonResult != null) {
      final result = target.newPersonResult!;
      final personId = await repository.insertPerson(result.person);
      if (result.deviceContactId != null) {
        await repository.linkPersonToDeviceContact(personId, result.deviceContactId!);
      }
      await repository.ensureDefaultStatus(personId);
      bibleStudyId = await repository.createOrGetBibleStudyForPerson(personId);
      personName = result.person.fullName;
    } else if (target.pickedPersonId != null) {
      final person = await repository.getPersonById(target.pickedPersonId!);
      bibleStudyId = await repository.createOrGetBibleStudyForPerson(target.pickedPersonId!);
      personName = person?.fullName ?? '';
    } else {
      return;
    }
  }

  // Le repère cliqué est déjà le bon : aucune question supplémentaire.
  final res = await repository.registerBibleStudyReading(
    bibleStudyId: bibleStudyId,
    publication: publication,
    blockType: blockType,
    blockId: blockId,
  );

  if (!context.mounted) return;
  final label = blockType == 2 ? 'verset' : 'paragraphe';
  String two(int n) => n.toString().padLeft(2, '0');
  final nextTxt = res.next == null
      ? ''
      : '${two(res.next!.day)}/${two(res.next!.month)} à ${two(res.next!.hour)}h${two(res.next!.minute)}';
  switch (res.kind) {
    case 'completed':
      final from = res.doneFrom;
      showBottomMessage('Cours effectué'
          '${from != null ? ' ($label $from à ${blockId - 1})' : ''}. '
          'Prochain cours le $nextTxt : à partir du $label $blockId.');
      break;
    case 'moved':
      showBottomMessage('Départ du cours de $personName déplacé au $label $blockId.');
      break;
    default:
      showBottomMessage('Cours de $personName : départ au $label $blockId.');
  }
}

/// À appeler depuis ta page de lecture (document_page) quand l'utilisateur
/// veut enregistrer ce qu'il vient de lire dans une visite. Mêmes
/// paramètres que [logBibleStudySessionFromReading].
Future<void> logVisitSessionFromReading(
  BuildContext context, {
  required String keySymbol,
  required int issueTagNumber,
  int? mepsLanguageId,
  required int documentId,
  required String publicationTitle,
  required String documentTitle,
  required int blockType, // 1 = paragraphe, 2 = verset
  required int blockId,
}) async {
  final repository = PredicationRepository();
  final publication = PublicationDocumentSelection(
    keySymbol: keySymbol,
    issueTagNumber: issueTagNumber,
    mepsLanguageId: mepsLanguageId,
    documentId: documentId,
    publicationTitle: publicationTitle,
    documentTitle: documentTitle,
  );

  final existingVisits = await repository.getVisitsWithPersons();
  if (!context.mounted) return;

  final target = await showAttributionPicker(
    context,
    title: 'Attribuer cette visite à qui ?',
    existingItems: existingVisits,
    idKey: 'NewVisitId',
  );
  if (target == null) return;

  int newVisitId;
  String personName;

  if (target.existingId != null) {
    newVisitId = target.existingId!;
    final row = existingVisits.firstWhere((r) => r['NewVisitId'] == newVisitId);
    personName = '${row['FirstName']} ${row['LastName']}'.trim();
  } else if (target.newPersonResult != null) {
    final result = target.newPersonResult!;
    final personId = await repository.insertPerson(result.person);
    if (result.deviceContactId != null) {
      await repository.linkPersonToDeviceContact(personId, result.deviceContactId!);
    }
    newVisitId = await repository.createOrGetVisitForPerson(personId);
    personName = result.person.fullName;
  } else if (target.pickedPersonId != null) {
    final person = await repository.getPersonById(target.pickedPersonId!);
    newVisitId = await repository.createOrGetVisitForPerson(target.pickedPersonId!);
    personName = person?.fullName ?? '';
  } else {
    return;
  }

  await repository.addVisitSession(
    newVisitId: newVisitId,
    publication: publication,
    blockType: blockType,
    blockId: blockId,
  );

  if (context.mounted) {
    showBottomMessage('Visite ajoutée pour $personName.');
  }
}