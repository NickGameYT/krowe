import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;

import '../config/mvp_api_keys_embed.dart';
import '../models/capsule_ai_suggestion.dart';
import '../models/wardrobe_item.dart';
import 'capsule_ai_logic.dart';

/// Сборка капсулы через **Zveno.ai** (OpenAI-совместимый API) с моделью Google Gemini.
///
/// Ключ Zveno: при сборке подхватывается из **`ai_api_keys.txt` в корне проекта** (см. `pubspec.yaml` → assets).
/// Дополнительно — резерв в [kMvpApiKeysFileText] (MVP). Переопределение: `--dart-define=ZVENOAI_API_KEY=...`.
class GeminiCapsuleService {
  GeminiCapsuleService({http.Client? client})
    : _client = client ?? http.Client();

  static const String _baseUrl = 'https://api.zveno.ai/v1';

  /// `--dart-define=ZVENOAI_API_KEY=...` (перекрывает ключ из файла).
  static const String _envApiKey = String.fromEnvironment('ZVENOAI_API_KEY');

  /// Ключ из [ai_api_keys.txt], подгружается в [preloadApiKeysFromAsset].
  static String? _zvenoKeyFromAsset;

  /// Полное имя модели на стороне Zveno (как в их доке / Python).
  static const String _defaultModel = 'google/gemini-3.1-flash-image-preview';

  static const String _envModel = String.fromEnvironment(
    'ZVENO_MODEL',
    defaultValue: _defaultModel,
  );

  final http.Client _client;

  /// Вызвать один раз при старте приложения (см. [main]).
  /// Сначала читает asset `ai_api_keys.txt` (из корня репозитория при `flutter build`), иначе — встроенную копию.
  static Future<void> preloadApiKeysFromAsset() async {
    String? text;
    try {
      text = await rootBundle.loadString('ai_api_keys.txt');
    } catch (_) {
      text = null;
    }
    _zvenoKeyFromAsset =
        _parseZvenoKeyFromKeysFile(text ?? '') ??
        _parseZvenoKeyFromKeysFile(kMvpApiKeysFileText);
  }

  /// Строка вида `Zveno.ai = sk-...` (лейбл содержит `zveno`).
  static String? _parseZvenoKeyFromKeysFile(String text) {
    for (final raw in text.split('\n')) {
      final line = raw.trim();
      if (line.isEmpty || line.startsWith('#')) continue;
      final eq = line.indexOf('=');
      if (eq <= 0) continue;
      final label = line.substring(0, eq).trim().toLowerCase();
      if (!label.contains('zveno')) continue;
      final val = line.substring(eq + 1).trim();
      if (val.isEmpty) continue;
      return val;
    }
    return null;
  }

  /// Сначала `--dart-define`, иначе asset / встроенная копия корневого `ai_api_keys.txt`.
  static String get zvenoApiKey {
    final e = _envApiKey.trim();
    if (e.isNotEmpty) return e;
    final fromAsset = (_zvenoKeyFromAsset ?? '').trim();
    if (fromAsset.isNotEmpty) return fromAsset;
    return (_parseZvenoKeyFromKeysFile(kMvpApiKeysFileText) ?? '').trim();
  }

  /// Модель по умолчанию / из `--dart-define=ZVENO_MODEL`.
  static String get zvenoModelId {
    final m = _envModel.trim();
    return m.isNotEmpty ? m : _defaultModel;
  }

  String get apiKey => GeminiCapsuleService.zvenoApiKey;

  String get modelId => GeminiCapsuleService.zvenoModelId;

  bool get isConfigured => apiKey.isNotEmpty;

  Future<CapsuleAiSuggestion> suggestCapsule({
    required List<WardrobeItem> wardrobe,
    String? userTaste,
    Map<String, dynamic>? tasteProfile,
  }) async {
    if (!isConfigured) {
      throw Exception(
        'Не задан ключ Zveno: строка «Zveno.ai = ...» в ai_api_keys.txt '
        'или --dart-define=ZVENOAI_API_KEY=...',
      );
    }
    if (wardrobe.isEmpty) {
      throw Exception('Гардероб пуст.');
    }

    final prompt = _buildPrompt(
      wardrobe: wardrobe,
      userTaste: userTaste,
      tasteProfile: tasteProfile,
    );
    final uri = Uri.parse('$_baseUrl/chat/completions');

    final response = await _client.post(
      uri,
      headers: {
        'Authorization': 'Bearer $apiKey',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'model': modelId,
        'temperature': 0.4,
        'messages': [
          {
            'role': 'system',
            'content':
                'Ты AI-стилист. Отвечай строго JSON-объектом без markdown. '
                'Формат: {"name":"...","season":"...","itemIds":["idTop","idBottom","idShoes"],"reason":"..."}. '
                'Поле itemIds содержит РОВНО 3 разных id: 1 верх (slot top), 1 низ (slot bottom), 1 обувь (slot shoes). '
                'Запрещено: 2 верха, 2 низа, 2 пары обуви. '
                'Если данные вкуса переданы в tasteProfile, учитывай их как приоритет. '
                'Поле reason — 2–6 предложений на русском: почему выбраны именно эти вещи и как они сочетаются.',
          },
          {'role': 'user', 'content': prompt},
        ],
      }),
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        'Zveno API ошибка ${response.statusCode}: ${response.body}',
      );
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final choices = decoded['choices'];
    if (choices is! List || choices.isEmpty) {
      throw Exception('Пустой ответ модели');
    }
    final message = choices.first['message'];
    final content = message is Map<String, dynamic> ? message['content'] : null;
    if (content is! String || content.trim().isEmpty) {
      throw Exception('Ответ модели без content');
    }

