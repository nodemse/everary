import 'dart:async';
import 'dart:convert';
import 'dart:io' hide Platform;
import 'package:everary/core/platform/platform.dart';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:everary/core/utils/network_utils.dart';
import 'package:everary/core/api/api_service.dart';
import 'package:everary/core/constants/keys.dart';
import 'package:everary/core/logging/app_logger.dart';

typedef Rows = List<Map<String, dynamic>>;

/// Service Supabase du forum de feedback.
///
/// ⚠️ Les droits "admin" sont appliqués côté application (l'app n'utilise pas
/// Supabase Auth, donc les policies RLS restent ouvertes). Le flag `IsAdmin`
/// est par contre calculé côté base par un trigger (voir le .sql).
class FeedbackService {
  static const int maxImages = 5;

  /// Une seule vidéo par retour, 50 Mo maximum (limite par défaut du stockage Supabase).
  static const int maxVideoBytes = 50 * 1024 * 1024;
  static const String videoBucket = 'feedback-videos';

  /// À appeler au démarrage de l'app (comme avant).
  static Future<void> initialize({bool background = false}) async {
    await Supabase.initialize(
      // Sans écran, pas de lien entrant à surveiller
      authOptions: FlutterAuthClientOptions(detectSessionInUri: !background),
      url: 'https://${Keys.supabaseUrl}',
      anonKey: Keys.supabaseKey,
      // Mode hors ligne : les requêtes Supabase sont refusées comme les autres
      httpClient: OfflineGuardClient(),
    );
  }

  /// Cache des profils (jamais la date de naissance !)
  static final Map<String, Map<String, dynamic>> _userCache = {};

  SupabaseClient get _db => Supabase.instance.client;

  // ---------------------------------------------------------------------------
  // UTILISATEURS
  // ---------------------------------------------------------------------------

  /// Retourne {FirstName, LastName, IsAdmin} de l'utilisateur courant.
  Future<Map<String, dynamic>?> fetchMe(String userId) async {
    if (userId.isEmpty) return null;
    try {
      final row = await _db
          .from('Users')
          .select('UserId, FirstName, LastName, IsAdmin')
          .eq('UserId', userId)
          .maybeSingle();
      if (row != null) _userCache[userId] = Map<String, dynamic>.from(row);
      return row;
    } catch (e) {
      AppLogger.logger.e('Erreur fetchMe', error: e);
      return null;
    }
  }

  Future<void> _ensureUsers(Iterable<String> ids) async {
    final missing = ids.where((id) => !_userCache.containsKey(id)).toSet().toList();
    if (missing.isEmpty) return;
    try {
      final rows = await _db
          .from('Users')
          .select('UserId, FirstName, LastName, IsAdmin')
          .inFilter('UserId', missing);
      for (final r in rows) {
        _userCache[r['UserId'] as String] = Map<String, dynamic>.from(r);
      }
    } catch (e) {
      AppLogger.logger.e('Erreur chargement utilisateurs', error: e);
    }
  }

  Map<String, dynamic> _withUser(Map<String, dynamic> row) {
    final u = _userCache[row['UserId']];
    final first = (u?['FirstName'] ?? '').toString();
    final last = (u?['LastName'] ?? '').toString();
    return {
      ...row,
      'FirstName': first,
      'LastName': last,
      'UserName': '$first $last'.trim(),
      'AuthorIsAdmin': u?['IsAdmin'] == true,
    };
  }

  // ---------------------------------------------------------------------------
  // STREAMS (temps réel)
  // ---------------------------------------------------------------------------

  /// Tous les retours, enrichis (auteur, pièces jointes, nb de commentaires).
  Stream<Rows> get feedbackStream => _combinedFeedbackStream();

  /// Un seul retour (null s'il a été supprimé).
  Stream<Map<String, dynamic>?> feedbackByIdStream(String id) {
    return _combinedFeedbackStream(onlyId: id).map((list) => list.isEmpty ? null : list.first);
  }

