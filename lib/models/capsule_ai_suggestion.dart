/// Результат запроса к модели для сборки капсулы.
class CapsuleAiSuggestion {
  const CapsuleAiSuggestion({
    required this.name,
    required this.season,
    required this.itemIds,
    required this.reason,
  });

  final String name;
  final String season;
  final List<String> itemIds;
  final String reason;
}
