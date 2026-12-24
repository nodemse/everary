import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart';
import 'package:uuid/uuid.dart';

import 'package:everary/app/services/system/path_service.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/utils/platform_utils.dart';
import 'package:everary/data/everary/everary_item.dart';
import 'package:everary/data/everary/everary_store.dart';
import 'package:everary/features/study/collection_file.dart';
import 'package:everary/features/study/collections_page.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';
import 'package:everary/shared/dialogs/messages.dart';

/// Envoie une collection à un autre utilisateur d'Everary. [entries] : contenu de chaque élément, à jour.
Future<void> shareCollection(EveraryItem collection, List<Map<String, dynamic>> entries) async {
  final prepared = <Map<String, dynamic>>[];
  for (final entry in entries) {
    final data = Map<String, dynamic>.from(entry);
    if (data['kind'] == 'image') {
      final file = File('${data['path']}');
      if (!file.existsSync()) continue;
      data['bytes'] = base64Encode(await file.readAsBytes());
      data['extension'] = p.extension(file.path);
    }
    prepared.add(data);
  }
  final bytes = utf8.encode(encodeCollection(collection.data, prepared));
  final safeName = collection.text('name').replaceAll(RegExp(r'[^\p{L}\p{N} _-]', unicode: true), '').trim();
  final fileName = '${safeName.isEmpty ? 'collection' : safeName}.$collectionExtension';
  if (isDesktop()) {
    await FilePicker.saveFile(fileName: fileName, bytes: bytes);
  } else {
    final file = File(p.join(PathService().userDataDirectory.parent.path, fileName));
    await file.writeAsBytes(bytes);
    await SharePlus.instance.share(ShareParams(files: [XFile(file.path)]));
  }
}

/// Choisit un fichier reçu et l'ajoute aux collections.
Future<void> pickAndImportCollection() async {
  final files = await FilePicker.pickFiles(type: FileType.any);
  final path = files.firstOrNull?.path;
  if (path != null) await importCollectionFile(File(path));
}

Future<void> importCollectionFile(File file) async {
  try {
    final (collection, entries) = decodeCollection(await file.readAsString());
    final saved = await EveraryStore.instance.save(
      EveraryItem(type: EveraryTypes.collection, date: DateTime.now().toIso8601String(), data: collection),
      notify: false,
    );
    for (var i = 0; i < entries.length; i++) {
      final data = entries[i];
      final bytes = data.remove('bytes');
      final extension = '${data.remove('extension')}'.toLowerCase();
      if (data['kind'] == 'image') {
        if (bytes is! String || !const ['.jpg', '.jpeg', '.png', '.webp', '.gif'].contains(extension)) continue;
        final path = p.join(PathService().userDataDirectory.path, 'everary_${const Uuid().v4()}$extension');
        await File(path).writeAsBytes(base64Decode(bytes));
        data['path'] = path;
      }
      await EveraryStore.instance.save(
        EveraryItem(type: EveraryTypes.collectionEntry, parentGuid: saved.guid, position: i, data: data),
        notify: false,
      );
    }
    EveraryStore.instance.refresh();
    showBottomMessage(i18n().col_imported);
    showPage(CollectionPage(guid: saved.guid));
  } catch (e) {
    AppLogger.logger.w('Collection reçue illisible : $e');
    showBottomMessage(i18n().col_import_error);
  }
}