  Stream<Rows> _combinedFeedbackStream({String? onlyId}) {
    late final StreamController<Rows> controller;
    final subs = <StreamSubscription>[];

    Rows? feedbacks;
    Rows? attachments;
    Rows? comments;
    int version = 0;

    Future<void> emit() async {
      final fb = feedbacks;
      final att = attachments;
      final com = comments;
      if (fb == null || att == null || com == null) return;

      final myVersion = ++version;
      await _ensureUsers(fb.map((e) => e['UserId'] as String));
      if (myVersion != version || controller.isClosed) return;

      final attByFeedback = <String, Rows>{};
      for (final a in att) {
        attByFeedback.putIfAbsent(a['FeedbackId'] as String, () => []).add(a);
      }
      for (final list in attByFeedback.values) {
        list.sort((x, y) => '${x['CreatedAt']}'.compareTo('${y['CreatedAt']}'));
      }

      final commentCount = <String, int>{};
      for (final c in com) {
        final id = c['FeedbackId'] as String;
        commentCount[id] = (commentCount[id] ?? 0) + 1;
      }

      final result = fb.map<Map<String, dynamic>>((f) {
        final id = f['Id'] as String;
        return {
          ..._withUser(f),
          'Attachments': attByFeedback[id] ?? <Map<String, dynamic>>[],
          'CommentCount': commentCount[id] ?? 0,
        };
      }).toList();

      controller.add(result);
    }

    controller = StreamController<Rows>(
      onListen: () {
        final fStream = onlyId == null
            ? _db.from('Feedbacks').stream(primaryKey: ['Id'])
            : _db.from('Feedbacks').stream(primaryKey: ['Id']).eq('Id', onlyId);
        final aStream = onlyId == null
            ? _db.from('Attachments').stream(primaryKey: ['Id'])
            : _db.from('Attachments').stream(primaryKey: ['Id']).eq('FeedbackId', onlyId);
        final cStream = onlyId == null
            ? _db.from('Comments').stream(primaryKey: ['Id'])
            : _db.from('Comments').stream(primaryKey: ['Id']).eq('FeedbackId', onlyId);

        subs.add(fStream.listen((rows) {
          feedbacks = rows;
          emit();
        }, onError: controller.addError));
        subs.add(aStream.listen((rows) {
          attachments = rows;
          emit();
        }, onError: controller.addError));
        subs.add(cStream.listen((rows) {
          comments = rows;
          emit();
        }, onError: controller.addError));
      },
      onCancel: () async {
        for (final s in subs) {
          await s.cancel();
        }
        subs.clear();
      },
    );

    return controller.stream;
  }

  /// Commentaires d'un retour (à plat, triés par date croissante).
  Stream<Rows> getCommentsStream(String feedbackId) {
    return _db
        .from('Comments')
        .stream(primaryKey: ['Id'])
        .eq('FeedbackId', feedbackId)
        .asyncMap((rows) async {
      await _ensureUsers(rows.map((e) => e['UserId'] as String));
      final list = rows.map<Map<String, dynamic>>(_withUser).toList();
      list.sort((a, b) => '${a['CreatedAt']}'.compareTo('${b['CreatedAt']}'));
      return list;
    });
  }

  /// Historique des changements de statut.
  Stream<Rows> getHistoryStream(String feedbackId) {
    return _db
        .from('FeedbackHistory')
        .stream(primaryKey: ['Id'])
        .eq('FeedbackId', feedbackId)
        .asyncMap((rows) async {
      await _ensureUsers(rows.where((e) => e['UserId'] != null).map((e) => e['UserId'] as String));
      final list = rows.map<Map<String, dynamic>>(_withUser).toList();
      list.sort((a, b) => '${a['CreatedAt']}'.compareTo('${b['CreatedAt']}'));
      return list;
    });
  }

  // ---------------------------------------------------------------------------
  // SONDAGES
  // ---------------------------------------------------------------------------

  /// Sondages (du plus récent au plus ancien), chacun avec ses votes, en temps réel.
  Stream<Rows> get pollsStream {
    late final StreamController<Rows> controller;
    final subs = <StreamSubscription>[];
    Rows? polls;
    Rows? votes;

    void emit() {
      final p = polls;
      final v = votes;
      if (p == null || v == null || controller.isClosed) return;
      final list = p
          .map<Map<String, dynamic>>((e) => {...e, 'Votes': v.where((x) => x['PollId'] == e['Id']).toList()})
          .toList()
        ..sort((a, b) => '${b['CreatedAt']}'.compareTo('${a['CreatedAt']}'));
      controller.add(list);
    }

    controller = StreamController<Rows>(
      onListen: () {
        subs.add(_db.from('Polls').stream(primaryKey: ['Id']).listen((rows) {
          polls = rows;
          emit();
        }, onError: controller.addError));
        subs.add(_db.from('PollVotes').stream(primaryKey: ['PollId', 'UserId', 'Option']).listen((rows) {
          votes = rows;
          emit();
        }, onError: controller.addError));
      },
      onCancel: () async {
        for (final s in subs) {
          await s.cancel();
        }
        subs.clear();
      },
    );
    return controller.stream;
  }

