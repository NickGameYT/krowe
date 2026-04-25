import '../models/wardrobe_item.dart';

/// Общая логика нормализации выбора вещей после ответа модели (слоты, сезон).
class CapsuleAiLogic {
  CapsuleAiLogic._();

  static const List<String> allowedSeasons = [
    'Весна',
    'Лето',
    'Осень',
    'Зима',
    'Всесезон',
  ];

  static String guessSeason(List<WardrobeItem> items) {
    final counts = <String, int>{};
    for (final item in items) {
      if (allowedSeasons.contains(item.season)) {
        counts[item.season] = (counts[item.season] ?? 0) + 1;
      }
    }
    if (counts.isEmpty) return 'Всесезон';
    final sorted =
        counts.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return sorted.first.key;
  }

  static List<WardrobeItem> fallbackItems(List<WardrobeItem> items) {
    final selectedIds = normalizeCapsuleSelection(
      wardrobe: items,
      modelSelectedIds: const [],
    );
    final byId = {for (final it in items) it.id: it};
    return selectedIds.map((id) => byId[id]).whereType<WardrobeItem>().toList();
  }

  static bool wardrobeHasTripleBase(List<WardrobeItem> wardrobe) {
    var hasTop = false;
    var hasBottom = false;
    var hasShoes = false;
    for (final it in wardrobe) {
      final slot = slotOf(it);
      if (slot == 'top') hasTop = true;
      if (slot == 'bottom') hasBottom = true;
      if (slot == 'shoes') hasShoes = true;
      if (hasTop && hasBottom && hasShoes) return true;
    }
    return false;
  }

  static List<String> normalizeAiTripleCapsule({
    required List<WardrobeItem> wardrobe,
    required List<String> modelSelectedIds,
  }) {
    final byId = {for (final it in wardrobe) it.id: it};
    WardrobeItem? top;
    WardrobeItem? bottom;
    WardrobeItem? shoes;

    void tryTake(WardrobeItem it) {
      final slot = slotOf(it);
      if (slot == 'top' && top == null) top = it;
      if (slot == 'bottom' && bottom == null) bottom = it;
      if (slot == 'shoes' && shoes == null) shoes = it;
    }

    for (final id in modelSelectedIds) {
      final it = byId[id];
      if (it == null) continue;
      tryTake(it);
    }
    for (final it in wardrobe) {
      if (top != null && bottom != null && shoes != null) break;
      tryTake(it);
    }

    final out = <String>[];
    if (top != null) out.add(top!.id);
    if (bottom != null) out.add(bottom!.id);
    if (shoes != null) out.add(shoes!.id);
    return out;
  }

  static List<String> normalizeCapsuleSelection({
    required List<WardrobeItem> wardrobe,
    required List<String> modelSelectedIds,
  }) {
    final byId = {for (final it in wardrobe) it.id: it};
    final selected = <WardrobeItem>[];
    final usedMainSlots = <String>{};
    var accessories = 0;

    bool canTake(WardrobeItem it) {
      final slot = slotOf(it);
      if (slot == 'accessory') return accessories < 2;
      if (slot == 'unknown') return selected.length < 8;
      return !usedMainSlots.contains(slot);
    }

    void take(WardrobeItem it) {
      final slot = slotOf(it);
      selected.add(it);
      if (slot == 'accessory') {
        accessories++;
      } else if (slot != 'unknown') {
        usedMainSlots.add(slot);
      }
    }

    for (final id in modelSelectedIds) {
      final it = byId[id];
      if (it == null) continue;
      if (canTake(it)) take(it);
    }

    void fillSlot(String slot) {
      if (usedMainSlots.contains(slot)) return;
      for (final it in wardrobe) {
        if (slotOf(it) == slot && !selected.any((s) => s.id == it.id)) {
          take(it);
          return;
        }
      }
    }

    fillSlot('top');
    fillSlot('bottom');
    fillSlot('shoes');

    fillSlot('outerwear');
    for (final it in wardrobe) {
      if (selected.length >= 6) break;
      if (slotOf(it) == 'accessory' && !selected.any((s) => s.id == it.id)) {
        if (canTake(it)) take(it);
      }
    }

    for (final it in wardrobe) {
      if (selected.length >= 6) break;
      if (!selected.any((s) => s.id == it.id)) {
        take(it);
      }
    }

    return selected.map((e) => e.id).take(8).toList();
  }

  static String slotOf(WardrobeItem it) {
    final baseCategory =
        (it.category == 'Другое' && it.customCategory != null)
            ? it.customCategory!
            : it.category;
    final c = baseCategory.trim().toLowerCase();
    final n = it.name.trim().toLowerCase();
    final t = '$c $n';

    if (_containsAny(t, ['обув', 'кроссов', 'ботин', 'туфл', 'кед', 'сапог'])) {
      return 'shoes';
    }
    if (_containsAny(t, [
      'верхняя',
      'пальто',
      'куртк',
      'пухов',
      'плащ',
      'тренч',
    ])) {
      return 'outerwear';
    }
    if (_containsAny(t, [
      'аксесс',
      'сумк',
      'ремен',
      'шарф',
      'украш',
      'часы',
      'кеп',
    ])) {
      return 'accessory';
    }
    if (_containsAny(t, ['низ', 'брюк', 'джинс', 'юбк', 'шорт'])) {
      return 'bottom';
    }
    if (_containsAny(t, [
      'верх',
      'футбол',
      'рубаш',
      'блуз',
      'худи',
      'свит',
      'топ',
    ])) {
      return 'top';
    }
    if (_containsAny(t, ['плать', 'комбинез'])) {
      return 'top';
    }
    return 'unknown';
  }

  static bool _containsAny(String source, List<String> needles) {
    for (final n in needles) {
      if (source.contains(n)) return true;
    }
    return false;
  }
}
