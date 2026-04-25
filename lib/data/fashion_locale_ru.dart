// Перевод полей каталога Myntra для отображения пользователю и тегов на русском.

const Map<String, String> _seasonRu = {
  'Fall': 'осень',
  'Summer': 'лето',
  'Winter': 'зима',
  'Spring': 'весна',
};

const Map<String, String> _usageRu = {
  'Casual': 'повседневное',
  'Formal': 'деловое',
  'Party': 'для вечеринки',
  'Smart Casual': 'смарт-кэжуал',
  'Ethnic': 'этнический стиль',
  'Sports': 'спорт',
  'Sport': 'спорт',
  'Travel': 'путешествия',
  'Home': 'дом',
  'Miscellaneous': 'разное',
};

const Map<String, String> _fashionRu = {
  'Fashion': 'мода',
  'Western': 'western',
  'Indian': 'индийский стиль',
};

const Map<String, String> _colorRu = {
  'Black': 'чёрный',
  'White': 'белый',
  'Blue': 'синий',
  'Navy Blue': 'тёмно-синий',
  'Green': 'зелёный',
  'Red': 'красный',
  'Pink': 'розовый',
  'Grey': 'серый',
  'Gray': 'серый',
  'Brown': 'коричневый',
  'Yellow': 'жёлтый',
  'Orange': 'оранжевый',
  'Purple': 'фиолетовый',
  'Maroon': 'бордовый',
  'Beige': 'бежевый',
  'Cream': 'кремовый',
  'Gold': 'золотой',
  'Silver': 'серебристый',
  'Multi': 'мультицвет',
  'Teal': 'бирюзовый',
  'Turquoise': 'бирюзовый',
  'Olive': 'оливковый',
  'Charcoal': 'антрацит',
  'Sea Green': 'морская волна',
  'Magenta': 'пурпурный',
  'Khaki': 'хаки',
  'Rust': 'ржавый',
  'Copper': 'медный',
  'Peach': 'персиковый',
  'Lavender': 'лавандовый',
  'Mustard': 'горчичный',
  'Off White': 'молочный',
  'Burgundy': 'бургундский',
  'Coffee Brown': 'кофейный',
};

const Map<String, String> _articleRu = {
  'Tshirts': 'футболка',
  'Shirts': 'рубашка',
  'Jeans': 'джинсы',
  'Trousers': 'брюки',
  'Track Pants': 'спортивные брюки',
  'Tracksuits': 'спортивный костюм',
  'Shorts': 'шорты',
  'Casual Shoes': 'обувь casual',
  'Sports Shoes': 'кроссовки',
  'Flip Flops': 'вьетнамки',
  'Sandals': 'сандалии',
  'Dresses': 'платье',
  'Tops': 'топ',
  'Tunics': 'туника',
  'Tunic': 'туника',
  'Kurtas': 'курта',
  'Salwar and Dupatta': 'салвар с дупаттой',
  'Dupatta': 'дупатта',
  'Kurta and Churidar': 'курта и чуридар',
  'Lehenga Choli': 'ленга-чоли',
  'Sarees': 'сари',
  'Dress': 'платье',
  'Jackets': 'куртка',
  'Waistcoat': 'жилет',
  'Blazers': 'пиджак',
  'Sweaters': 'свитер',
  'Sweatshirts': 'свитшот',
  'Suits': 'костюм',
  'Jeans and Trousers': 'брюки',
  'Skirts': 'юбка',
  'Leggings': 'легинсы',
  'Capris': 'капри',
  'Churidar': 'чуридар',
  'Palazzos': 'палаццо',
  'Track Shirts': 'спортивная майка',
  'Track Suits': 'спортивный костюм',
  'Belts': 'ремень',
  'Socks': 'носки',
  'Wallets': 'кошелёк',
  'Ties': 'галстук',
  'Innerwear': 'нижнее бельё',
  'Briefs': 'боксеры',
  'Boxers': 'боксеры',
  'Night Suits': 'пижама',
  'Rain Jacket': 'дождевик',
  'Raincoat': 'плащ',
  'Shrug': 'шраг',
  'Stockings': 'чулки',
  'Sports Sandals': 'спортивные сандалии',
  'Formal Shoes': 'туфли',
  'Boots': 'ботинки',
};

const Map<String, String> _masterRu = {
  'Apparel': 'одежда',
  'Footwear': 'обувь',
  'Accessories': 'аксессуары',
  'Personal Care': 'уход',
};

const Map<String, String> _subRu = {
  'Topwear': 'верх',
  'Bottomwear': 'низ',
  'Outerwear': 'верхняя одежда',
  'Innerwear': 'нижнее бельё',
  'Scarves': 'шарфы',
  'Jewellery': 'украшения',
  'Bags': 'сумки',
  'Watches': 'часы',
};

