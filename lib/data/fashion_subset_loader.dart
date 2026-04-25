import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';

/// Диапазон числа карточек за один проход (случайное значение включительно).
const int kTasteSwipeDeckMin = 25;
const int kTasteSwipeDeckMax = 30;

class FashionStyleCard {
  const FashionStyleCard({
    required this.id,
    required this.title,
    required this.subtitle,
    this.imageUrl,
    this.localAssetPath,
    required this.tags,
    required this.category,
    required this.color,
    required this.season,
  });

  final String id;
  final String title;
  final String subtitle;
  final String? imageUrl;

  /// PNG с альфой в bundled assets, например `fashion-dataset/items/000001.png`.
  final String? localAssetPath;

  final List<String> tags;
  final String category;
  final String color;
  final String season;
}

/// Загружает карточки из modern-датасета `fashion-dataset`.
class FashionSubsetLoader {
  FashionSubsetLoader._();
  static int _naturalIdCompare(String a, String b) {
    final na = int.tryParse(a);
    final nb = int.tryParse(b);
    if (na != null && nb != null) return na.compareTo(nb);
    return a.compareTo(b);
  }

  static FashionStyleCard? _parseModernMeta(String id, Map<String, dynamic> m) {
    final title = (m['titleRu'] ?? m['title'] ?? '').toString().trim();
    if (title.isEmpty) return null;
    final subtitle = (m['subtitleRu'] ?? m['subtitle'] ?? '').toString().trim();
    final imageAsset = (m['imageAsset'] ?? '').toString().trim();
    if (imageAsset.isEmpty) return null;
    final category = (m['category'] ?? '').toString().trim();
    final color = (m['color'] ?? '').toString().trim();
    final season = (m['season'] ?? '').toString().trim();
    final tagsRaw = m['tags'];
    final tags = <String>[];
    final seen = <String>{};
    if (tagsRaw is List) {
      for (final raw in tagsRaw) {
        final tag = raw.toString().trim().toLowerCase();
        if (tag.isEmpty || seen.contains(tag)) continue;
        seen.add(tag);
        tags.add(tag);
      }
    }
    return FashionStyleCard(
      id: id,
      title: title,
      subtitle: subtitle,
      imageUrl: null,
      localAssetPath: imageAsset,
      tags: tags,
      category: category.isNotEmpty ? category : 'Другое',
      color: color.isNotEmpty ? color : 'Другое',
      season: season.isNotEmpty ? season : 'Всесезон',
    );
  }

  static Future<List<FashionStyleCard>> loadDeck(AssetBundle bundle) async {
    final manifest = await AssetManifest.loadFromAssetBundle(bundle);
    final paths = manifest.listAssets();
    final pathsSet = paths.toSet();
    var ids = <String>[];

    if (pathsSet.contains('fashion-dataset/index.json')) {
      try {
        final raw = await bundle.loadString('fashion-dataset/index.json');
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          final list = decoded['ids'];
          if (list is List) {
            ids =
                list
                    .map((e) => e.toString())
                    .where((s) => s.isNotEmpty)
                    .toList();
          }
        }
      } catch (_) {}
    }

    if (ids.isEmpty) {
      ids =
          paths
              .where(
                (p) =>
                    p.startsWith('fashion-dataset/meta/') &&
                    p.endsWith('.json'),
              )
              .map((p) => p.split('/').last.replaceAll('.json', ''))
              .where((s) => s.isNotEmpty)
              .toList();
    }

    ids = ids.toSet().toList()..sort(_naturalIdCompare);

    final cards = <FashionStyleCard>[];
    for (final id in ids) {
      final path = 'fashion-dataset/meta/$id.json';
      if (!pathsSet.contains(path)) continue;
      try {
        final raw = await bundle.loadString(path);
        final decoded = jsonDecode(raw);
        if (decoded is! Map<String, dynamic>) continue;
        final card = _parseModernMeta(id, decoded);
        if (card != null) cards.add(card);
      } catch (_) {}
    }

    cards.shuffle(Random());
    final rng = Random();
    final targetCount =
        kTasteSwipeDeckMin +
        rng.nextInt(kTasteSwipeDeckMax - kTasteSwipeDeckMin + 1);
    final limit = min(targetCount, cards.length);
    return cards.take(limit).toList();
  }
}
