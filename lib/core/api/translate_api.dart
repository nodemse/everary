import 'package:html/dom.dart';
import 'package:html/parser.dart';

import 'package:everary/app/services/config/settings_service.dart';
import 'package:everary/core/api/jw_api.dart';
import 'package:everary/core/api/api_service.dart';
import 'package:everary/core/logging/app_logger.dart';

Future<Map<String, dynamic>> fetchTranslation(String text, {String? sourceLang, String? targetLang}) async {
  final language = EverarySettings().libraryLanguage.value;
  final lang = targetLang ?? language.primaryIetfCode ?? language.isoAlpha2Code ?? 'en';

  // Appel de la méthode corrigée de ApiService
  final uri = ApiService.buildTranslateUri(
    text: text,
    targetLang: lang,
    sourceLang: sourceLang,
  );

  try {
    final response = await JwApi.httpGetUri(uri);
    
    if (response.statusCode == 200) {
      return response.data; // Retourne le JSON décodé de SimplyTranslate
    } 
    else {
      AppLogger.logger.e('Erreur API SimplyTranslate: ${response.statusCode} - ${response.data}');
      throw Exception('Erreur API: ${response.statusCode}');
    }
  } 
  catch (e) {
    AppLogger.logger.e('Erreur de connexion : $e');
    throw Exception('Erreur de connexion : $e');
  }
}

Future<String> translateHtml(String htmlInput, String sourceLang, String targetLang) async {
  var document = parse(htmlInput);
  var pidElements = document.querySelectorAll('[data-pid]');
  
  // Extraction sécurisée du TEXTE brut pour éviter de corrompre le HTML
  List<String> textsToTranslate = [];
  List<Element> validElements = []; 
  
  for (var element in pidElements) {
    String text = element.text.trim(); // Utilisation de .text à la place de .innerHtml
    if (text.isNotEmpty) {
      textsToTranslate.add(text);
      validElements.add(element); // On garde la référence de l'élément à mettre à jour
    }
  }
  
  // Séparateur isolé avec des espaces pour éviter les fusions de mots indésirables
  const String separator = ' ___JWSEP___ ';
  const int maxLength = 3500; // Marge de sécurité pour l'URL globale
  
  List<String> allTranslated = [];
  List<String> batch = [];
  int currentLength = 0;
  
  // Sous-fonction pour centraliser le traitement d'un lot (batch)
  Future<void> processBatch(List<String> currentBatch) async {
    String combinedText = currentBatch.join(separator);
    try {
      var result = await fetchTranslation(
        combinedText, 
        sourceLang: sourceLang, 
        targetLang: targetLang
      );
      
      // Nouvelle clé issue du backend en Go : 'translated_text'
      String translatedHtml = result['translated_text'] ?? '';
      
      // Expression régulière flexible pour contrer les espaces ajoutés par le traducteur
      RegExp regExp = RegExp(r'\s*___JWSEP___\s*');
      List<String> splitResults = translatedHtml.split(regExp);
      
      allTranslated.addAll(splitResults);
    } catch (e) {
      AppLogger.logger.e('Échec de la traduction du lot: \$e');
      // Solution de secours : si l'API échoue, on conserve le texte d'origine pour éviter le décalage
      allTranslated.addAll(currentBatch);
    }
  }
  
  // Groupement des textes en lots (Batching)
  for (var text in textsToTranslate) {
    int textLength = text.length + separator.length;
    
    if (currentLength + textLength > maxLength && batch.isNotEmpty) {
      await processBatch(batch);
      
      // Réinitialisation pour le lot suivant
      batch = [text];
      currentLength = textLength;
    } else {
      batch.add(text);
      currentLength += textLength;
    }
  }
  
  // Traduction du tout dernier lot restant
  if (batch.isNotEmpty) {
    await processBatch(batch);
  }
  
  // Réinjection précise des traductions
  for (int i = 0; i < validElements.length; i++) {
    if (i < allTranslated.length) {
      validElements[i].text = allTranslated[i].trim();
    }
  }
  
  return document.outerHtml;
}