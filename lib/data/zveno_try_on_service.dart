import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'gemini_capsule_service.dart';
import '../models/wardrobe_item.dart';

/// Примерка капсулы на фото пользователя через Zveno (Gemini image).
class ZvenoTryOnService {
  ZvenoTryOnService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const String _baseUrl = 'https://api.zveno.ai/v1';

  /// Генерирует изображение «человек в образе из капсулы». Возвращает JPEG/PNG байты.
  Future<Uint8List> generateTryOn({
    required Uint8List userPhotoBytes,
    required String capsuleName,
    required List<WardrobeItem> capsuleItems,
  }) async {
    final key = GeminiCapsuleService.zvenoApiKey;
    if (key.isEmpty) {
      throw Exception('Не задан ключ Zveno');
    }

    if (capsuleItems.isEmpty) {
      throw Exception('В капсуле нет вещей');
    }

    final model = GeminiCapsuleService.zvenoModelId;
    final userB64 = base64Encode(userPhotoBytes);
    final userDataUrl = 'data:image/jpeg;base64,$userB64';

    final content = <Map<String, dynamic>>[
      {
        'type': 'text',
        'text': _buildPrompt(capsuleName, capsuleItems),
      },
      {
        'type': 'image_url',
        'image_url': {'url': userDataUrl},
      },
    ];

    var attached = 0;
    const maxRefs = 8;
    for (final it in capsuleItems) {
      if (attached >= maxRefs) break;
      final u = it.imageUrl?.trim();
      if (u != null && u.isNotEmpty) {
        content.add({
          'type': 'image_url',
          'image_url': {'url': u},
        });
        attached++;
      }
    }

    final uri = Uri.parse('$_baseUrl/chat/completions');
    final body = <String, dynamic>{
      'model': model,
      'temperature': 0.75,
      'messages': [
        {
          'role': 'user',
          'content': content,
        },
      ],
      'extra_body': {
        'modalities': ['image', 'text'],
      },
    };

    final response = await _client.post(
      uri,
      headers: {
        'Authorization': 'Bearer $key',
        'Content-Type': 'application/json',
      },
      body: jsonEncode(body),
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        'Zveno ${response.statusCode}: ${response.body.length > 800 ? response.body.substring(0, 800) : response.body}',
      );
    }

    return _extractImageBytes(response.body);
  }

  String _buildPrompt(String capsuleName, List<WardrobeItem> items) {
    final buf = StringBuffer();
    buf.writeln(
      'Первое изображение — фото человека (пользователь). Далее — фото вещей из капсулы «$capsuleName».',
    );
    buf.writeln(
      'Сгенерируй ОДНО новое фотореалистичное изображение: этот же человек в полном образе из этих вещей. '
      'Сохрани узнаваемость лица и телосложения, естественная поза (полный рост или по пояс), мягкий свет. '
      'Если каких-то вещей нет на фото, опирайся на их названия ниже.',
    );
    buf.writeln('Состав (название · категория · цвет):');
    for (final it in items) {
      final cat = it.category == 'Другое' && it.customCategory != null
          ? it.customCategory
          : it.category;
      final col = it.color == 'Другое' && it.customColor != null
          ? it.customColor
          : it.color;
      buf.writeln('- ${it.name} · $cat · $col');
    }
    buf.writeln('Верни изображение результата (без лишнего текста в ответе, если возможно).');
    return buf.toString();
  }

  Future<Uint8List> _extractImageBytes(String responseBody) async {
    final decoded = jsonDecode(responseBody);
    if (decoded is! Map<String, dynamic>) {
      throw Exception('Ответ не JSON');
    }
    if (decoded['error'] != null) {
      throw Exception('API: ${decoded['error']}');
    }

    final choices = decoded['choices'];
    if (choices is! List || choices.isEmpty) {
      throw Exception('Нет choices в ответе');
    }

    final msg = choices.first['message'];
    if (msg is! Map<String, dynamic>) {
      throw Exception('Нет message');
    }

    final images = msg['images'];
    if (images is List) {
      for (final img in images) {
        if (img is Map<String, dynamic>) {
          final u = img['url'] ??
              img['image_url'] ??
              (img['imageUrl'] as String?);
          if (u is String) {
            return _bytesFromUrlOrData(u);
          }
          final nested = img['image_url'];
          if (nested is Map && nested['url'] is String) {
            return _bytesFromUrlOrData(nested['url'] as String);
          }
        }
      }
    }

    final content = msg['content'];
    if (content is String) {
      final t = content.trim();
      if (t.startsWith('http://') || t.startsWith('https://')) {
        return _download(t);
      }
      try {
        return Uint8List.fromList(base64Decode(t.replaceAll(RegExp(r'\s'), '')));
      } catch (_) {}
    }

    if (content is List) {
      for (final part in content) {
        if (part is! Map<String, dynamic>) continue;
        final ptype = part['type'] as String?;
        if (ptype == 'image_url' && part['image_url'] is Map) {
          final url = (part['image_url'] as Map)['url'];
          if (url is String) {
            return _bytesFromUrlOrData(url);
          }
        }
        if (ptype == 'image' && part['source'] is Map) {
          final src = part['source'] as Map;
          if (src['data'] is String) {
            return Uint8List.fromList(
              base64Decode((src['data'] as String).replaceAll(RegExp(r'\s'), '')),
            );
          }
        }
      }
    }

    final snippet = responseBody.length > 1200
        ? '${responseBody.substring(0, 1200)}…'
        : responseBody;
    throw Exception('В ответе нет изображения. Фрагмент: $snippet');
  }

  Future<Uint8List> _bytesFromUrlOrData(String url) async {
    if (url.startsWith('data:image')) {
      final comma = url.indexOf(',');
      if (comma <= 0) {
        throw Exception('Некорректный data URL');
      }
      final b64 = url.substring(comma + 1).trim();
      return Uint8List.fromList(base64Decode(b64.replaceAll(RegExp(r'\s'), '')));
    }
    return _download(url);
  }

  Future<Uint8List> _download(String url) async {
    final r = await _client.get(Uri.parse(url));
    if (r.statusCode < 200 || r.statusCode >= 300) {
      throw Exception('Скачивание изображения: ${r.statusCode}');
    }
    return Uint8List.fromList(r.bodyBytes);
  }
}
