import 'package:cloud_firestore/cloud_firestore.dart';

class WardrobeItem {
  WardrobeItem({
    required this.id,
    required this.name,
    required this.category,
    required this.color,
    required this.season,
    this.imageUrl,
    this.customCategory,
    this.customColor,
  });

  final String id;
  final String name;
  final String category;
  final String color;
  final String season;
  final String? imageUrl;
  final String? customCategory;
  final String? customColor;

  factory WardrobeItem.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    final url = d['imageUrl'] as String?;
    final customCategory = d['customCategory'] as String?;
    final customColor = d['customColor'] as String?;
    return WardrobeItem(
      id: doc.id,
      name: (d['name'] as String?)?.trim().isNotEmpty == true
          ? (d['name'] as String).trim()
          : 'Вещь',
      category: (d['category'] as String?) ?? '',
      color: (d['color'] as String?) ?? '',
      season: (d['season'] as String?) ?? '',
      imageUrl: url != null && url.isNotEmpty ? url : null,
      customCategory:
          customCategory != null && customCategory.trim().isNotEmpty
              ? customCategory.trim()
              : null,
      customColor: customColor != null && customColor.trim().isNotEmpty
          ? customColor.trim()
          : null,
    );
  }
}
