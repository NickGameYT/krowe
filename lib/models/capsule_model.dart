import 'package:cloud_firestore/cloud_firestore.dart';

class CapsuleModel {
  CapsuleModel({
    required this.id,
    required this.name,
    required this.season,
    required this.itemIds,
    this.aiGenerated = false,
    this.aiReason,
    this.tryOnImageUrl,
  });

  final String id;
  final String name;
  final String season;
  final List<String> itemIds;

  /// Капсула собрана кнопкой AI (есть объяснение модели).
  final bool aiGenerated;

  /// Текст «почему такая капсула» — только для [aiGenerated].
  final String? aiReason;

  /// Сохранённый результат «примерки на себе» (Supabase public URL).
  final String? tryOnImageUrl;

  factory CapsuleModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    final raw = d['itemIds'];
    final ids = <String>[];
    if (raw is List) {
      for (final e in raw) {
        if (e is String) ids.add(e);
      }
    }
    final aiGen = d['aiGenerated'] == true;
    final reasonRaw = d['aiReason'];
    final reason = reasonRaw is String && reasonRaw.trim().isNotEmpty
        ? reasonRaw.trim()
        : null;
    final tryOnRaw = d['tryOnImageUrl'];
    final tryOnUrl = tryOnRaw is String && tryOnRaw.trim().isNotEmpty
        ? tryOnRaw.trim()
        : null;
    return CapsuleModel(
      id: doc.id,
      name: (d['name'] as String?)?.trim().isNotEmpty == true
          ? (d['name'] as String).trim()
          : 'Капсула',
      season: (d['season'] as String?) ?? '',
      itemIds: ids,
      aiGenerated: aiGen,
      aiReason: aiGen ? reason : null,
      tryOnImageUrl: tryOnUrl,
    );
  }
}
