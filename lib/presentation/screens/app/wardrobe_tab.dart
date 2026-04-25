import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image/image.dart' as img;

import '../../../data/gemini_capsule_service.dart';
import '../../../data/wardrobe_bg_remover.dart';
import '../../../data/wardrobe_repository.dart';
import '../../../data/zveno_wardrobe_classifier_service.dart';
import '../../../models/wardrobe_item.dart';
import '../../theme/krowe_theme.dart';
import '../../widgets/krowe_chip_row.dart';
import '../../widgets/krowe_safe_image.dart';
import '../../widgets/krowe_text_field.dart';

const _kCategories = [
  'Верх',
  'Низ',
  'Обувь',
  'Аксессуары',
  'Верхняя одежда',
  'Другое',
];

const _kColors = [
  'Белый',
  'Чёрный',
  'Синий',
  'Серый',
  'Бежевый',
  'Красный',
  'Зелёный',
  'Другое',
];

const _kSeasons = ['Весна', 'Лето', 'Осень', 'Зима', 'Всесезон'];

class WardrobeTab extends StatefulWidget {
  const WardrobeTab({super.key});

  @override
  State<WardrobeTab> createState() => _WardrobeTabState();
}

class _WardrobeTabState extends State<WardrobeTab> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  WardrobeRepository? _repo(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;
    return WardrobeRepository(uid);
  }

  Future<void> _openBatchAddPro(WardrobeRepository repo) async {
    final rootContext = context;
    if (GeminiCapsuleService.zvenoApiKey.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Нужен ключ Zveno в ai_api_keys.txt для классификации фото',
          ),
        ),
      );
      return;
    }

    final picker = ImagePicker();
    final files = await picker.pickMultiImage(
      maxWidth: 2048,
      maxHeight: 2048,
      imageQuality: 90,
    );
    if (files.isEmpty) return;

    final total = files.length;
    final progress = ValueNotifier<int>(0);
    final classifier = ZvenoWardrobeClassifierService();

    if (!mounted) return;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return ValueListenableBuilder<int>(
          valueListenable: progress,
          builder: (context, value, _) {
            return AlertDialog(
              backgroundColor: const Color(0xFF2F2E3A),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: const BorderSide(color: Color(0x55FFFFFF)),
              ),
              title: Text(
                'Импорт вещей',
                style: TextStyle(
                  color: Colors.white,
                  fontFamily: KroweTheme.fontGotham,
                  fontWeight: FontWeight.w700,
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(color: Colors.white),
                  const SizedBox(height: 16),
                  Text(
                    '$value из $total',
                    style: const TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Маска фона и ИИ для каждого фото…',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white54, fontSize: 13),
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    var ok = 0;
    var failed = 0;

    for (var i = 0; i < files.length; i++) {
      try {
        final raw = await files[i].readAsBytes();
        var decoded = img.decodeImage(raw);
        if (decoded == null) {
          failed++;
          progress.value = i + 1;
          continue;
        }
        decoded = img.bakeOrientation(decoded);
        var rgba = decoded.convert(numChannels: 4);
        rgba = await WardrobeBgRemover.remove(rgba);
        // PNG сохраняет альфу; JPEG превращает прозрачность в белый фон.
        final outBytes = Uint8List.fromList(img.encodePng(rgba, level: 6));
        final labels = await classifier.classify(outBytes);
        final url = await repo.uploadItemImagePngBytes(outBytes);
        await repo.addItem(
          name: labels.name,
          category: labels.category,
          color: labels.color,
          season: labels.season,
          imageUrl: url,
        );
        ok++;
      } catch (_) {
        failed++;
      }
      progress.value = i + 1;
    }

    if (!mounted) return;
    Navigator.of(context, rootNavigator: true).pop();

    if (!rootContext.mounted) return;
    ScaffoldMessenger.of(rootContext).showSnackBar(
      SnackBar(
        content: Text(
          failed == 0
              ? 'Добавлено вещей: $ok'
              : 'Готово: $ok успешно, $failed с ошибкой',
        ),
      ),
    );
  }

  Future<void> _openAddSheet() async {
    final rootContext = context;
    final repo = _repo(context);
    if (repo == null) return;

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder:
          (ctx) => Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(ctx).viewInsets.bottom,
            ),
            child: _AddWardrobeItemSheet(repo: repo, initialItem: null),
          ),
    );

    if (saved == true && rootContext.mounted) {
      ScaffoldMessenger.of(rootContext).showSnackBar(
        const SnackBar(content: Text('Вещь добавлена в гардероб')),
      );
    }
  }

  Future<void> _openEditSheet(WardrobeItem item) async {
    final rootContext = context;
    final repo = _repo(context);
    if (repo == null) return;

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder:
          (ctx) => Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(ctx).viewInsets.bottom,
            ),
            child: _AddWardrobeItemSheet(repo: repo, initialItem: item),
          ),
    );

    if (saved == true && rootContext.mounted) {
      ScaffoldMessenger.of(
        rootContext,
      ).showSnackBar(const SnackBar(content: Text('Вещь обновлена')));
    }
  }

  void _openItemDetails(WardrobeItem item, WardrobeRepository repo) {
    final rootContext = context;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder:
          (ctx) => Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF2F2E3A), Color(0xFF211F1F)],
              ),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(26),
              ),
              border: Border.all(color: const Color(0x55FFFFFF)),
            ),
            padding: const EdgeInsets.all(20),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (item.imageUrl != null && item.imageUrl!.isNotEmpty) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: AspectRatio(
                        aspectRatio: 4 / 3,
                        child: KroweSafeImage(
                          url: item.imageUrl!,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  Text(
                    item.name,
                    style: TextStyle(
                      color: Colors.white,
                      fontFamily: KroweTheme.fontGotham,
                      fontWeight: FontWeight.w700,
                      fontSize: 20,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${_displayCategory(item)} · ${_displayColor(item)} · ${item.season}',
                    style: const TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: () async {
                      if (ctx.mounted) Navigator.of(ctx).pop();
                      await _openEditSheet(item);
                    },
                    icon: const Icon(Icons.edit, color: Colors.white),
                    label: const Text(
                      'Редактировать',
                      style: TextStyle(color: Colors.white),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Color(0x55FFFFFF)),
                    ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () async {
                      await repo.deleteItem(item.id);
                      if (ctx.mounted) Navigator.of(ctx).pop();
                      if (!rootContext.mounted) return;
                      ScaffoldMessenger.of(rootContext).showSnackBar(
                        const SnackBar(content: Text('Вещь удалена')),
                      );
                    },
                    icon: const Icon(
                      Icons.delete_outline,
                      color: Color(0xFFFFB4B4),
                    ),
                    label: const Text(
                      'Удалить',
                      style: TextStyle(color: Color(0xFFFFB4B4)),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Color(0x55FFFFFF)),
                    ),
                  ),
                ],
              ),
            ),
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final repo = _repo(context);
    final q = _searchController.text.trim().toLowerCase();

    return Container(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(-0.8, -0.8),
          radius: 1.0,
          colors: [Color(0xFF9B9CF4), Color(0xFF211F1F)],
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    'Гардероб',
                    style: TextStyle(
                      color: Colors.white,
                      fontFamily: KroweTheme.fontGotham,
                      fontWeight: FontWeight.w700,
                      fontSize: 42,
                    ),
                  ),
                  const Spacer(),
                  if (repo != null &&
                      FirebaseAuth.instance.currentUser?.uid != null)
                    StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                      stream:
                          FirebaseFirestore.instance
                              .collection('profiles')
                              .doc(FirebaseAuth.instance.currentUser!.uid)
                              .snapshots(),
                      builder: (context, profSnap) {
                        final isPro =
                            profSnap.data?.data()?['isPremium'] == true;
                        if (!isPro) return const SizedBox.shrink();
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: Tooltip(
                            message:
                                'Несколько фото (Pro): маска фона и ИИ для каждой вещи',
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                customBorder: const CircleBorder(),
                                onTap: () => _openBatchAddPro(repo),
                                child: Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: const Color(0x88FFFFFF),
                                      width: 1.6,
                                    ),
                                  ),
                                  child: Icon(
                                    Icons.photo_library_outlined,
                                    color: KroweTheme.krowePrimaryText,
                                    size: 22,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: _openAddSheet,
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: const Color(0x88FFFFFF),
                            width: 1.6,
                          ),
                        ),
                        child: const Icon(Icons.add, color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0x30FFFFFF),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0x44FFFFFF)),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x14000000),
                      blurRadius: 12,
                      offset: Offset(0, 6),
                    ),
                  ],
                ),
                child: TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(color: Colors.white),
                  cursorColor: Colors.white,
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    hintText: 'Поиск по названию, категории…',
                    hintStyle: TextStyle(color: Colors.white54),
                    prefixIcon: Icon(Icons.search, color: Colors.white70),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 10,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Категория · Цвет · Сезон',
                style: TextStyle(color: Colors.white70, fontSize: 13),
              ),
              const SizedBox(height: 12),
              Expanded(
                child:
                    repo == null
                        ? const Center(
                          child: Text(
                            'Войдите в аккаунт',
                            style: TextStyle(color: Colors.white70),
                          ),
                        )
                        : StreamBuilder<List<WardrobeItem>>(
                          stream: repo.watchItems(),
                          builder: (context, snapshot) {
                            if (snapshot.hasError) {
                              return Center(
                                child: Text(
                                  'Ошибка загрузки: ${snapshot.error}',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(color: Colors.white70),
                                ),
                              );
                            }
                            if (!snapshot.hasData) {
                              return const Center(
                                child: CircularProgressIndicator(),
                              );
                            }
                            var items = snapshot.data!;
                            if (q.isNotEmpty) {
                              items =
                                  items
                                      .where(
                                        (e) =>
                                            e.name.toLowerCase().contains(q) ||
                                            e.category.toLowerCase().contains(
                                              q,
                                            ) ||
                                            e.color.toLowerCase().contains(q) ||
                                            e.season.toLowerCase().contains(q),
                                      )
                                      .toList();
                            }
                            if (items.isEmpty) {
                              return Center(
                                child: Text(
                                  q.isEmpty
                                      ? 'Добавьте первую вещь — кнопка «+»'
                                      : 'Ничего не найдено',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 16,
                                  ),
                                ),
                              );
                            }
                            return GridView.builder(
                              itemCount: items.length,
                              physics: const BouncingScrollPhysics(),
                              gridDelegate:
                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 2,
                                    crossAxisSpacing: 12,
                                    mainAxisSpacing: 12,
                                    childAspectRatio: 0.88,
                                  ),
                              itemBuilder: (context, index) {
                                final item = items[index];
                                final left = index.isEven;
                                return GestureDetector(
                                  onTap: () => _openItemDetails(item, repo),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(22),
                                      gradient: LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors:
                                            left
                                                ? const [
                                                  Color(0xFF9B9CF4),
                                                  Color(0xFF2A2929),
                                                ]
                                                : const [
                                                  Color(0xFFB8B9FF),
                                                  Color(0xFF2F2E2E),
                                                ],
                                      ),
                                      border: Border.all(
                                        color: const Color(0x88FFFFFF),
                                        width: 2,
                                      ),
                                      boxShadow: const [
                                        BoxShadow(
                                          color: Color(0x22000000),
                                          blurRadius: 18,
                                          offset: Offset(0, 10),
                                        ),
                                      ],
                                    ),
                                    clipBehavior: Clip.antiAlias,
                                    child: Stack(
                                      fit: StackFit.expand,
                                      children: [
                                        if (item.imageUrl != null &&
                                            item.imageUrl!.isNotEmpty)
                                          Positioned.fill(
                                            child: KroweSafeImage(
                                              url: item.imageUrl!,
                                              fit: BoxFit.cover,
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                            ),
                                          )
                                        else
                                          Center(
                                            child: Icon(
                                              _iconForCategory(item.category),
                                              size: 64,
                                              color: Colors.white70,
                                            ),
                                          ),
                                        Positioned.fill(
                                          child: DecoratedBox(
                                            decoration: BoxDecoration(
                                              gradient: LinearGradient(
                                                begin: Alignment.topCenter,
                                                end: Alignment.bottomCenter,
                                                colors: [
                                                  Colors.black.withValues(
                                                    alpha: 0.15,
                                                  ),
                                                  Colors.black.withValues(
                                                    alpha: 0.55,
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                        Positioned(
                                          left: 12,
                                          right: 12,
                                          bottom: 12,
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                item.name,
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  color: Colors.white,
                                                  fontFamily:
                                                      KroweTheme.fontGotham,
                                                  fontWeight: FontWeight.w700,
                                                  fontSize: 14,
                                                  shadows: const [
                                                    Shadow(
                                                      color: Colors.black45,
                                                      blurRadius: 6,
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                '${_displayCategory(item)} · ${_displayColor(item)}',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  color: Colors.white70,
                                                  fontSize: 11,
                                                ),
                                              ),
                                              Text(
                                                item.season,
                                                style: const TextStyle(
                                                  color: Colors.white60,
                                                  fontSize: 11,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            );
                          },
                        ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static IconData _iconForCategory(String c) {
    switch (c) {
      case 'Обувь':
        return Icons.hiking;
      case 'Аксессуары':
        return Icons.watch_later_outlined;
      case 'Верхняя одежда':
        return Icons.ac_unit;
      case 'Низ':
        return Icons.straighten;
      default:
        return Icons.checkroom;
    }
  }

  static String _displayCategory(WardrobeItem item) {
    if (item.category == 'Другое' &&
        item.customCategory != null &&
        item.customCategory!.isNotEmpty) {
      return item.customCategory!;
    }
    return item.category;
  }

  static String _displayColor(WardrobeItem item) {
    if (item.color == 'Другое' &&
        item.customColor != null &&
        item.customColor!.isNotEmpty) {
      return item.customColor!;
    }
    return item.color;
  }
}

Widget _sheetLabel(String text) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      style: const TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w600,
        fontSize: 14,
      ),
    ),
  );
}

class _AddWardrobeItemSheet extends StatefulWidget {
  const _AddWardrobeItemSheet({required this.repo, required this.initialItem});

  final WardrobeRepository repo;
  final WardrobeItem? initialItem;

  @override
  State<_AddWardrobeItemSheet> createState() => _AddWardrobeItemSheetState();
}

class _AddWardrobeItemSheetState extends State<_AddWardrobeItemSheet> {
  final _nameCtrl = TextEditingController();
  final _customCategoryCtrl = TextEditingController();
  final _customColorCtrl = TextEditingController();
  String _category = _kCategories.first;
  String _color = _kColors.first;
  String _season = _kSeasons.first;

  Uint8List? _previewBytes;
  bool _uploading = false;
  bool _imageChanged = false;
  String? _existingImageUrl;
  String? _saveError;

  bool get _isEdit => widget.initialItem != null;

  @override
  void initState() {
    super.initState();
    final item = widget.initialItem;
    if (item != null) {
      _nameCtrl.text = item.name;
      _category = item.category.isNotEmpty ? item.category : _kCategories.first;
      _color = item.color.isNotEmpty ? item.color : _kColors.first;
      _season = item.season.isNotEmpty ? item.season : _kSeasons.first;
      _customCategoryCtrl.text = item.customCategory ?? '';
      _customColorCtrl.text = item.customColor ?? '';
      _existingImageUrl = item.imageUrl;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _customCategoryCtrl.dispose();
    _customColorCtrl.dispose();
    super.dispose();
  }

  Future<void> _pick(ImageSource source) async {
    final picker = ImagePicker();
    final x = await picker.pickImage(
      source: source,
      maxWidth: 2048,
      maxHeight: 2048,
      imageQuality: 90,
    );
    if (x == null) return;
    final bytes = await x.readAsBytes();
    final edited = await _openPhotoEditor(bytes);
    if (edited == null) return;
    setState(() {
      _previewBytes = edited;
      _imageChanged = true;
    });
  }

  Future<Uint8List?> _openPhotoEditor(Uint8List bytes) {
    return showModalBottomSheet<Uint8List>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _PhotoEditorSheet(initialBytes: bytes),
    );
  }

  void _showImageSourceSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder:
          (c) => Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF2F2E3A), Color(0xFF211F1F)],
              ),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(22),
              ),
              border: Border.all(color: const Color(0x55FFFFFF)),
            ),
            child: SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ListTile(
                    leading: const Icon(
                      Icons.photo_camera,
                      color: Colors.white,
                    ),
                    title: const Text(
                      'Снять фото',
                      style: TextStyle(color: Colors.white),
                    ),
                    onTap: () async {
                      Navigator.of(c).pop();
                      await _pick(ImageSource.camera);
                    },
                  ),
                  ListTile(
                    leading: const Icon(
                      Icons.photo_library,
                      color: Colors.white,
                    ),
                    title: const Text(
                      'Из галереи',
                      style: TextStyle(color: Colors.white),
                    ),
                    onTap: () async {
                      Navigator.of(c).pop();
                      await _pick(ImageSource.gallery);
                    },
                  ),
                  if (_previewBytes != null || _existingImageUrl != null)
                    ListTile(
                      leading: const Icon(
                        Icons.delete_outline,
                        color: Color(0xFFFFB4B4),
                      ),
                      title: const Text(
                        'Убрать фото',
                        style: TextStyle(color: Color(0xFFFFB4B4)),
                      ),
                      onTap: () {
                        Navigator.of(c).pop();
                        setState(() {
                          _previewBytes = null;
                          _existingImageUrl = null;
                          _imageChanged = true;
                        });
                      },
                    ),
                ],
              ),
            ),
          ),
    );
  }

  Future<void> _save() async {
    setState(() {
      _uploading = true;
      _saveError = null;
    });
    try {
      String? imageUrl = _existingImageUrl;

      if (_previewBytes != null && _previewBytes!.isNotEmpty) {
        imageUrl = await widget.repo.uploadItemImageBytes(_previewBytes!);
      } else if (_imageChanged) {
        imageUrl = null;
      }

      final customCategory =
          _category == 'Другое' ? _customCategoryCtrl.text.trim() : null;
      final customColor =
          _color == 'Другое' ? _customColorCtrl.text.trim() : null;

      if (_isEdit) {
        await widget.repo.updateItem(
          id: widget.initialItem!.id,
          name: _nameCtrl.text,
          category: _category,
          color: _color,
          season: _season,
          imageUrl: imageUrl,
          customCategory: customCategory,
          customColor: customColor,
        );
      } else {
        await widget.repo.addItem(
          name: _nameCtrl.text,
          category: _category,
          color: _color,
          season: _season,
          imageUrl: imageUrl,
          customCategory: customCategory,
          customColor: customColor,
        );
      }

      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        String msg;
        if (e is TimeoutException) {
          msg =
              'Таймаут загрузки фото. Попробуйте другое фото или обрежьте/сожмите изображение.';
        } else {
          msg = 'Не удалось сохранить: $e';
        }
        setState(() => _saveError = msg);
        final messenger = ScaffoldMessenger.maybeOf(context);
        messenger?.showSnackBar(SnackBar(content: Text(msg)));
      }
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasRemoteImage = _existingImageUrl != null && _previewBytes == null;
    final title = _isEdit ? 'Редактирование вещи' : 'Новая вещь';

    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2F2E3A), Color(0xFF211F1F)],
        ),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        border: Border.all(color: const Color(0x55FFFFFF)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: TextStyle(
                color: Colors.white,
                fontFamily: KroweTheme.fontGotham,
                fontWeight: FontWeight.w700,
                fontSize: 22,
              ),
            ),
            const SizedBox(height: 14),
            GestureDetector(
              onTap: _uploading ? null : _showImageSourceSheet,
              child: Container(
                height: 170,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  color: const Color(0x33FFFFFF),
                  border: Border.all(color: const Color(0x55FFFFFF)),
                ),
                clipBehavior: Clip.antiAlias,
                child:
                    _previewBytes != null
                        ? Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.memory(_previewBytes!, fit: BoxFit.cover),
                            Positioned(
                              right: 8,
                              top: 8,
                              child: Material(
                                color: Colors.black45,
                                borderRadius: BorderRadius.circular(20),
                                child: IconButton(
                                  icon: const Icon(
                                    Icons.edit_outlined,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                  onPressed:
                                      _uploading
                                          ? null
                                          : () async {
                                            final edited =
                                                await _openPhotoEditor(
                                                  _previewBytes!,
                                                );
                                            if (edited == null) return;
                                            setState(() {
                                              _previewBytes = edited;
                                              _imageChanged = true;
                                            });
                                          },
                                ),
                              ),
                            ),
                          ],
                        )
                        : hasRemoteImage
                        ? Stack(
                          fit: StackFit.expand,
                          children: [
                            KroweSafeImage(
                              url: _existingImageUrl!,
                              fit: BoxFit.cover,
                            ),
                            Positioned(
                              right: 8,
                              top: 8,
                              child: Material(
                                color: Colors.black45,
                                borderRadius: BorderRadius.circular(20),
                                child: IconButton(
                                  icon: const Icon(
                                    Icons.photo_camera_back_outlined,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                  onPressed:
                                      _uploading ? null : _showImageSourceSheet,
                                ),
                              ),
                            ),
                          ],
                        )
                        : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            Icon(
                              Icons.add_a_photo_outlined,
                              color: Colors.white70,
                              size: 40,
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Фото вещи',
                              style: TextStyle(
                                color: Colors.white70,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Камера или галерея',
                              style: TextStyle(
                                color: Colors.white54,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
              ),
            ),
            const SizedBox(height: 14),
            KroweTextField(
              controller: _nameCtrl,
              label: 'Название',
              hintText: 'Например, белая рубашка',
              textColor: Colors.white,
              hintColor: Colors.white54,
              fillColor: const Color(0x33FFFFFF),
              labelColor: Colors.white,
            ),
            const SizedBox(height: 12),
            _sheetLabel('Категория'),
            KroweChipRow(
              values: _kCategories,
              selected: _category,
              onSelect: (v) => setState(() => _category = v),
            ),
            if (_category == 'Другое') ...[
              const SizedBox(height: 10),
              KroweTextField(
                controller: _customCategoryCtrl,
                label: 'Своя категория',
                hintText: 'Например, Украшения',
                textColor: Colors.white,
                hintColor: Colors.white54,
                fillColor: const Color(0x33FFFFFF),
                labelColor: Colors.white,
              ),
            ],
            const SizedBox(height: 12),
            _sheetLabel('Цвет'),
            KroweChipRow(
              values: _kColors,
              selected: _color,
              onSelect: (v) => setState(() => _color = v),
            ),
            if (_color == 'Другое') ...[
              const SizedBox(height: 10),
              KroweTextField(
                controller: _customColorCtrl,
                label: 'Свой цвет',
                hintText: 'Например, Ментоловый',
                textColor: Colors.white,
                hintColor: Colors.white54,
                fillColor: const Color(0x33FFFFFF),
                labelColor: Colors.white,
              ),
            ],
            const SizedBox(height: 12),
            _sheetLabel('Сезон'),
            KroweChipRow(
              values: _kSeasons,
              selected: _season,
              onSelect: (v) => setState(() => _season = v),
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 52,
              child: ElevatedButton(
                onPressed: _uploading ? null : _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: KroweTheme.kroweButtonBg,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15.8),
                  ),
                ),
                child:
                    _uploading
                        ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                        : Text(
                          _isEdit ? 'Сохранить изменения' : 'Сохранить',
                          style: TextStyle(
                            color: KroweTheme.krowePrimaryText,
                            fontFamily: KroweTheme.fontInder,
                            fontWeight: FontWeight.w700,
                            fontSize: 17,
                          ),
                        ),
              ),
            ),
            if (_saveError != null) ...[
              const SizedBox(height: 10),
              Text(
                _saveError!,
                style: const TextStyle(
                  color: Color(0xFFFFB4B4),
                  fontSize: 13,
                  height: 1.25,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PhotoEditorSheet extends StatefulWidget {
  const _PhotoEditorSheet({required this.initialBytes});

  final Uint8List initialBytes;

  @override
  State<_PhotoEditorSheet> createState() => _PhotoEditorSheetState();
}

class _PhotoEditorSheetState extends State<_PhotoEditorSheet> {
  late img.Image _image;
  bool _manualErase = false;
  bool _working = false;

  /// Кэш PNG только после изменений — не пересчитывать в [build] (иначе мигание и лаги).
  Uint8List? _displayBytes;

  void _syncDisplayBytes() {
    _displayBytes = Uint8List.fromList(img.encodePng(_image));
  }

  @override
  void initState() {
    super.initState();
    final decoded = img.decodeImage(widget.initialBytes);
    var base = decoded ?? img.Image(width: 1, height: 1);
    base = img.bakeOrientation(base);
    _image = base.convert(numChannels: 4);
    _syncDisplayBytes();
  }

  Future<void> _autoRemoveBackground() async {
    setState(() => _working = true);
    try {
      _image = await WardrobeBgRemover.remove(_image);
      _syncDisplayBytes();
      if (mounted) setState(() {});
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  /// Нормализованные координаты центра касания в пикселях изображения (BoxFit.contain).
  (double, double)? _imagePixelFromLocal(Offset local, Size box) {
    final iw = _image.width;
    final ih = _image.height;
    if (iw <= 1 || ih <= 1) return null;
    final scale = math.min(box.width / iw, box.height / ih);
    final dw = iw * scale;
    final dh = ih * scale;
    final left = (box.width - dw) * 0.5;
    final top = (box.height - dh) * 0.5;
    final lx = local.dx;
    final ly = local.dy;
    if (lx < left || lx > left + dw || ly < top || ly > top + dh) {
      return null;
    }
    final u = (lx - left) / dw;
    final v = (ly - top) / dh;
    final cx = u * (iw - 1);
    final cy = v * (ih - 1);
    return (cx, cy);
  }

  void _eraseAt(Offset local, Size boxSize) {
    final center = _imagePixelFromLocal(local, boxSize);
    if (center == null) return;
    final cx = center.$1;
    final cy = center.$2;
    const radius = 20.0;
    final r2 = radius * radius;
    final x0 = (cx - radius - 1).floor();
    final x1 = (cx + radius + 1).ceil();
    final y0 = (cy - radius - 1).floor();
    final y1 = (cy + radius + 1).ceil();
    for (var yy = y0; yy <= y1; yy++) {
      for (var xx = x0; xx <= x1; xx++) {
        if (xx < 0 || yy < 0 || xx >= _image.width || yy >= _image.height) {
          continue;
        }
        final dx = xx + 0.5 - cx;
        final dy = yy + 0.5 - cy;
        final d2 = dx * dx + dy * dy;
        if (d2 > r2) continue;
        final c = _image.getPixel(xx, yy);
        _image.setPixelRgba(xx, yy, c.r.toInt(), c.g.toInt(), c.b.toInt(), 0);
      }
    }
  }

  void _refreshPreview() {
    _syncDisplayBytes();
    if (mounted) setState(() {});
  }

  ({int left, int top, int right, int bottom})? _alphaBounds(img.Image source) {
    var minX = source.width;
    var minY = source.height;
    var maxX = -1;
    var maxY = -1;
    for (var y = 0; y < source.height; y++) {
      for (var x = 0; x < source.width; x++) {
        if (source.getPixel(x, y).a.toInt() <= 0) continue;
        if (x < minX) minX = x;
        if (y < minY) minY = y;
        if (x > maxX) maxX = x;
        if (y > maxY) maxY = y;
      }
    }
    if (maxX < 0 || maxY < 0) return null;
    return (left: minX, top: minY, right: maxX, bottom: maxY);
  }

  void _cropSquareByContent() {
    final bounds = _alphaBounds(_image);
    if (bounds == null) return;
    final contentW = bounds.right - bounds.left + 1;
    final contentH = bounds.bottom - bounds.top + 1;
    final square = math.max(contentW, contentH);
    if (square < 2) return;

    final cx = (bounds.left + bounds.right) / 2.0;
    final cy = (bounds.top + bounds.bottom) / 2.0;

    var left = (cx - square / 2).floor();
    var top = (cy - square / 2).floor();
    var right = left + square;
    var bottom = top + square;

    if (left < 0) {
      right -= left;
      left = 0;
    }
    if (top < 0) {
      bottom -= top;
      top = 0;
    }
    if (right > _image.width) {
      final shift = right - _image.width;
      left -= shift;
      right -= shift;
    }
    if (bottom > _image.height) {
      final shift = bottom - _image.height;
      top -= shift;
      bottom -= shift;
    }
    left = left.clamp(0, _image.width - 1);
    top = top.clamp(0, _image.height - 1);
    final cropW = (right - left).clamp(1, _image.width - left);
    final cropH = (bottom - top).clamp(1, _image.height - top);
    final side = math.min(cropW, cropH);
    _image = img.copyCrop(_image, x: left, y: top, width: side, height: side);
  }

  void _applyTransform(void Function() fn) {
    if (_working) return;
    setState(() => _working = true);
    try {
      fn();
      _image = _image.convert(numChannels: 4);
      _syncDisplayBytes();
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Widget _toolChip({
    required IconData icon,
    required String label,
    required VoidCallback? onPressed,
    String? tooltip,
  }) {
    final enabled = onPressed != null;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: Tooltip(
        message: tooltip ?? label,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0x55FFFFFF)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    icon,
                    color: enabled ? Colors.white : Colors.white38,
                    size: 18,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    label,
                    style: TextStyle(
                      color: enabled ? Colors.white : Colors.white38,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bytes = _displayBytes;
    if (bytes == null) {
      return const SizedBox.shrink();
    }
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2F2E3A), Color(0xFF211F1F)],
        ),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        border: Border.all(color: const Color(0x55FFFFFF)),
      ),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Text(
                  'Редактор фото',
                  style: TextStyle(
                    color: Colors.white,
                    fontFamily: KroweTheme.fontGotham,
                    fontWeight: FontWeight.w700,
                    fontSize: 18,
                  ),
                ),
                const Spacer(),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close, color: Colors.white),
                ),
              ],
            ),
            SizedBox(
              height: MediaQuery.of(context).size.height * 0.45,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final size = Size(
                    constraints.maxWidth,
                    constraints.maxHeight,
                  );
                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapDown:
                        _manualErase
                            ? (d) {
                              _eraseAt(d.localPosition, size);
                              _refreshPreview();
                            }
                            : null,
                    onPanStart:
                        _manualErase
                            ? (d) {
                              _eraseAt(d.localPosition, size);
                              _refreshPreview();
                            }
                            : null,
                    onPanUpdate:
                        _manualErase
                            ? (d) {
                              _eraseAt(d.localPosition, size);
                              _refreshPreview();
                            }
                            : null,
                    onPanEnd:
                        _manualErase
                            ? (_) {
                              _refreshPreview();
                            }
                            : null,
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0x18000000),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0x55FFFFFF)),
                      ),
                      clipBehavior: Clip.antiAlias,
                      alignment: Alignment.center,
                      child: Image.memory(
                        bytes,
                        fit: BoxFit.contain,
                        gaplessPlayback: true,
                        filterQuality: FilterQuality.medium,
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _working ? null : _autoRemoveBackground,
                    icon: const Icon(Icons.auto_fix_high, color: Colors.white),
                    label: const Text(
                      'Удалить фон',
                      style: TextStyle(color: Colors.white),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Color(0x55FFFFFF)),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed:
                        _working
                            ? null
                            : () =>
                                setState(() => _manualErase = !_manualErase),
                    icon: Icon(
                      _manualErase ? Icons.brush : Icons.cleaning_services,
                      color: Colors.white,
                    ),
                    label: Text(
                      _manualErase ? 'Ластик: Вкл' : 'Ластик: Выкл',
                      style: const TextStyle(color: Colors.white),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Color(0x55FFFFFF)),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _toolChip(
                    icon: Icons.swap_horiz,
                    label: 'Зеркало',
                    onPressed:
                        _working
                            ? null
                            : () => _applyTransform(() {
                              _image = img.copyFlip(
                                _image,
                                direction: img.FlipDirection.horizontal,
                              );
                            }),
                  ),
                  _toolChip(
                    icon: Icons.swap_vert,
                    label: 'Вверх-низ',
                    onPressed:
                        _working
                            ? null
                            : () => _applyTransform(() {
                              _image = img.copyFlip(
                                _image,
                                direction: img.FlipDirection.vertical,
                              );
                            }),
                  ),
                  _toolChip(
                    icon: Icons.rotate_right,
                    label: '↻ 90°',
                    onPressed:
                        _working
                            ? null
                            : () => _applyTransform(() {
                              _image = img.copyRotate(_image, angle: 90);
                            }),
                  ),
                  _toolChip(
                    icon: Icons.rotate_left,
                    label: '↺ 90°',
                    onPressed:
                        _working
                            ? null
                            : () => _applyTransform(() {
                              _image = img.copyRotate(_image, angle: -90);
                            }),
                  ),
                  _toolChip(
                    icon: Icons.filter_center_focus,
                    label: 'По контуру',
                    tooltip: 'Обрезка по непрозрачному',
                    onPressed:
                        _working
                            ? null
                            : () => _applyTransform(() {
                              _image = img.trim(
                                _image,
                                mode: img.TrimMode.transparent,
                              );
                            }),
                  ),
                  _toolChip(
                    icon: Icons.crop_square,
                    label: 'Квадрат',
                    tooltip: 'Квадрат по непрозрачному контуру',
                    onPressed:
                        _working
                            ? null
                            : () => _applyTransform(() {
                              _cropSquareByContent();
                            }),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed:
                    _working ? null : () => Navigator.of(context).pop(bytes),
                style: ElevatedButton.styleFrom(
                  backgroundColor: KroweTheme.kroweButtonBg,
                ),
                child:
                    _working
                        ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                        : const Text(
                          'Готово',
                          style: TextStyle(color: Colors.white),
                        ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
