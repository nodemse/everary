import 'dart:async';
import 'dart:convert';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:everary/app/services/cloud/feedback_service.dart';
import 'package:everary/app/services/system/background_checks.dart';
import 'package:everary/app/services/system/notification_service.dart';
import 'package:everary/core/logging/app_logger.dart';
import 'package:everary/core/storage/app_shared_preferences.dart';
import 'package:everary/features/feedback/models/feedback_info.dart';
import 'package:everary/features/feedback/pages/feedback_detail_page.dart';
import 'package:everary/i18n/i18n.dart';
import 'package:everary/shared/actions/page_navigation.dart';

/// Notifications du forum : nouveaux bugs et suggestions (administrateurs), « j'aime » et commentaires.
///
/// Suit les tables en temps réel tant que l'application tourne, et compare à l'état déjà vu (enregistré) :
/// ce qui est arrivé pendant que l'application était fermée est signalé à la réouverture.
/// Un administrateur est prévenu de tout ; les autres seulement pour leurs retours et les réponses
/// à leurs commentaires. Ses propres actions ne notifient jamais.
class FeedbackNotifier {
  FeedbackNotifier._();
  static final FeedbackNotifier instance = FeedbackNotifier._();

  static const String payloadPrefix = 'feedback:';
  static const String _stateKey = 'feedback_notifier_state';
  static const int _maxAtOnce = 5;

  final List<StreamSubscription> _subs = [];
  String? _userId;
  bool _isAdmin = false;
  bool _background = false;

  List<Map<String, dynamic>>? _feedbacks;
  List<Map<String, dynamic>>? _comments;
  Future<void> _queue = Future.value();

  Future<void> start() async {
    final String userId = AppSharedPreferences().getUserId() ?? '';
    if (userId.isEmpty || userId == _userId) return;
    _userId = userId;
    try {
      final me = await FeedbackService().fetchMe(userId);
      _isAdmin = me?['IsAdmin'] == true;
      final db = Supabase.instance.client;
      for (final s in _subs) {
        await s.cancel();
      }
      _subs.clear();
      _subs.add(db.from('Feedbacks').stream(primaryKey: ['Id']).listen((rows) {
        _feedbacks = rows;
        _schedule();
      }, onError: (Object e) => AppLogger.logger.w('Notifications forum : $e')));
      _subs.add(db.from('Comments').stream(primaryKey: ['Id']).listen((rows) {
        _comments = rows;
        _schedule();
      }, onError: (Object e) => AppLogger.logger.w('Notifications forum : $e')));
    } catch (e) {
      _userId = null;
      AppLogger.logger.w('Notifications forum indisponibles : $e');
    }
  }

  /// Une seule lecture des tables, pour la tâche d'arrière-plan.
  Future<void> checkOnce() async {
    final String userId = AppSharedPreferences().getUserId() ?? '';
    if (userId.isEmpty) return;
    _userId = userId;
    _background = true;
    final db = Supabase.instance.client;
    // Sans cette réponse on ne sait pas si c'est l'administrateur : on abandonne plutôt que de
    // mémoriser les nouveautés comme déjà vues sans les avoir signalées.
    final me = await db.from('Users').select('IsAdmin').eq('UserId', userId).maybeSingle();
    _isAdmin = me?['IsAdmin'] == true;
    _feedbacks = await db.from('Feedbacks').select('Id,UserId,Type,Title,LikedBy,Status,LastModifiedBy');
    _comments = await db.from('Comments').select('Id,UserId,FeedbackId,ParentCommentId,Content,LikedBy');
    await _compare();
  }

  // Les comparaisons sont faites l'une après l'autre (jamais deux écritures de l'état en même temps)
  void _schedule() {
    _queue = _queue.then((_) => _compare()).catchError((Object e) {
      AppLogger.logger.w('Notifications forum : $e');
    });
  }

