import 'package:everary/data/models/media/media_images.dart';

/// Modèle représentant une catégorie média (table Category).
class MediaCategory {
  final String? categoryId;
  final String key;
  final String? type;
  final String? name;
  final String? languageSymbol;
  final String? parentId;

  // Champs chargés séparément (non stockés directement dans la table Category)
  final MediaImages? images;
  final List<String> mediaIds;
  final List<MediaCategory> subCategories;

  const MediaCategory({
    this.categoryId,
    required this.key,
    this.type,
    this.name,
    this.languageSymbol,
    this.parentId,
    this.images,
    this.mediaIds = const [],
    this.subCategories = const [],
  });

  /// Sérialise uniquement les colonnes de la table Category.
  Map<String, dynamic> toMap() => {
        if (categoryId != null) 'CategoryId': categoryId,
        'Key': key,
        'Type': type,
        'Name': name,
        'LanguageSymbol': languageSymbol,
        'ParentId': parentId,
      };

  factory MediaCategory.fromMap(
    Map<String, dynamic> map, {
    MediaImages? images,
    List<String> mediaIds = const [],
    List<MediaCategory> subCategories = const [],
  }) =>
      MediaCategory(
        categoryId: map['CategoryId'] as String?,
        key: map['Key'] as String,
        type: map['Type'] as String?,
        name: map['Name'] as String?,
        languageSymbol: map['LanguageSymbol'] as String?,
        parentId: map['ParentId'] as String?,
        images: images,
        mediaIds: mediaIds,
        subCategories: subCategories,
      );
}
