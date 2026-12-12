import 'package:material_ui/material_ui.dart';

import 'package:everary/core/ui/app_dimens.dart';
import 'package:everary/data/models/media/media.dart';
import 'package:everary/data/models/meps_language.dart';
import 'package:everary/data/online/wol_service.dart';
import 'package:everary/data/models/publication/publication.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/dialogs/app_dialogs.dart';
import 'package:everary/shared/dialogs/language_dialog.dart';
import 'package:everary/shared/dialogs/language_dialog_pub.dart';

/// Tous les dialogues de langues partagent le même cadre (titre, largeur, bouton « Terminé »).
Future<T?> _showLanguagesDialog<T>(BuildContext context, Widget content) {
  return showAppDialog<T>(
    context: context,
    titleText: i18n().action_languages,
    maxWidth: kMaxDialogWidth,
    useHorizontalPadding: true,
    content: content,
    buttons: [
      AppDialogButton(label: i18n().action_done_uppercase),
    ],
  );
}

/// Dialogue de langues de la bibliothèque / médias / articles.
Future<dynamic> showLanguageDialog(
  BuildContext context, {
  String? firstSelectedLanguage,
  Map<String, dynamic> languagesListJson = const {},
  Media? media,
  String type = 'library',
}) {
  return _showLanguagesDialog<dynamic>(
    context,
    LanguageDialogContent(
      selectedLanguageSymbol: firstSelectedLanguage,
      languagesListJson: languagesListJson,
      media: media,
      type: type,
    ),
  );
}

/// Dictionnaire d'une langue compatible avec les dialogues et MepsLanguages.fromJson.
Map<String, dynamic> mepsLanguageToMap(MepsLanguage l) => l.toMap();

/// Choix de PLUSIEURS langues (cases à cocher, le dialogue reste ouvert jusqu'à « Terminé »).
/// Retourne les langues cochées (au moins une), sous forme de dictionnaires de langue.
Future<List<Map<String, dynamic>>> showMultiLanguageDialog(
  BuildContext context, {
  required List<MepsLanguage> selected,
  String type = 'library',
}) async {
  final selection = ValueNotifier<List<Map<String, dynamic>>>([
    for (final language in selected) language.toMap(),
  ]);

  await _showLanguagesDialog<dynamic>(
    context,
    LanguageDialogContent(multiSelection: selection, type: type),
  );

  final result = List<Map<String, dynamic>>.from(selection.value);
  selection.dispose();
  return result;
}

/// Dialogue de langues d'une publication (téléchargement possible).
Future<Publication?> showLanguagePubDialog(
  BuildContext context,
  Publication? publication, {
  int? mepsDocumentId,
  int? bookNumber,
  int? datedInt,
  List<WolOtherLanguage> articleLanguages = const [],
  void Function(WolOtherLanguage language)? onArticleLanguageSelected,
}) {
  return _showLanguagesDialog<Publication>(
    context,
    LanguagesPubDialogContent(
      publication: publication,
      mepsDocumentId: mepsDocumentId,
      bookNumber: bookNumber,
      datedInt: datedInt,
      articleLanguages: articleLanguages,
      onArticleLanguageSelected: onArticleLanguageSelected,
    ),
  );
}

/// Dialogue de choix de la langue de l'application.
/// Retourne `{Symbol, Name, LocalizedName, VernacularName, PrimaryIetfCode, Locale, ...}`.
Future<Map<String, dynamic>?> showLanguagesAppDialog(BuildContext context) {
  return _showLanguagesDialog<Map<String, dynamic>>(
    context,
    const LanguageDialogContent(type: kLanguageDialogTypeApp),
  );
}