  Future<void> createPoll({
    required String userId,
    required String question,
    required List<String> options,
    bool multiple = false,
  }) async {
    await _db.from('Polls').insert({
      'UserId': userId,
      'Question': question.trim(),
      'Options': options,
      'Multiple': multiple,
    });
  }

  /// Ajoute / retire un vote ; en choix unique, le nouveau choix remplace l'ancien.
  Future<void> vote({
    required String pollId,
    required String userId,
    required int option,
    required bool multiple,
    required bool selected,
  }) async {
    var remove = _db.from('PollVotes').delete().eq('PollId', pollId).eq('UserId', userId);
    if (multiple || selected) remove = remove.eq('Option', option);
    if (selected) {
      await remove;
      return;
    }
    if (!multiple) await remove;
    await _db.from('PollVotes').upsert({'PollId': pollId, 'UserId': userId, 'Option': option});
  }

  Future<void> setPollClosed(String pollId, bool closed) async {
    await _db.from('Polls').update({'IsClosed': closed}).eq('Id', pollId);
  }

  Future<void> deletePoll(String pollId) async {
    await _db.from('Polls').delete().eq('Id', pollId);
  }

  // ---------------------------------------------------------------------------
  // RETOURS : création / modification / suppression
  // ---------------------------------------------------------------------------

  Future<Map<String, String>> _collectDeviceInfo() async {
    final deviceInfo = DeviceInfoPlugin();
    final packageInfo = await PackageInfo.fromPlatform();

    String deviceName = 'Unknown Device';
    String osVersion = 'Unknown OS';

    try {
      if (Platform.isAndroid) {
        final android = await deviceInfo.androidInfo;
        deviceName = '${android.manufacturer} ${android.model}';
        osVersion = 'Android ${android.version.release}';
      } else if (Platform.isIOS) {
        final ios = await deviceInfo.iosInfo;
        deviceName = ios.utsname.machine;
        osVersion = 'iOS ${ios.systemVersion}';
      } else if (Platform.isWindows) {
        final win = await deviceInfo.windowsInfo;
        deviceName = win.computerName;
        osVersion = 'Windows ${win.displayVersion}';
      } else if (Platform.isMacOS) {
        final mac = await deviceInfo.macOsInfo;
        deviceName = mac.model;
        osVersion = 'macOS ${mac.osRelease}';
      }
    } catch (e) {
      AppLogger.logger.e('Erreur infos appareil', error: e);
    }

    return {
      'OS': osVersion,
      'DeviceInfo': deviceName,
      'AppVersion': packageInfo.version,
    };
  }

  Future<String> addFeedback({
    required String title,
    required String description,
    required String type,
    required String userId,
    String priority = 'normal',
    List<File>? imageFiles,
    File? videoFile,
  }) async {
    final info = await _collectDeviceInfo();

    final inserted = await _db
        .from('Feedbacks')
        .insert({
          'UserId': userId,
          'Type': type,
          'Title': title.trim(),
          'Description': description.trim(),
          'Priority': priority,
          'OS': info['OS'],
          'DeviceInfo': info['DeviceInfo'],
          'AppVersion': info['AppVersion'],
        })
        .select('Id')
        .single();

    final String id = inserted['Id'] as String;

    if (imageFiles != null && imageFiles.isNotEmpty) {
      await addAttachments(id, imageFiles);
    }
    if (videoFile != null) {
      await addVideo(id, videoFile);
    }
    return id;
  }

  /// Modifie titre / description / type (/ priorité pour un admin).
  /// Un utilisateur normal ne peut modifier que SES retours.
  Future<void> updateFeedback({
    required String feedbackId,
    required String currentUserId,
    required bool isAdmin,
    String? title,
    String? description,
    String? type,
    String? priority,
  }) async {
    final data = <String, dynamic>{
      if (title != null) 'Title': title.trim(),
      if (description != null) 'Description': description.trim(),
      'Type': ?type,
      'Priority': ?priority,
      'LastModifiedBy': currentUserId,
    };

    var q = _db.from('Feedbacks').update(data).eq('Id', feedbackId);
    if (!isAdmin) q = q.eq('UserId', currentUserId);
    await q;
  }

  Future<void> deleteFeedback(String feedbackId, String currentUserId, bool isAdmin) async {
    var q = _db.from('Feedbacks').delete().eq('Id', feedbackId);
    if (!isAdmin) q = q.eq('UserId', currentUserId);
    await q;
  }

