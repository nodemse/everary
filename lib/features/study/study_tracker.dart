import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/data/everary/everary_item.dart';
import 'package:everary/data/everary/everary_store.dart';
import 'package:everary/features/daily_text/pages/daily_text_page.dart';
import 'package:everary/features/document/pages/document_page.dart';

/// Compte le temps passé à lire (document ou texte du jour affiché, application active).
abstract final class StudyTracker {
  static const Duration _tick = Duration(seconds: 15);
  static const Duration _idle = Duration(minutes: 8);

  static Timer? _timer;
  static int _pending = 0;
  static DateTime _lastTouch = DateTime.now();

  static void start() {
    if (_timer != null) return;
    GestureBinding.instance.pointerRouter.addGlobalRoute((_) => _lastTouch = DateTime.now());
    _timer = Timer.periodic(_tick, (_) => _count());
  }

  static bool get _reading {
    if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) return false;
    if (DateTime.now().difference(_lastTouch) > _idle) return false;
    final main = GlobalKeyService.mainPageKey.currentState;
    if (main == null) return false;
    final pages = main.pagesByNavigator[main.currentNavigationBottomBarIndex.value];
    if (pages == null || pages.isEmpty) return false;
    final top = pages.last;
    return top is DocumentPage || top is DailyTextPage;
  }

  static Future<void> _count() async {
    if (!_reading) return;
    _pending += _tick.inSeconds;
    if (_pending < 60) return;
    final seconds = _pending;
    _pending = 0;
    final day = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final guid = 'study-$day';
    final item = await EveraryStore.instance.get(guid) ?? EveraryItem(guid: guid, type: EveraryTypes.studyDay, date: day);
    item.data['seconds'] = item.integer('seconds') + seconds;
    await EveraryStore.instance.save(item);
  }
}