const Map<String, String> _displayCatRu = {
  'Casual Wear': 'повседневная одежда',
  'Formal Wear': 'деловая одежда',
  'Sports Wear': 'спортивная одежда',
  'Ethnic Wear': 'этнический стиль',
  'Winterwear': 'зимняя одежда',
  'Indian Wear': 'индийская одежда',
  'Western Wear': 'western',
  'Fusion Wear': 'фьюжн',
  'Sale': 'распродажа',
  'Sale and Clearance': 'распродажа',
  'Loungewear': 'домашняя одежда',
  'Nightwear': 'ночная одежда',
  'Innerwear': 'нижнее бельё',
  'Watches': 'часы',
  'Sunglasses': 'очки',
};

const Map<String, String> _genderRu = {
  'Men': 'мужское',
  'Women': 'женское',
  'Unisex': 'унисекс',
  'Boys': 'для мальчиков',
  'Girls': 'для девочек',
};

/// Слова из названий товаров EN → RU (фрагменты имён Myntra).
const Map<String, String> _titleWordRu = {
  'Men': '',
  'Women': '',
  'Unisex': 'унисекс',
  'Striped': 'в полоску',
  'Printed': 'с принтом',
  'Solid': 'однотонный',
  'Tracksuit': 'спортивный костюм',
  'Track': 'спортивный',
  'Shirt': 'рубашка',
  'Shirts': 'рубашка',
  'Trousers': 'брюки',
  'Trouser': 'брюки',
  'Jacket': 'куртка',
  'Skirt': 'юбка',
  'Top': 'топ',
  'Tunic': 'туника',
  'Tunics': 'туника',
  'Dress': 'платье',
  'Jeans': 'джинсы',
  'Shorts': 'шорты',
  'Waistcoat': 'жилет',
  'Lehenga': 'ленга',
  'Choli': 'чоли',
  'Kurta': 'курта',
  'Bridal': 'свадебная',
  'Collection': 'коллекция',
  'Semiformal': 'полуформальный',
  'Formal': 'формальный',
  'Layered': 'многослойная',
  'Washed': 'варёная',
  'Length': '',
  'Legging': 'легинсы',
  'Capri': 'капри',
  'Blue': 'синий',
  'Black': 'чёрный',
  'White': 'белый',
  'Green': 'зелёный',
  'Red': 'красный',
  'Pink': 'розовый',
  'Navy': 'тёмно-синий',
  'Grey': 'серый',
  'Gray': 'серый',
  'Brown': 'коричневый',
  'Gold': 'золотая',
  'Teal': 'бирюзовый',
  'and': 'и',
  '&': 'и',
};

String _normKey(String s) =>
    s.trim().replaceAll(RegExp(r'\s+'), ' ');

String fashionSeasonRu(String? raw) {
  if (raw == null || raw.isEmpty) return '';
  final k = _normKey(raw);
  if (_seasonRu.containsKey(k)) return _seasonRu[k]!;
  for (final e in _seasonRu.entries) {
    if (k.toLowerCase() == e.key.toLowerCase()) return e.value;
  }
  return k.toLowerCase();
}

/// Учитывает составные названия назначения.
String fashionUsageRuSmart(String? raw) {
  if (raw == null || raw.isEmpty) return '';
  final k = _normKey(raw);
  if (_usageRu.containsKey(k)) return _usageRu[k]!;
  for (final e in _usageRu.entries) {
    if (k.toLowerCase() == e.key.toLowerCase()) return e.value;
  }
  return k.toLowerCase();
}

String fashionColorRu(String? raw) {
  if (raw == null || raw.isEmpty) return '';
  final k = _normKey(raw);
  if (_colorRu.containsKey(k)) return _colorRu[k]!;
  for (final e in _colorRu.entries) {
    if (k.toLowerCase() == e.key.toLowerCase()) return e.value;
  }
  return k.toLowerCase();
}

String fashionFashionRu(String? raw) {
  if (raw == null || raw.isEmpty) return '';
  final k = _normKey(raw);
  return _fashionRu[k] ?? k.toLowerCase();
}

String fashionArticleRu(String? raw) {
  if (raw == null || raw.isEmpty) return '';
  final k = _normKey(raw);
  if (_articleRu.containsKey(k)) return _articleRu[k]!;
  for (final e in _articleRu.entries) {
    if (k.toLowerCase() == e.key.toLowerCase()) return e.value;
  }
  return k.toLowerCase();
}

String fashionMasterRu(String? raw) {
  if (raw == null || raw.isEmpty) return '';
  final k = _normKey(raw);
  return _masterRu[k] ?? k.toLowerCase();
}

String fashionSubRu(String? raw) {
  if (raw == null || raw.isEmpty) return '';
  final k = _normKey(raw);
  return _subRu[k] ?? k.toLowerCase();
}

String fashionDisplayCategoryRu(String raw) {
  final k = _normKey(raw);
  if (_displayCatRu.containsKey(k)) return _displayCatRu[k]!;
  for (final e in _displayCatRu.entries) {
    if (k.toLowerCase() == e.key.toLowerCase()) return e.value;
  }
  return k.toLowerCase();
}

/// Несколько категорий через запятую → русские подписи.
String fashionDisplayCategoriesLineRu(String? raw) {
  if (raw == null || raw.trim().isEmpty) return '';
  final parts = raw.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty);
  return parts.map(fashionDisplayCategoryRu).join(', ');
}

