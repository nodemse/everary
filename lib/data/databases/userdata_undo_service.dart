import 'package:sqflite/sqflite.dart';

import 'package:everary/data/databases/userdata_database.dart';

/// Accès base de données pour « Annuler » dans le document (Ctrl+Z).
///
/// Une note supprimée est photographiée AVANT la suppression (ligne `Note` complète +
/// ses tags) puis recréée à l'identique : même Guid, même date de création, mêmes tags.
class UserdataUndoService {
  static Database get _db => UserdataDatabase().database;

  /// Photographie des notes (ligne complète + lien vers le surlignage + tags).
  static Future<List<Map<String, dynamic>>> snapshotNotes(List<String> guids) async {
    final out = <Map<String, dynamic>>[];
    for (final guid in guids) {
      final rows = await _db.rawQuery('''
        SELECT N.*, UM.UserMarkGuid AS _UserMarkGuid
        FROM Note N
        LEFT JOIN UserMark UM ON UM.UserMarkId = N.UserMarkId
        WHERE N.Guid = ?
      ''', [guid]);
      if (rows.isEmpty) continue;

      final row = Map<String, Object?>.from(rows.first);
      final noteId = row.remove('NoteId');
      final userMarkGuid = row.remove('_UserMarkGuid');
      row.remove('UserMarkId'); // sera retrouvé par le Guid du surlignage à la restauration

      final tags = await _db.rawQuery('SELECT TagId, Position FROM TagMap WHERE NoteId = ?', [noteId]);

      out.add({
        'Note': row,
        'UserMarkGuid': userMarkGuid,
        'Tags': tags.map((t) => {'TagId': t['TagId'], 'Position': t['Position']}).toList(),
      });
    }
    return out;
  }

  /// Recrée la note. Retourne false si elle existe déjà (rien n'a été fait).
  static Future<bool> restoreNote(Map<String, dynamic> snapshot) async {
    final note = Map<String, Object?>.from(snapshot['Note'] as Map);
    final guid = note['Guid'] as String;

    final existing = await _db.query('Note', columns: ['NoteId'], where: 'Guid = ?', whereArgs: [guid], limit: 1);
    if (existing.isNotEmpty) return false;

    // Le surlignage peut avoir été recréé entre-temps : on le retrouve par son Guid
    int? userMarkId;
    final userMarkGuid = snapshot['UserMarkGuid'] as String?;
    if (userMarkGuid != null) {
      final um = await _db.query('UserMark', columns: ['UserMarkId'], where: 'UserMarkGuid = ?', whereArgs: [userMarkGuid], limit: 1);
      if (um.isNotEmpty) userMarkId = um.first['UserMarkId'] as int;
    }
    note['UserMarkId'] = userMarkId;

    await _db.transaction((txn) async {
      final noteId = await txn.insert('Note', note);

      for (final t in (snapshot['Tags'] as List? ?? const [])) {
        final tagId = t['TagId'];
        final tagExists = await txn.query('Tag', columns: ['TagId'], where: 'TagId = ?', whereArgs: [tagId], limit: 1);
        if (tagExists.isEmpty) continue; // le tag a été supprimé depuis

        // (TagId, Position) est unique : si la place est prise, on se met à la fin
        var position = t['Position'] as int?;
        final taken = position == null
            ? true
            : (await txn.query('TagMap', columns: ['TagMapId'], where: 'TagId = ? AND Position = ?', whereArgs: [tagId, position], limit: 1)).isNotEmpty;
        if (taken) {
          final r = await txn.rawQuery('SELECT COALESCE(MAX(Position), -1) + 1 AS p FROM TagMap WHERE TagId = ?', [tagId]);
          position = r.first['p'] as int;
        }
        await txn.insert('TagMap', {'NoteId': noteId, 'TagId': tagId, 'Position': position});
      }
    });
    return true;
  }
}