  // ---------------------------------------------------------------------------
  // ACTIONS ADMIN
  // ---------------------------------------------------------------------------

  Future<void> _updateRow(String id, Map<String, dynamic> data) async {
    await _db.from('Feedbacks').update(data).eq('Id', id);
  }

  Future<void> setStatus(String feedbackId, String status, String adminId) =>
      _updateRow(feedbackId, {'Status': status, 'LastModifiedBy': adminId});

  Future<void> setPriority(String feedbackId, String priority, String adminId) =>
      _updateRow(feedbackId, {'Priority': priority, 'LastModifiedBy': adminId});

  Future<void> setPinned(String feedbackId, bool pinned) =>
      _updateRow(feedbackId, {'IsPinned': pinned});

  Future<void> setLocked(String feedbackId, bool locked) =>
      _updateRow(feedbackId, {'IsLocked': locked});

  Future<void> setAdminResponse(String feedbackId, String response, String adminId) =>
      _updateRow(feedbackId, {
        'AdminResponse': response.trim().isEmpty ? null : response.trim(),
        'LastModifiedBy': adminId,
      });

  // ---------------------------------------------------------------------------
  // LIKES
  // ---------------------------------------------------------------------------

  Future<void> toggleLike(String feedbackId, String userId, List<dynamic> currentLikedBy) async {
    final row = await _db.from('Feedbacks').select('LikedBy').eq('Id', feedbackId).maybeSingle();
    final likes = List<String>.from((row?['LikedBy'] ?? currentLikedBy) as List);
    if (likes.contains(userId)) {
      likes.remove(userId);
    } else {
      likes.add(userId);
    }
    await _db.from('Feedbacks').update({'LikedBy': likes, 'Votes': likes.length}).eq('Id', feedbackId);
  }

  Future<void> toggleCommentLike(String commentId, String userId, List<dynamic> currentLikedBy) async {
    final row = await _db.from('Comments').select('LikedBy').eq('Id', commentId).maybeSingle();
    final likes = List<String>.from((row?['LikedBy'] ?? currentLikedBy) as List);
    if (likes.contains(userId)) {
      likes.remove(userId);
    } else {
      likes.add(userId);
    }
    await _db.from('Comments').update({'LikedBy': likes}).eq('Id', commentId);
  }

  // ---------------------------------------------------------------------------
  // COMMENTAIRES
  // ---------------------------------------------------------------------------

  Future<void> addComment({
    required String feedbackId,
    required String userId,
    required String content,
    String? parentCommentId,
    bool isOfficial = false,
  }) async {
    await _db.from('Comments').insert({
      'FeedbackId': feedbackId,
      'UserId': userId,
      'Content': content.trim(),
      'ParentCommentId': parentCommentId,
      'IsOfficial': isOfficial,
    });
  }

  /// Seul l'auteur peut modifier son commentaire.
  Future<void> editComment({
    required String commentId,
    required String userId,
    required String content,
  }) async {
    await _db
        .from('Comments')
        .update({'Content': content.trim(), 'IsEdited': true})
        .eq('Id', commentId)
        .eq('UserId', userId);
  }

  /// L'auteur OU un admin peut supprimer (les réponses sont supprimées en cascade).
  Future<void> deleteComment(String commentId, String userId, {bool isAdmin = false}) async {
    var q = _db.from('Comments').delete().eq('Id', commentId);
    if (!isAdmin) q = q.eq('UserId', userId);
    await q;
  }

  // ---------------------------------------------------------------------------
  // PIÈCES JOINTES
  // ---------------------------------------------------------------------------

  /// Envoie une image sur ImgBB et retourne son URL (ou null en cas d'échec).
  Future<String?> uploadToImgbb(File imageFile) async {
    const String imgbbApiKey = Keys.imgbbApiKey;
    final url = Uri.parse(ApiService.imgbbApi);

    final request = http.MultipartRequest('POST', url)
      ..fields['key'] = imgbbApiKey
      ..files.add(await http.MultipartFile.fromPath('image', imageFile.path));

    final response = await request.send();
    if (response.statusCode == 200) {
      final res = await http.Response.fromStream(response);
      final data = jsonDecode(res.body);
      return data['data']['url'];
    }
    return null;
  }

  Future<void> addAttachments(String feedbackId, List<File> files) async {
    for (final file in files) {
      final url = await uploadToImgbb(file);
      if (url != null) {
        await _db.from('Attachments').insert({
          'FeedbackId': feedbackId,
          'Url': url,
          'FileType': 'image',
        });
      }
    }
  }

