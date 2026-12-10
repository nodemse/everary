import 'dart:ui';

import 'package:collection/collection.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:everary/data/meps/meps_languages.dart';
import 'package:everary/data/meps/meps_scripts.dart';
import 'package:everary/data/models/meps_script.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/i18n/localization.dart';

class MepsLanguage {
  const MepsLanguage({
    required this.languageId,
    required this.symbol,
    required this.englishName,
    required this.vernacularName,
    required this.isoName,
    required this.isoAlpha2Code,
    required this.isoAlpha3Code,
    required this.primaryIetfCode,
    required this.primaryFallbackLanguageId,
    required this.associatedTextLanguageId,
    required this.isSignLanguage,
    required this.scriptId,
    required this.rsconf,
    required this.lib,
  });

  final int languageId;
  final String symbol;

  final String? englishName;
  final String? vernacularName;
  final String? isoName;

  final String? isoAlpha2Code;
  final String? isoAlpha3Code;
  final String? primaryIetfCode;

  final int? primaryFallbackLanguageId;
  final int? associatedTextLanguageId;

  final bool isSignLanguage;

  final int scriptId;

  final String? rsconf;
  final String? lib;

  MepsScript get script => MepsScripts.byId[scriptId]!;

  MepsLanguage? get primaryFallbackLanguage => MepsLanguages.byId[primaryFallbackLanguageId];

  MepsLanguage? get associatedTextLanguage => MepsLanguages.byId[associatedTextLanguageId];

  bool get isRtl => script.isRtl;

  String get vernacular => vernacularName ?? englishName ?? symbol;

  /// Codes que l'utilisateur peut taper pour retrouver la langue (symbole, IETF, ISO).
  List<String?> get searchCodes => [symbol, primaryIetfCode, isoAlpha2Code, isoAlpha3Code];

  /// Nom dans la langue décrite par [names] (voir `LanguageNameService.namesIn`),
  /// sinon nom anglais, sinon nom vernaculaire, sinon symbole.
  String localizedName(Map<int, String> names) {
    String? clean(String? s) => (s == null || s.trim().isEmpty) ? null : s;

    return clean(names[languageId]) ??
        clean(englishName) ??
        clean(vernacularName) ??
        symbol;
  }

  /// Dictionnaire de langue utilisé par les dialogues et `MepsLanguages.fromJson`.
  /// [name] : nom déjà traduit (par défaut le nom anglais).
  Map<String, dynamic> toMap({String? name}) => {
        'LanguageId': languageId,
        'MepsLanguageId': languageId,
        'MepsLanguage': symbol,
        'Symbol': symbol,
        'LanguageSymbol': symbol,
        'VernacularName': vernacularName ?? englishName ?? '',
        'LocalizedName': name ?? englishName ?? vernacular,
        'PrimaryIetfCode': primaryIetfCode ?? isoAlpha2Code ?? isoAlpha3Code ?? '',
        'PrimaryFallbackIetfCode': primaryFallbackLanguage?.primaryIetfCode ?? '',
        'IsSignLanguage': isSignLanguage ? 1 : 0,
        'ScriptInternalName': script.internalName,
        'ScriptDisplayName': script.displayName,
        'IsBidirectional': script.isBidirectional ? 1 : 0,
        'IsRTL': isRtl ? 1 : 0,
        'IsCharacterSpaced': script.isCharacterSpaced ? 1 : 0,
        'IsCharacterBreakable': script.isCharacterBreakable ? 1 : 0,
        'HasSystemDigits': script.hasSystemDigits ? 1 : 0,
        'RsConf': rsconf,
        'Lib': lib,
      };

  @override
  bool operator ==(Object other) => other is MepsLanguage && other.languageId == languageId;
  @override
  int get hashCode => languageId;

  Locale getSafeLocale() {
    final supported = AppLocalizations.supportedLocales;

    String lang = primaryIetfCode ?? isoAlpha2Code ?? isoAlpha3Code ?? '';
    String secureLang = primaryFallbackLanguage?.primaryIetfCode ?? primaryFallbackLanguage?.isoAlpha2Code ?? primaryFallbackLanguage?.isoAlpha3Code ?? '';

    // 1️⃣ Tester le code principal
    final matchPrimary = supported.firstWhereOrNull((loc) => loc.languageCode == lang);

    if (matchPrimary != null) {
      return matchPrimary;
    }

    // 2️⃣ Tester le secureCode
    final matchSecure = supported.firstWhereOrNull((loc) => loc.languageCode == secureLang);

    if (matchSecure != null) {
      return matchSecure;
    }

    // 3️⃣ Fallback anglais
    return const Locale('en');
  }
}