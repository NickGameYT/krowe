import 'package:cloud_firestore/cloud_firestore.dart';

class TasteAxisStats {
  const TasteAxisStats({
    required this.tags,
    required this.categories,
    required this.colors,
    required this.seasons,
  });

  final Map<String, int> tags;
  final Map<String, int> categories;
  final Map<String, int> colors;
  final Map<String, int> seasons;

  Map<String, dynamic> toJson() => {
    'tags': tags,
    'categories': categories,
    'colors': colors,
    'seasons': seasons,
  };
}

class TasteProfileV2 {
  const TasteProfileV2({
    required this.version,
    required this.liked,
    required this.disliked,
    required this.totalSwipes,
    required this.likes,
    required this.dislikes,
    required this.summary,
    required this.snapshot,
  });

  final int version;
  final TasteAxisStats liked;
  final TasteAxisStats disliked;
  final int totalSwipes;
  final int likes;
  final int dislikes;
  final String summary;
  final Map<String, dynamic> snapshot;

  Map<String, dynamic> toJson() => {
    'version': version,
    'liked': liked.toJson(),
    'disliked': disliked.toJson(),
    'totalSwipes': totalSwipes,
    'likes': likes,
    'dislikes': dislikes,
    'summary': summary,
    'snapshot': snapshot,
  };
}

class TasteProfileRepository {
  TasteProfileRepository(this._uid);

  final String _uid;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> get _profileRef =>
      _db.collection('profiles').doc(_uid);