  /// Envoie une vidéo dans le bucket public Supabase `feedback-videos` (à créer une fois, voir
  /// scripts/feedback_videos_bucket.sql) puis la rattache au retour (FileType = 'video').
  Future<void> addVideo(String feedbackId, File file) async {
    if (await file.length() > maxVideoBytes) {
      throw Exception('Vidéo trop lourde (50 Mo maximum)');
    }
    final String ext = file.path.contains('.') ? file.path.split('.').last.toLowerCase() : 'mp4';
    final String path = '$feedbackId/${DateTime.now().millisecondsSinceEpoch}.$ext';
    await _db.storage.from(videoBucket).upload(path, file);
    final String url = _db.storage.from(videoBucket).getPublicUrl(path);
    await _db.from('Attachments').insert({
      'FeedbackId': feedbackId,
      'Url': url,
      'FileType': 'video',
    });
  }

  // ---------------------------------------------------------------------------
  // EXPORT (admin)
  // ---------------------------------------------------------------------------

  /// Les retours en attente ou planifiés en Markdown (réponses officielles, commentaires, pièces jointes),
  /// prêts à être donnés à une IA pour savoir ce qui reste à faire.
  Future<String> exportAllAsMarkdown() async {
    // Seulement ce qui reste à faire : en attente ou planifié
    final Rows feedbacks = List<Map<String, dynamic>>.from(await _db.from('Feedbacks').select())
        .where((f) => const ['pending', 'planned'].contains(f['Status'] ?? 'pending'))
        .toList();
    final Rows comments = List<Map<String, dynamic>>.from(await _db.from('Comments').select());
    final Rows attachments = List<Map<String, dynamic>>.from(await _db.from('Attachments').select());
    await _ensureUsers([
      ...feedbacks.map((e) => e['UserId'] as String),
      ...comments.map((e) => e['UserId'] as String),
    ]);

    String author(Map<String, dynamic> row) {
      final name = _withUser(row)['UserName'].toString();
      return name.isEmpty ? 'Anonyme' : name;
    }

    feedbacks.sort((a, b) => '${a['CreatedAt']}'.compareTo('${b['CreatedAt']}'));
    final buf = StringBuffer()
      ..writeln('# Retours des utilisateurs (export du ${DateTime.now().toIso8601String()})')
      ..writeln()
      ..writeln('${feedbacks.length} retours pas encore faits. Statuts : pending = en attente, planned = planifié.')
      ..writeln();

    for (final f in feedbacks) {
      final id = f['Id'];
      buf
        ..writeln('## ${f['Title']}')
        ..writeln('- Type : ${f['Type']} | Statut : ${f['Status'] ?? 'pending'} | Priorité : ${f['Priority'] ?? 'normal'} | Votes : ${f['Votes'] ?? 0}')
        ..writeln('- Auteur : ${author(f)} | Créé : ${f['CreatedAt']} | Version : ${f['AppVersion'] ?? '?'} | OS : ${f['OS'] ?? '?'} | Appareil : ${f['DeviceInfo'] ?? '?'}')
        ..writeln()
        ..writeln('${f['Description'] ?? ''}'.trim())
        ..writeln();

      final response = (f['AdminResponse'] ?? '').toString().trim();
      if (response.isNotEmpty) buf..writeln('**Réponse officielle :** $response')..writeln();

      final atts = attachments.where((a) => a['FeedbackId'] == id).toList();
      if (atts.isNotEmpty) {
        buf.writeln('Pièces jointes :');
        for (final a in atts) {
          buf.writeln('- ${a['FileType'] ?? 'image'} : ${a['Url']}');
        }
        buf.writeln();
      }

      final cs = comments.where((c) => c['FeedbackId'] == id).toList()
        ..sort((x, y) => '${x['CreatedAt']}'.compareTo('${y['CreatedAt']}'));
      if (cs.isNotEmpty) {
        buf.writeln('Commentaires :');
        for (final c in cs) {
          buf.writeln('- ${author(c)} : ${'${c['Content'] ?? ''}'.replaceAll('\n', ' ')}');
        }
        buf.writeln();
      }
      buf.writeln('---');
      buf.writeln();
    }
    return buf.toString();
  }

  /// Supprime la pièce jointe de la base.
  /// (ImgBB ne permet pas de supprimer le fichier distant avec la simple clé d'API.)
  Future<void> deleteAttachment(String attachmentId, String url) async {
    await _db.from('Attachments').delete().eq('Id', attachmentId);
  }
}
