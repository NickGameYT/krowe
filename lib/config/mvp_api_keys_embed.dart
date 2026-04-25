/// MVP: дублирует содержимое [ai_api_keys.txt] в **корне проекта** (рядом с `pubspec.yaml`).
/// При смене ключа обновите **оба** места, либо оставьте только файл — тогда используется asset.
///
/// Нужен как запасной вариант, если `rootBundle.loadString` недоступен до первого кадра.
const String kMvpApiKeysFileText = r'''# Универсальный ключ Zveno.ai — доступ ко всем моделям (в т.ч. google/gemini-3.1-flash-image-preview)
Zveno.ai = sk-1YZIbF8RPnDDwoVHPkrBBjfobZW7To7nhH0jTQwNLO4
''';