  Future<void> saveTasteProfile({
    required Map<String, int> likedTagStats,
    required Map<String, int> dislikedTagStats,
    required Map<String, int> likedCategoryStats,
    required Map<String, int> dislikedCategoryStats,
    required Map<String, int> likedColorStats,
    required Map<String, int> dislikedColorStats,
    required Map<String, int> likedSeasonStats,
    required Map<String, int> dislikedSeasonStats,
    required int totalSwipes,
    required int likes,
    required int dislikes,
  }) async {
    final liked = TasteAxisStats(
      tags: _normalizedMap(likedTagStats),
      categories: _normalizedMap(likedCategoryStats),
      colors: _normalizedMap(likedColorStats),
      seasons: _normalizedMap(likedSeasonStats),
    );
    final disliked = TasteAxisStats(
      tags: _normalizedMap(dislikedTagStats),
      categories: _normalizedMap(dislikedCategoryStats),
      colors: _normalizedMap(dislikedColorStats),
      seasons: _normalizedMap(dislikedSeasonStats),
    );
    final summary = buildSummaryV2(liked: liked, disliked: disliked);
    final snapshot = buildCapsuleTasteSnapshot(
      liked: liked,
      disliked: disliked,
    );
    final v2 = TasteProfileV2(
      version: 2,
      liked: liked,
      disliked: disliked,
      totalSwipes: totalSwipes,
      likes: likes,
      dislikes: dislikes,
      summary: summary,
      snapshot: snapshot,
    );

    await _profileRef.set({
      'tasteSchemaVersion': 2,
      'tasteProfileV2': v2.toJson(),
      'tasteStructured': snapshot,
      'tasteSummary': summary,
      'tasteLikedStats': liked.tags,
      'tasteDislikedStats': disliked.tags,
      'tasteTotalSwipes': totalSwipes,
      'tasteLikes': likes,
      'tasteDislikes': dislikes,
      'tasteUpdatedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<String?> getTasteSummary() async {
    final doc = await _profileRef.get();
    final data = doc.data();
    final fromV2 = _summaryFromV2(data?['tasteProfileV2']);
    if (fromV2 != null) return fromV2;
    final value = data?['tasteSummary'];
    if (value is String && value.trim().isNotEmpty) {
      return value.trim();
    }
    return null;
  }

  Future<Map<String, dynamic>?> getTasteStructured() async {
    final doc = await _profileRef.get();
    final data = doc.data();
    final v2 = data?['tasteProfileV2'];
    if (v2 is Map<String, dynamic>) {
      final snapshot = v2['snapshot'];
      if (snapshot is Map<String, dynamic>) return snapshot;
    }
    final structured = data?['tasteStructured'];
    if (structured is Map<String, dynamic>) return structured;
    return null;
  }

  Future<bool> hasCompletedTasteTest() async {
    final doc = await _profileRef.get();
    final data = doc.data();
    if (data == null) return false;
    final v2 = data['tasteProfileV2'];
    if (v2 is Map) {
      final summary = v2['summary'];
      if (summary is String && summary.trim().isNotEmpty) return true;
    }
    final totalSwipes = data['tasteTotalSwipes'];
    if (totalSwipes is num && totalSwipes.toInt() > 0) return true;
    final summary = data['tasteSummary'];
    if (summary is String && summary.trim().isNotEmpty) return true;
    return false;
  }

  Future<void> resetTasteProfile() async {
    await _profileRef.set({
      'tasteSchemaVersion': FieldValue.delete(),
      'tasteProfileV2': FieldValue.delete(),
      'tasteStructured': FieldValue.delete(),
      'tasteSummary': FieldValue.delete(),
      'tasteLikedStats': FieldValue.delete(),
      'tasteDislikedStats': FieldValue.delete(),
      'tasteTotalSwipes': FieldValue.delete(),
      'tasteLikes': FieldValue.delete(),
      'tasteDislikes': FieldValue.delete(),
      'tasteUpdatedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  static String buildSummaryV2({
    required TasteAxisStats liked,
    required TasteAxisStats disliked,
  }) {
    final likedTags = _topKeys(liked.tags, 5);
    final likedCategories = _topKeys(liked.categories, 3);
    final likedColors = _topKeys(liked.colors, 3);
    final likedSeasons = _topKeys(liked.seasons, 2);
    final dislikedTags = _topKeys(disliked.tags, 4);

    if (likedTags.isEmpty &&
        likedCategories.isEmpty &&
        likedColors.isEmpty &&
        likedSeasons.isEmpty) {
      return 'Предпочтения пока не определены';
    }
    final parts = <String>[
      if (likedTags.isNotEmpty) 'Нравится: ${likedTags.join(', ')}',
      if (likedCategories.isNotEmpty)
        'По категориям чаще выбирает: ${likedCategories.join(', ')}',
      if (likedColors.isNotEmpty) 'Любимые цвета: ${likedColors.join(', ')}',
      if (likedSeasons.isNotEmpty) 'Чаще под сезон: ${likedSeasons.join(', ')}',
      if (dislikedTags.isNotEmpty)
        'Скорее избегает: ${dislikedTags.join(', ')}',
    ];
    return '${parts.join('. ')}.';
  }

  static Map<String, dynamic> buildCapsuleTasteSnapshot({
    required TasteAxisStats liked,
    required TasteAxisStats disliked,
  }) {
    return {
      'version': 2,
      'topLikedTags': _topPairs(liked.tags, 10),
      'topDislikedTags': _topPairs(disliked.tags, 10),
      'categoryAffinity': _affinity(liked.categories, disliked.categories),
      'colorAffinity': _affinity(liked.colors, disliked.colors),
      'seasonAffinity': _affinity(liked.seasons, disliked.seasons),
    };
  }

  static Map<String, int> _normalizedMap(Map<String, int> raw) {
    final out = <String, int>{};
    raw.forEach((key, value) {
      final k = key.trim();
      if (k.isEmpty || value <= 0) return;
      out[k] = value;
    });
    return out;
  }

  static List<String> _topKeys(Map<String, int> source, int n) {
    final entries =
        source.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return entries.take(n).map((e) => e.key).toList();
  }

  static List<Map<String, dynamic>> _topPairs(Map<String, int> source, int n) {
    final entries =
        source.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return entries
        .take(n)
        .map((e) => {'name': e.key, 'score': e.value})
        .toList();
  }

  static List<Map<String, dynamic>> _affinity(
    Map<String, int> liked,
    Map<String, int> disliked,
  ) {
    final keys = <String>{...liked.keys, ...disliked.keys};
    final rows = <Map<String, dynamic>>[];
    for (final key in keys) {
      final l = liked[key] ?? 0;
      final d = disliked[key] ?? 0;
      rows.add({'name': key, 'score': l - d, 'liked': l, 'disliked': d});
    }
    rows.sort((a, b) => (b['score'] as int).compareTo(a['score'] as int));
    return rows.take(12).toList();
  }

  static String? _summaryFromV2(dynamic raw) {
    if (raw is! Map) return null;
    final summary = raw['summary'];
    if (summary is String && summary.trim().isNotEmpty) {
      return summary.trim();
    }
    return null;
  }
}
