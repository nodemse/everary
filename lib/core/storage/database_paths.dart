import 'dart:io';

import 'package:path/path.dart' as p;

import 'package:everary/app/services/system/path_service.dart';
import 'package:everary/core/utils/platform_utils.dart';

/// Sur le Web, on retourne une String (le nom virtuel de la BD).
/// Sur Desktop/Mobile, on retourne le chemin complet du fichier.
String _getDbPath(String dbName, {bool isUserData = false}) {
  if (isWeb()) {
    // Sur le Web, on ne peut pas utiliser de dossiers physiques.
    // On retourne simplement le nom du fichier que SQLite Web stockera dans IndexedDB.
    return dbName;
  } else {
    // Pour Desktop/Mobile, on utilise le chemin physique habituel.
    final directory = isUserData 
        ? PathService().userDataDirectory 
        : PathService().databasesDirectory;

    return p.join(directory.path, dbName);
  }
}

// --- Fonctions mises à jour ---

// Note : J'ai changé le type de retour en "dynamic" ou "String" 
// car l'objet File ne peut pas exister sur le Web.
// Si tes fonctions d'ouverture de DB attendent un chemin, String est idéal.

String getMepsUnitDatabasePath() => _getDbPath('mepsunit.db');

String getCatalogDatabasePath() => _getDbPath('catalog.db');

String getMediatorDatabasePath() => _getDbPath('mediator.db');

/// Ancienne base des articles : lue une seule fois pour migrer vers [getWebContentDatabasePath].
String getArticlesDatabasePath() => _getDbPath('articles.db');

/// Base commune du contenu web de jw.org (articles de la Home + nouveautés).
String getWebContentDatabasePath() => _getDbPath('web_content.db');

String getTilesDatabasePath() => _getDbPath('TilesCache.db');

String getPubCollectionsDatabasePath() => _getDbPath('pub_collections.db');

String getMediaCollectionsDatabasePath() => _getDbPath('media_collections.db');

String getHistoryDatabasePath() => _getDbPath('history.db');

String getPdfPublicationsDatabasePath() => _getDbPath('pdf_publications.db');

String getUserdataDatabasePath() => _getDbPath('userData.db', isUserData: true);

/// Date de dernière modification de mepsunit.db (en ms).
/// Sert de clé de cache : si la base est mise à jour, les caches mémoire des
/// dialogues de langues sont automatiquement invalidés.
int getMepsUnitDatabaseStamp() {
  if (isWeb()) return 0;
  try {
    return File(getMepsUnitDatabasePath()).lastModifiedSync().millisecondsSinceEpoch;
  } catch (_) {
    return 0;
  }
}