String fashionGenderRu(String? raw) {
  if (raw == null || raw.isEmpty) return '';
  final k = _normKey(raw);
  return _genderRu[k] ?? '';
}

/// Заголовок карточки: тип вещи, цвет, пол, бренд — по-русски где возможно.
String fashionCardTitleRu(Map<String, dynamic> data) {
  final articleMap = data['articleType'];
  final articleEn =
      articleMap is Map ? articleMap['typeName'] as String? : null;
  final article = fashionArticleRu(articleEn);

  final color = fashionColorRu(data['baseColour'] as String?);
  final gender = fashionGenderRu(data['gender'] as String?);
  final brand = (data['brandName'] as String?)?.trim() ?? '';

  final parts = <String>[];
  if (article.isNotEmpty) {
    parts.add(_capitalizeRu(article));
  }
  if (color.isNotEmpty) {
    parts.add(color);
  }
  if (gender.isNotEmpty) {
    parts.add(gender);
  }
  if (brand.isNotEmpty) {
    parts.add(brand);
  }
  if (parts.isNotEmpty) {
    return parts.join(' · ');
  }

  final name = data['productDisplayName'] as String?;
  if (name != null && name.trim().isNotEmpty) {
    return fashionTranslateProductName(name);
  }
  return 'Вещь';
}

String _capitalizeRu(String s) {
  if (s.isEmpty) return s;
  return s[0].toUpperCase() + s.substring(1);
}

/// Переводит типичное английское название товара по словам (fallback).
String fashionTranslateProductName(String english) {
  final re = RegExp(r"[\w'-]+|[&]");
  final pieces = <String>[];
  for (final m in re.allMatches(english)) {
    final key = m.group(0)!;
    String? ru;
    if (_titleWordRu.containsKey(key)) {
      ru = _titleWordRu[key]!;
    } else {
      for (final e in _titleWordRu.entries) {
        if (e.key.toLowerCase() == key.toLowerCase()) {
          ru = e.value;
          break;
        }
      }
    }
    if (ru != null && ru.isNotEmpty) {
      pieces.add(ru);
    } else if (RegExp(r'^[A-Z][a-z]+$').hasMatch(key) && key.length > 2) {
      pieces.add(key);
    } else if (key != '&') {
      pieces.add(key.toLowerCase());
    } else {
      pieces.add('и');
    }
  }
  var out = pieces.join(' ').trim();
  out = out.replaceAll(RegExp(r'\s+'), ' ');
  if (out.isEmpty) return english;
  return _capitalizeRu(out);
}

/// Теги для статистики вкуса и AI (русские подписи).
List<String> fashionTagsRu(Map<String, dynamic> data) {
  final tags = <String>{};

  void add(String prefix, String value) {
    final v = value.trim();
    if (v.isEmpty) return;
    tags.add('$prefix:$v');
  }

  final s = fashionSeasonRu(data['season'] as String?);
  if (s.isNotEmpty) add('сезон', s);

  final u = fashionUsageRuSmart(data['usage'] as String?);
  if (u.isNotEmpty) add('назначение', u);

  final col = fashionColorRu(data['baseColour'] as String?);
  if (col.isNotEmpty) add('цвет', col);

  final f = fashionFashionRu(data['fashionType'] as String?);
  if (f.isNotEmpty) add('направление', f);

  final master = data['masterCategory'];
  if (master is Map) {
    final m = fashionMasterRu(master['typeName'] as String?);
    if (m.isNotEmpty) add('раздел', m);
  }

  final sub = data['subCategory'];
  if (sub is Map) {
    final sb = fashionSubRu(sub['typeName'] as String?);
    if (sb.isNotEmpty) add('группа', sb);
  }

  final article = data['articleType'];
  if (article is Map) {
    final a = fashionArticleRu(article['typeName'] as String?);
    if (a.isNotEmpty) add('тип', a);
  }

  final dc = data['displayCategories'] as String?;
  if (dc != null && dc.trim().isNotEmpty) {
    for (final p in dc.split(',')) {
      final t = fashionDisplayCategoryRu(p.trim());
      if (t.isNotEmpty) add('витрина', t);
    }
  }

  final brand = data['brandName'] as String?;
  if (brand != null && brand.trim().isNotEmpty) {
    add('бренд', brand.trim().toLowerCase());
  }

  return tags.toList();
}

/// Подзаголовок: категории, сезон, назначение.
String fashionCardSubtitleRu(Map<String, dynamic> data) {
  final bits = <String>[];
  final dc = data['displayCategories'] as String?;
  if (dc != null && dc.trim().isNotEmpty) {
    bits.add(fashionDisplayCategoriesLineRu(dc));
  }
  final season = fashionSeasonRu(data['season'] as String?);
  if (season.isNotEmpty) bits.add('сезон: $season');
  final usage = fashionUsageRuSmart(data['usage'] as String?);
  if (usage.isNotEmpty) bits.add('назначение: $usage');
  final sub = data['subCategory'];
  if (sub is Map && sub['typeName'] != null) {
    final sr = fashionSubRu(sub['typeName'] as String?);
    if (sr.isNotEmpty) bits.add('категория: $sr');
  }
  return bits.take(4).join(' · ');
}
