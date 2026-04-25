import 'dart:async';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image/image.dart' as img;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/capsule_model.dart';
import '../models/wardrobe_item.dart';

/// Данные гардероба и капсул пользователя: `users/{uid}/…`.
class WardrobeRepository {
  WardrobeRepository(this._uid);

  final String _uid;
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  static const Duration _kUploadTimeout = Duration(seconds: 60);
  static const int _kUploadRetries = 3;

  CollectionReference<Map<String, dynamic>> get _itemsCol =>
      _db.collection('users').doc(_uid).collection('wardrobeItems');

  CollectionReference<Map<String, dynamic>> get _capsulesCol =>
      _db.collection('users').doc(_uid).collection('capsules');

  bool _isTransientUploadError(Object e) {
    if (e is TimeoutException) return true;
    final t = e.toString().toLowerCase();
    return t.contains('connection reset by peer') ||
        t.contains('connection closed before full header') ||
        t.contains('clientexception') ||
        t.contains('socketexception') ||
        t.contains('timed out') ||
        t.contains('timeout');
  }

  Future<void> _uploadBinaryWithRetry(
    dynamic storage,
    String path,
    Uint8List bytes, {
    required String contentType,
  }) async {
    Object? lastError;
    for (var attempt = 1; attempt <= _kUploadRetries; attempt++) {
      try {
        await storage
            .uploadBinary(
              path,
              bytes,
              fileOptions: FileOptions(contentType: contentType, upsert: false),
            )
            .timeout(_kUploadTimeout);
        return;
      } catch (e) {
        lastError = e;
        if (attempt >= _kUploadRetries || !_isTransientUploadError(e)) {
          rethrow;
        }
        await Future<void>.delayed(Duration(milliseconds: 450 * attempt));
      }
    }
    if (lastError != null) throw lastError;
  }

