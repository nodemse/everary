import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import 'package:everary/app/services/system/global_key_service.dart';
import 'package:everary/core/ui/app_colors.dart';
import 'package:everary/core/utils/format_utils.dart';
import 'package:everary/data/models/userdata/location.dart';

class Note {
  String guid;
  String? title;
  String? content;
  String? lastModified;
  String? created;
  int blockType;
  int? blockIdentifier;
  int colorIndex;
  String? userMarkGuid;
  Location location;
  List<int> tagsId;

  Note({
    required this.guid,
    this.title,
    this.content,
    this.lastModified,
    this.created,
    required this.blockType,
    this.blockIdentifier,
    required this.colorIndex,
    this.userMarkGuid,
    required this.location,
    required this.tagsId,
  });

  /// Retourne une couleur selon l'index et le thème (clair/sombre)
  /// Retourne une couleur selon l'index et le thème (clair/sombre)
  Color getColor(BuildContext context, {int? colorId}) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;
    int index = colorId ?? colorIndex % 9;
    
    switch (index) {
      case 0:
        return isDark ? AppColors.noteDark0 : AppColors.noteLight0;
      case 1:
        return isDark ? AppColors.noteDark1 : AppColors.noteLight1;
      case 2:
        return isDark ? AppColors.noteDark2 : AppColors.noteLight2;
      case 3:
        return isDark ? AppColors.noteDark3 : AppColors.noteLight3;
      case 4:
        return isDark ? AppColors.noteDark4 : AppColors.noteLight4;
      case 5:
        return isDark ? AppColors.noteDark5 : AppColors.noteLight5;
      case 6:
        return isDark ? AppColors.noteDark6 : AppColors.noteLight6;
      case 7:
        return isDark ? AppColors.noteDark7 : AppColors.noteLight7;
      case 8:
        return isDark ? AppColors.noteDark8 : AppColors.noteLight8;
      default:
        return isDark ? AppColors.noteDark0 : AppColors.noteLight0;
    }
  }

  Color getIndicatorColor(BuildContext context, {int? colorId}) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;
    int index = colorId ?? colorIndex % 9;
    
    switch (index) {
      case 0:
        return isDark ? AppColors.noteIndicatorDark0 : AppColors.noteIndicatorLight0;
      case 1:
        return isDark ? AppColors.noteIndicatorDark1 : AppColors.noteIndicatorLight1;
      case 2:
        return isDark ? AppColors.noteIndicatorDark2 : AppColors.noteIndicatorLight2;
      case 3:
        return isDark ? AppColors.noteIndicatorDark3 : AppColors.noteIndicatorLight3;
      case 4:
        return isDark ? AppColors.noteIndicatorDark4 : AppColors.noteIndicatorLight4;
      case 5:
        return isDark ? AppColors.noteIndicatorDark5 : AppColors.noteIndicatorLight5;
      case 6:
        return isDark ? AppColors.noteIndicatorDark6 : AppColors.noteIndicatorLight6;
      case 7:
        return isDark ? AppColors.noteIndicatorDark7 : AppColors.noteIndicatorLight7;
      case 8:
        return isDark ? AppColors.noteIndicatorDark8 : AppColors.noteIndicatorLight8;
      default:
        return isDark ? AppColors.noteIndicatorDark0 : AppColors.noteIndicatorLight0;
    }
  }

  /// Créé une instance Note à partir d'une map (ex: JSON)
  factory Note.fromMap(Map<String, dynamic> map) {
    return Note(
      guid: map['Guid'],
      title: map['Title'],
      content: map['Content'],
      lastModified: map['LastModified'],
      created: map['Created'],
      blockType: map['BlockType'],
      blockIdentifier: map['BlockIdentifier'],
      colorIndex: map['ColorIndex'] ?? 0,
      userMarkGuid: map['UserMarkGuid'],
      location: Location.fromMap(map),
      tagsId: map['TagsId'] == null
          ? [] // Si la clé est absente ou nulle, retourne une liste vide.
          : (map['TagsId'] is List<int>)
          ? map['TagsId'] // Si c'est déjà une List<int>, on la garde.
          : (map['TagsId'] is String)
          ? (map['TagsId'] as String) // On s'assure que c'est bien une chaîne.
          .split(',')
          .map((e) => int.tryParse(e.trim())) // Tente de convertir chaque partie en int.
          .where((e) => e != null) // Filtre les null (ceux qui n'ont pas pu être convertis).
          .cast<int>()
          .toList()
          : [], // Dans tout autre cas (par exemple, si c'est un seul int, bool, etc.), retourne une liste vide.
    );
  }

  /// Convertit l'instance Note en une map (ex: JSON)
  Map<String, dynamic> toMap() {
    return {
      'Guid': guid,
      'Title': title,
      'Content': content,
      'LastModified': lastModified,
      'Created': created,
      'BlockType': blockType,
      'BlockIdentifier': blockIdentifier,
      'ColorIndex': colorIndex,
      'UserMarkGuid': userMarkGuid,
      'Location': location.toMap(),
      'TagsId': tagsId.join(','),
    };
  }

  Note copyWith({
    String? guid,
    String? title,
    String? content,
    String? lastModified,
    String? created,
    int? blockType,
    int? blockIdentifier,
    int? colorIndex,
    String? userMarkGuid,
    Location? location,
    List<int>? tagsId,
  }) {
    return Note(
      guid: guid ?? this.guid,
      title: title ?? this.title,
      content: content ?? this.content,
      lastModified: lastModified ?? this.lastModified,
      created: created ?? this.created,
      blockType: blockType ?? this.blockType,
      blockIdentifier: blockIdentifier ?? this.blockIdentifier,
      colorIndex: colorIndex ?? this.colorIndex,
      userMarkGuid: userMarkGuid ?? this.userMarkGuid,
      location: location ?? this.location,
      tagsId: tagsId ?? List.from(this.tagsId),
    );
  }

  /// « 30 décembre 2026 », comme JW Library.
  String getLongDate() {
    final date = DateTime.tryParse(lastModified ?? created ?? '');
    if (date == null) return '';
    final context = GlobalKeyService.mainPageKey.currentContext;
    return DateFormat.yMMMMd(context == null ? null : Localizations.localeOf(context).toString()).format(date);
  }

  String getRelativeTime() {
    String? dateStr = lastModified ?? created;
    if (dateStr == null || dateStr.isEmpty) return '';

    DateTime date;
    try {
      date = DateTime.parse(dateStr);
    } catch (_) {
      return lastModified ?? ''; // date invalide
    }

    String relative = timeAgo(date);

    return '$relative · ${_formatDate(date)}';
  }

  // Fonction utilitaire pour formater la date en jj/mm/aaaa
  String _formatDate(DateTime date) {
    BuildContext context = GlobalKeyService.mainPageKey.currentContext!;
    final locale = Localizations.localeOf(context).toString();
    return DateFormat.yMd(locale).format(date);
  }

  void addTagId(int tagId) {
    if (!tagsId.contains(tagId)) {
      tagsId.add(tagId);
    }
  }

  void removeTagId(int tagId) {
    if (tagsId.contains(tagId)) {
      tagsId.remove(tagId);
    }
  }
}