    final parsed = _safeParseJsonObject(content);
    if (parsed == null) {
      throw Exception('Не удалось распарсить JSON ответа модели');
    }

    final fallbackSeason = CapsuleAiLogic.guessSeason(wardrobe);
    final itemById = {for (final it in wardrobe) it.id: it};
    final itemIdsSet = itemById.keys.toSet();
    final rawIds = parsed['itemIds'];
    final modelSelected = <String>[];
    if (rawIds is List) {
      for (final id in rawIds) {
        if (id is String &&
            itemIdsSet.contains(id) &&
            !modelSelected.contains(id)) {
          modelSelected.add(id);
        }
      }
    }

    var selected = CapsuleAiLogic.normalizeAiTripleCapsule(
      wardrobe: wardrobe,
      modelSelectedIds: modelSelected,
    );

    if (selected.length < 3) {
      selected = CapsuleAiLogic.normalizeAiTripleCapsule(
        wardrobe: wardrobe,
        modelSelectedIds: const [],
      );
    }

    if (selected.length < 3) {
      throw Exception(
        'В гардеробе нужны хотя бы по одной вещи категорий «Верх», «Низ» и «Обувь» '
        '(или похожие слова в названии), чтобы собрать капсулу из трёх вещей.',
      );
    }

    final seasonRaw = (parsed['season'] as String?)?.trim();
    final season =
        CapsuleAiLogic.allowedSeasons.contains(seasonRaw)
            ? seasonRaw!
            : fallbackSeason;
    final name =
        ((parsed['name'] as String?)?.trim().isNotEmpty == true)
            ? (parsed['name'] as String).trim()
            : 'AI капсула';
    final reason =
        ((parsed['reason'] as String?)?.trim().isNotEmpty == true)
            ? (parsed['reason'] as String).trim()
            : 'Собрано автоматически по составу гардероба.';

    return CapsuleAiSuggestion(
      name: name,
      season: season,
      itemIds: selected.take(3).toList(),
      reason: reason,
    );
  }

  String _buildPrompt({
    required List<WardrobeItem> wardrobe,
    String? userTaste,
    Map<String, dynamic>? tasteProfile,
  }) {
    final buffer = StringBuffer();
    buffer.writeln(
      'Собери мини-капсулу из РОВНО ТРЁХ вещей: один верх (slot top), один низ (slot bottom), одна обувь (slot shoes).',
    );
    buffer.writeln(
      'Не выбирай верхнюю одежду, аксессуары и unknown. Учитывай сезон и сочетаемость цветов.',
    );
    if (tasteProfile != null && tasteProfile.isNotEmpty) {
      buffer.writeln(
        'Структурированный профиль вкуса (приоритет при выборе): ${jsonEncode(tasteProfile)}',
      );
    } else if (userTaste != null && userTaste.trim().isNotEmpty) {
      buffer.writeln(
        'Предпочтения пользователя (legacy fallback): ${userTaste.trim()}',
      );
    } else {
      buffer.writeln('Предпочтения пользователя не заданы.');
    }
    buffer.writeln('Верни только JSON.');
    buffer.writeln('Список вещей:');
    for (final it in wardrobe) {
      final category =
          it.category == 'Другое' && it.customCategory != null
              ? it.customCategory
              : it.category;
      final color =
          it.color == 'Другое' && it.customColor != null
              ? it.customColor
              : it.color;
      final slot = CapsuleAiLogic.slotOf(it);
      buffer.writeln(
        '- {"id":"${it.id}","name":"${it.name}","category":"$category","slot":"$slot","color":"$color","season":"${it.season}"}',
      );
    }
    buffer.writeln(
      'Формат ответа: {"name":"...","season":"Весна|Лето|Осень|Зима|Всесезон","itemIds":["idTop","idBottom","idShoes"],"reason":"..."}',
    );
    return buffer.toString();
  }

  Map<String, dynamic>? _safeParseJsonObject(String content) {
    try {
      final direct = jsonDecode(content);
      if (direct is Map<String, dynamic>) return direct;
    } catch (_) {
      // ignore
    }
    final start = content.indexOf('{');
    final end = content.lastIndexOf('}');
    if (start >= 0 && end > start) {
      final chunk = content.substring(start, end + 1);
      try {
        final decoded = jsonDecode(chunk);
        if (decoded is Map<String, dynamic>) return decoded;
      } catch (_) {
        return null;
      }
    }
    return null;
  }
}