  Stream<List<WardrobeItem>> watchItems() {
    return _itemsCol
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map(WardrobeItem.fromDoc).toList());
  }

  /// Загрузка фото вещи в Storage: `users/{uid}/wardrobe/*.jpg`.
  Future<String> uploadItemImageBytes(Uint8List bytes) async {
    final storage = Supabase.instance.client.storage.from('images');
    final path =
        'users/$_uid/wardrobe/${DateTime.now().millisecondsSinceEpoch}.jpg';

    await _uploadBinaryWithRetry(
      storage,
      path,
      bytes,
      contentType: 'image/jpeg',
    );
    return storage.getPublicUrl(path);
  }

  bool _looksLikePng(Uint8List b) =>
      b.length >= 8 &&
      b[0] == 0x89 &&
      b[1] == 0x50 &&
      b[2] == 0x4E &&
      b[3] == 0x47;

  bool _hasMeaningfulAlpha(img.Image im) {
    final step = (im.width * im.height / 6000).ceil().clamp(1, 50);
    var idx = 0;
    for (var y = 0; y < im.height; y++) {
      for (var x = 0; x < im.width; x++) {
        if ((idx++ % step) != 0) continue;
        if (im.getPixel(x, y).a.toInt() < 250) return true;
      }
    }
    return false;
  }

  img.Image _normalizeForUpload(img.Image src) {
    var im = img.bakeOrientation(src).convert(numChannels: 4);
    const maxSide = 1600;
    if (im.width > maxSide || im.height > maxSide) {
      im = img.copyResize(
        im,
        width: im.width >= im.height ? maxSide : null,
        height: im.height > im.width ? maxSide : null,
        interpolation: img.Interpolation.cubic,
      );
    }
    return im;
  }

  /// Автовыбор формата сохранения для фото вещи (PNG/JPEG).
  /// Сначала нормализует изображение (ориентация+resize), затем загружает
  /// максимально совместимым способом.
  Future<String> uploadItemImageSmartBytes(Uint8List bytes) async {
    final decoded = img.decodeImage(bytes);
    if (decoded != null) {
      final normalized = _normalizeForUpload(decoded);
      final keepPng = _looksLikePng(bytes) && _hasMeaningfulAlpha(normalized);
      if (keepPng) {
        final png = Uint8List.fromList(img.encodePng(normalized, level: 5));
        return uploadItemImagePngBytes(png).onError((_, __) async {
          final jpg = Uint8List.fromList(
            img.encodeJpg(normalized, quality: 88),
          );
          return uploadItemImageBytes(jpg);
        });
      }
      final jpg = Uint8List.fromList(img.encodeJpg(normalized, quality: 88));
      return uploadItemImageBytes(jpg);
    }

    // Если декодер не распознал формат — пробуем как есть.
    if (_looksLikePng(bytes)) {
      return uploadItemImagePngBytes(bytes);
    }
    return uploadItemImageBytes(bytes);
  }

  /// С прозрачностью (PNG), например после удаления фона — JPEG альфу не хранит.
  Future<String> uploadItemImagePngBytes(Uint8List bytes) async {
    final storage = Supabase.instance.client.storage.from('images');
    final path =
        'users/$_uid/wardrobe/${DateTime.now().millisecondsSinceEpoch}.png';

    await _uploadBinaryWithRetry(
      storage,
      path,
      bytes,
      contentType: 'image/png',
    );
    return storage.getPublicUrl(path);
  }

  /// Результат примерки капсулы: `users/{uid}/capsules/tryon/*.jpg`.
  Future<String> uploadCapsuleTryOnBytes(Uint8List bytes) async {
    final storage = Supabase.instance.client.storage.from('images');
    final path =
        'users/$_uid/capsules/tryon/${DateTime.now().millisecondsSinceEpoch}.jpg';
    await _uploadBinaryWithRetry(
      storage,
      path,
      bytes,
      contentType: 'image/jpeg',
    );
    return storage.getPublicUrl(path);
  }

  Future<String> uploadAvatarBytes(Uint8List bytes) async {
    final storage = Supabase.instance.client.storage.from('images');
    final path =
        'users/$_uid/avatar/${DateTime.now().millisecondsSinceEpoch}.jpg';
    await _uploadBinaryWithRetry(
      storage,
      path,
      bytes,
      contentType: 'image/jpeg',
    );
    return storage.getPublicUrl(path);
  }

  Future<void> addItem({
    required String name,
    required String category,
    required String color,
    required String season,
    String? imageUrl,
    String? customCategory,
    String? customColor,
  }) {
    final data = <String, dynamic>{
      'name': name.trim().isEmpty ? 'Вещь' : name.trim(),
      'category': category,
      'color': color,
      'season': season,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (imageUrl != null && imageUrl.isNotEmpty) {
      data['imageUrl'] = imageUrl;
    }
    if (customCategory != null && customCategory.trim().isNotEmpty) {
      data['customCategory'] = customCategory.trim();
    }
    if (customColor != null && customColor.trim().isNotEmpty) {
      data['customColor'] = customColor.trim();
    }
    return _itemsCol.add(data);
  }

  Future<void> updateItem({
    required String id,
    required String name,
    required String category,
    required String color,
    required String season,
    String? imageUrl,
    String? customCategory,
    String? customColor,
  }) {
    final data = <String, dynamic>{
      'name': name.trim().isNotEmpty ? name.trim() : 'Вещь',
      'category': category,
      'color': color,
      'season': season,
      'updatedAt': FieldValue.serverTimestamp(),
      'imageUrl': imageUrl,
      'customCategory':
          customCategory?.trim().isNotEmpty == true
              ? customCategory!.trim()
              : FieldValue.delete(),
      'customColor':
          customColor?.trim().isNotEmpty == true
              ? customColor!.trim()
              : FieldValue.delete(),
    };
    return _itemsCol.doc(id).set(data, SetOptions(merge: true));
  }

  String? _extractImagesBucketPathFromUrl(String? imageUrl) {
    final raw = imageUrl?.trim();
    if (raw == null || raw.isEmpty) return null;
    final uri = Uri.tryParse(raw);
    if (uri == null) return null;
    final marker = '/storage/v1/object/public/images/';
    final fullPath = uri.path;
    final idx = fullPath.indexOf(marker);
    if (idx >= 0) {
      final rel = fullPath.substring(idx + marker.length);
      return rel.isEmpty ? null : rel;
    }
    if (!raw.startsWith('http') && raw.contains('/')) return raw;
    return null;
  }

  Future<void> _deleteStorageObjectByPublicUrl(String? imageUrl) async {
    final relPath = _extractImagesBucketPathFromUrl(imageUrl);
    if (relPath == null) return;
    try {
      final storage = Supabase.instance.client.storage.from('images');
      await storage.remove([relPath]).timeout(const Duration(seconds: 20));
    } catch (_) {
      // Best-effort cleanup: не ломаем удаление карточки.
    }
  }

  Future<void> deleteItem(String id) async {
    final doc = await _itemsCol.doc(id).get();
    final imageUrl = doc.data()?['imageUrl'] as String?;
    await _itemsCol.doc(id).delete();
    await _deleteStorageObjectByPublicUrl(imageUrl);
  }

  Stream<List<CapsuleModel>> watchCapsules() {
    return _capsulesCol
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map(CapsuleModel.fromDoc).toList());
  }

  /// Один документ капсулы (для обновления примерки без закрытия шита).
  Stream<CapsuleModel?> watchCapsule(String capsuleId) {
    return _capsulesCol.doc(capsuleId).snapshots().map((s) {
      if (!s.exists) return null;
      return CapsuleModel.fromDoc(s);
    });
  }

  Future<void> setCapsuleTryOnImage({
    required String capsuleId,
    required String imageUrl,
  }) {
    return _capsulesCol.doc(capsuleId).set({
      'tryOnImageUrl': imageUrl,
      'tryOnUpdatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> addCapsule({
    required String name,
    required String season,
    required List<String> itemIds,
    bool aiGenerated = false,
    String? aiReason,
  }) {
    final data = <String, dynamic>{
      'name': name.trim().isEmpty ? 'Капсула' : name.trim(),
      'season': season,
      'itemIds': itemIds,
      'createdAt': FieldValue.serverTimestamp(),
      'aiGenerated': aiGenerated,
    };
    if (aiGenerated && aiReason != null && aiReason.trim().isNotEmpty) {
      data['aiReason'] = aiReason.trim();
    }
    return _capsulesCol.add(data);
  }

  Future<void> deleteCapsule(String id) => _capsulesCol.doc(id).delete();
}
