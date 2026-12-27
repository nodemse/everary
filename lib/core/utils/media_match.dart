/// Associe chaque élément local à sa fiche de l'API par clé naturelle : les deux listes n'ont pas
/// forcément le même ordre ni la même longueur.
Map<String, Map<String, dynamic>> indexByNaturalKey(Object? apiMedia) => {
  if (apiMedia is List)
    for (final item in apiMedia)
      if (item is Map && item['naturalKey'] != null) '${item['naturalKey']}': item.cast<String, dynamic>(),
};