  Future<void> _compare() async {
    final feedbacks = _feedbacks;
    final comments = _comments;
    final me = _userId;
    if (feedbacks == null || comments == null || me == null) return;

    final prefs = AppSharedPreferences().sharedPreferences;
    // La tâche d'arrière-plan écrit le même état : on relit ce qu'elle a déjà signalé
    await prefs.reload();
    if (!BackgroundChecks.enabled(BackgroundChecks.forumKey)) return;
    Map<String, dynamic>? old;
    try {
      final raw = prefs.getString(_stateKey);
      if (raw != null) old = jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      old = null;
    }

    List<String> likers(Map<String, dynamic> row) => List<String>.from((row['LikedBy'] ?? const []) as List);

    final Map<String, dynamic> likes = {
      for (final f in feedbacks) 'f${f['Id']}': likers(f),
      for (final c in comments) 'c${c['Id']}': likers(c),
    };
    final List<String> commentIds = [for (final c in comments) c['Id'] as String];

    final List<String> feedbackIds = [for (final f in feedbacks) f['Id'] as String];

    final Map<String, dynamic> statuses = {for (final f in feedbacks) f['Id'] as String: f['Status'] ?? 'pending'};

    await prefs.setString(
        _stateKey, jsonEncode({'likes': likes, 'comments': commentIds, 'feedbacks': feedbackIds, 'statuses': statuses}));
    // Premier passage : on mémorise seulement, sans notifier tout l'historique
    if (old == null) return;

    final Map<String, dynamic> oldLikes = Map<String, dynamic>.from(old['likes'] ?? {});
    final Set<String> oldComments = Set<String>.from(old['comments'] ?? const []);
    final Map<String, Map<String, dynamic>> byId = {for (final f in feedbacks) f['Id'] as String: f};
    final Map<String, Map<String, dynamic>> commentById = {for (final c in comments) c['Id'] as String: c};

    final List<(int, String, String, String)> out = []; // (id, titre, texte, retour)

    // Un état enregistré par une ancienne version ne connaît pas les retours : rien à comparer cette fois
    final oldFeedbacks = old['feedbacks'] == null ? null : Set<String>.from(old['feedbacks'] as List);
    if (_isAdmin && oldFeedbacks != null) {
      for (final f in feedbacks) {
        final String id = f['Id'] as String;
        if (oldFeedbacks.contains(id) || f['UserId'] == me) continue;
        out.add((
          'new$id'.hashCode & 0x7fffffff,
          f['Type'] == 'suggestion' ? i18n().fb_new_suggestion : i18n().fb_new_bug,
          '${f['Title']}',
          id,
        ));
      }
    }

    // Mes retours dont quelqu'un d'autre a changé le statut ; « En test » demande une réponse
    final oldStatuses = old['statuses'] as Map?;
    for (final f in feedbacks) {
      final String id = f['Id'] as String;
      final before = oldStatuses?[id];
      final status = statuses[id] as String;
      if (before == null || before == status || f['UserId'] != me || f['LastModifiedBy'] == me) continue;
      final testing = status == 'testing';
      out.add((
        'status$id$status'.hashCode & 0x7fffffff,
        testing ? i18n().fb_to_test : i18n().feedback_status_changed(statusInfo(status).label),
        testing ? i18n().fb_to_test_body('${f['Title']}') : '${f['Title']}',
        id,
      ));
    }

    for (final c in comments) {
      final String id = c['Id'] as String;
      if (oldComments.contains(id) || c['UserId'] == me) continue;
      final f = byId[c['FeedbackId']];
      if (f == null) continue;
      final bool replyToMe = commentById[c['ParentCommentId']]?['UserId'] == me;
      if (!_isAdmin && f['UserId'] != me && !replyToMe) continue;
      out.add((
        id.hashCode & 0x7fffffff,
        replyToMe ? i18n().fb_new_reply : i18n().fb_new_comment,
        '${f['Title']} : ${c['Content']}',
        f['Id'] as String,
      ));
    }

    void likeNotice(Map<String, dynamic> row, String key, String feedbackId, String title, String text) {
      // Élément inconnu au passage précédent : ses « j'aime » sont nouveaux aussi
      final Set<String> before = Set<String>.from(oldLikes[key] ?? const []);
      final added = likers(row).where((u) => u != me && !before.contains(u)).length;
      if (added == 0) return;
      if (!_isAdmin && row['UserId'] != me) return;
      out.add((key.hashCode & 0x7fffffff, title, text, feedbackId));
    }

    for (final f in feedbacks) {
      likeNotice(f, 'f${f['Id']}', f['Id'] as String, i18n().fb_new_like, '${f['Title']}');
    }
    for (final c in comments) {
      likeNotice(c, 'c${c['Id']}', c['FeedbackId'] as String, i18n().fb_new_comment_like, '${c['Content']}');
    }

    for (final n in out.take(_maxAtOnce)) {
      await NotificationService().showFeedbackNotification(
        id: n.$1,
        title: n.$2,
        body: n.$3,
        payload: '$payloadPrefix${n.$4}',
        // Aucune fenêtre ne peut demander une autorisation depuis l'arrière-plan
        askPermission: !_background,
      );
    }
  }

  /// Ouvre le retour d'une notification touchée.
  Future<void> open(String payload) async {
    final String feedbackId = payload.substring(payloadPrefix.length);
    final me = await FeedbackService().fetchMe(AppSharedPreferences().getUserId() ?? '');
    await showPage(FeedbackDetailPage(feedbackId: feedbackId, isAdmin: me?['IsAdmin'] == true));
  }
}
