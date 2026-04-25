import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'gemini_capsule_service.dart';

/// Результат классификации фото вещи (строго из допустимых списков).
class WardrobeAiLabels {
  const WardrobeAiLabels({
    required this.category,
    required this.name,
    required this.color,
    required this.season,
  });

  final String category;
  final String name;
  final String color;
  final String season;
}

/// Классификация вещи по фото через Zveno (Gemini vision).
class ZvenoWardrobeClassifierService {
  ZvenoWardrobeClassifierService({http.Client? client})
      : _client = client ?? http.Client();

  final http.Client _client;

  static const String _baseUrl = 'https://api.zveno.ai/v1';

  static const List<String> _categories = [
    'Верх',
    'Низ',
    'Обувь',
    'Аксессуары',
    'Верхняя одежда',
    'Другое',
  ];

  static const List<String> _colors = [
    'Белый',
    'Чёрный',
    'Синий',
    'Серый',
    'Бежевый',
    'Красный',
    'Зелёный',
    'Другое',
  ];

  static const List<String> _seasons = [
    'Весна',
    'Лето',
    'Осень',
    'Зима',
    'Всесезон',
  ];

  /// [imageBytes] — JPEG или PNG после обработки (маска и т.д.).
  Future<WardrobeAiLabels> classify(Uint8List imageBytes) async {
    final key = GeminiCapsuleService.zvenoApiKey;
    if (key.isEmpty) {
      return _fallback();
    }

    final model = GeminiCapsuleService.zvenoModelId;
    final b64 = base64Encode(imageBytes);
    final mime = _looksLikePng(imageBytes) ? 'image/png' : 'image/jpeg';
    final dataUrl = 'data:$mime;base64,$b64';

    final systemPrompt =
        'Ты помощник гардероба. По фото одежды/обуви/аксессуара ответь ОДНИМ JSON без markdown и без текста вокруг. '
        'Формат: {"category":"...","name":"...","color":"...","season":"..."}. '
        'category — строго одна из: ${_categories.join(", ")}. '
        'name — короткое название на русском (2–5 слов), без кавычек. '
        'color — строго одна из: ${_colors.join(", ")} (по основному цвету вещи). '
        'season — строго одна из: ${_seasons.join(", ")}.';

    final uri = Uri.parse('$_baseUrl/chat/completions');
    final response = await _client.post(
      uri,
      headers: {
        'Authorization': 'Bearer $key',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'model': model,
        'temperature': 0.25,
        'messages': [
          {
            'role': 'system',
            'content': systemPrompt,
          },
          {
            'role': 'user',
            'content': [
              {
                'type': 'text',
                'text':
                    'Определи категорию и метаданные для этой вещи по изображению.',
              },
              {
                'type': 'image_url',
                'image_url': {'url': dataUrl},
              },
            ],
          },
        ],
      }),
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      return _fallback();
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final choices = decoded['choices'];
    if (choices is! List || choices.isEmpty) return _fallback();
    final msg = choices.first['message'];
    final content = msg is Map ? msg['content'] : null;
    if (content is! String || content.trim().isEmpty) return _fallback();

    final parsed = _parseJson(content);
    if (parsed == null) return _fallback();

    final cat = _pickClosest(
      (parsed['category'] as String?)?.trim() ?? '',
      _categories,
      'Другое',
    );
    final col = _pickClosest(
      (parsed['color'] as String?)?.trim() ?? '',
      _colors,
      'Другое',
    );
    final sea = _pickClosest(
      (parsed['season'] as String?)?.trim() ?? '',
      _seasons,
      'Всесезон',
    );
    var name = (parsed['name'] as String?)?.trim() ?? '';
    if (name.isEmpty) name = 'Вещь';

    return WardrobeAiLabels(
      category: cat,
      name: name.length > 80 ? '${name.substring(0, 77)}...' : name,
      color: col,
      season: sea,
    );
  }

  bool _looksLikePng(Uint8List b) =>
      b.length >= 8 &&
      b[0] == 0x89 &&
      b[1] == 0x50 &&
      b[2] == 0x4E &&
      b[3] == 0x47;

  Map<String, dynamic>? _parseJson(String content) {
    try {
      final direct = jsonDecode(content);
      if (direct is Map<String, dynamic>) return direct;
    } catch (_) {}
    final start = content.indexOf('{');
    final end = content.lastIndexOf('}');
    if (start >= 0 && end > start) {
      try {
        final decoded = jsonDecode(content.substring(start, end + 1));
        if (decoded is Map<String, dynamic>) return decoded;
      } catch (_) {}
    }
    return null;
  }

  String _pickClosest(String raw, List<String> allowed, String fallback) {
    final t = raw.trim();
    if (t.isEmpty) return fallback;
    for (final a in allowed) {
      if (a.toLowerCase() == t.toLowerCase()) return a;
    }
    for (final a in allowed) {
      if (t.toLowerCase().contains(a.toLowerCase())) return a;
    }
    return fallback;
  }

  WardrobeAiLabels _fallback() {
    return const WardrobeAiLabels(
      category: 'Другое',
      name: 'Вещь',
      color: 'Другое',
      season: 'Всесезон',
    );
  }
}
