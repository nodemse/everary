/// Associe chaque élément local à sa fiche de l'API par clé naturelle : les deux listes n'ont pas
/// forcément le même ordre ni la même longueur. Une fiche porte deux clés, avec la langue
/// (`pub-imc_F_8_AUDIO`) et sans (`pub-imc_8_AUDIO`) ; le catalogue local utilise la seconde.
Map<String, Map<String, dynamic>> indexByNaturalKey(Object? apiMedia) => {
  if (apiMedia is List)
    for (final item in apiMedia)
      if (item is Map)
        for (final key in [item['naturalKey'], item['languageAgnosticNaturalKey']])
          if (key != null) '$key': item.cast<String, dynamic>(),
};
