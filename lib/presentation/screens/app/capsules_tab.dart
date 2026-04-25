import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../data/capsule_ai_logic.dart';
import '../../../data/wardrobe_repository.dart';
import '../../../data/gemini_capsule_service.dart';
import '../../../data/taste_profile_repository.dart';
import '../../../data/zveno_try_on_service.dart';
import '../../../models/capsule_model.dart';
import '../../../models/wardrobe_item.dart';
import '../../theme/krowe_theme.dart';
import '../../widgets/krowe_chip_row.dart';
import '../../widgets/krowe_safe_image.dart';
import '../../widgets/krowe_text_field.dart';

const _kSeasons = ['Весна', 'Лето', 'Осень', 'Зима', 'Всесезон'];

class CapsulesTab extends StatefulWidget {
  const CapsulesTab({super.key});

  @override
  State<CapsulesTab> createState() => _CapsulesTabState();
}

class _CapsulesTabState extends State<CapsulesTab> {
  final GeminiCapsuleService _gemini = GeminiCapsuleService();
  bool _isAiCreating = false;

  WardrobeRepository? _repo(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;
    return WardrobeRepository(uid);
  }

  Future<void> _openCreateCapsule(
    List<WardrobeItem> wardrobe,
    WardrobeRepository repo,
  ) async {
    final rootContext = context;
    if (wardrobe.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Сначала добавьте вещи в гардероб')),
      );
      return;
    }

    final nameCtrl = TextEditingController();
    String season = _kSeasons.first;
    final selected = <String>{};

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: DraggableScrollableSheet(
            initialChildSize: 0.92,
            minChildSize: 0.55,
            maxChildSize: 0.96,
            builder: (context, scrollCtrl) {
              return StatefulBuilder(
                builder: (context, setModalState) {
                  final selectedItems =
                      wardrobe.where((e) => selected.contains(e.id)).toList();
                  return Container(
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
                    padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Новая капсула',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontFamily: KroweTheme.fontGotham,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 22,
                                ),
                              ),
                            ),
                            IconButton(
                              onPressed: () => Navigator.of(ctx).pop(),
                              icon: const Icon(
                                Icons.close,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        KroweTextField(
                          controller: nameCtrl,
                          label: 'Название',
                          hintText: 'Например, Офис / Отпуск',
                          textColor: Colors.white,
                          hintColor: Colors.white54,
                          fillColor: const Color(0x33FFFFFF),
                          labelColor: Colors.white,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Сезон',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 8),
                        KroweChipRow(
                          values: _kSeasons,
                          selected: season,
                          onSelect: (v) => setModalState(() => season = v),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Состав капсулы',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 6),
                        if (selectedItems.isNotEmpty)
                          SizedBox(
                            height: 56,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              padding: const EdgeInsets.only(left: 4, right: 4),
                              itemCount: selectedItems.length,
                              separatorBuilder:
                                  (_, __) => const SizedBox(width: 10),
                              itemBuilder: (context, i) {
                                final it = selectedItems[i];
                                return _wardrobeThumb(it, size: 44);
                              },
                            ),
                          )
                        else
                          Text(
                            'Выберите вещи для капсулы',
                            style: TextStyle(
                              color: Colors.white70,
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                        Expanded(
                          child: ListView.builder(
                            controller: scrollCtrl,
                            itemCount: wardrobe.length,
                            itemBuilder: (context, i) {
                              final it = wardrobe[i];
                              final checked = selected.contains(it.id);
                              return CheckboxListTile(
                                value: checked,
                                fillColor: WidgetStateProperty.resolveWith((
                                  states,
                                ) {
                                  if (states.contains(WidgetState.selected)) {
                                    return KroweTheme.krowePrimaryBlob;
                                  }
                                  return Colors.transparent;
                                }),
                                checkColor: Colors.black87,
                                secondary: _wardrobeThumb(it, size: 44),
                                title: Text(
                                  it.name,
                                  style: const TextStyle(color: Colors.white),
                                ),
                                subtitle: Text(
                                  '${it.category} · ${it.color}',
                                  style: const TextStyle(color: Colors.white60),
                                ),
                                onChanged: (v) {
                                  setModalState(() {
                                    if (v == true) {
                                      selected.add(it.id);
                                    } else {
                                      selected.remove(it.id);
                                    }
                                  });
                                },
                              );
                            },
                          ),
                        ),
                        SizedBox(
                          height: 52,
                          child: ElevatedButton(
                            onPressed:
                                selected.isEmpty
                                    ? null
                                    : () async {
                                      await repo.addCapsule(
                                        name: nameCtrl.text,
                                        season: season,
                                        itemIds: selected.toList(),
                                      );
                                      if (ctx.mounted) Navigator.of(ctx).pop();
                                      if (!rootContext.mounted) return;
                                      ScaffoldMessenger.of(
                                        rootContext,
                                      ).showSnackBar(
                                        const SnackBar(
                                          content: Text('Капсула сохранена'),
                                        ),
                                      );
                                    },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: KroweTheme.kroweButtonBg,
                              disabledBackgroundColor: const Color(0xFF3B3B3B),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(15.8),
                              ),
                            ),
                            child: Text(
                              'Сохранить капсулу',
                              style: TextStyle(
                                color:
                                    selected.isEmpty
                                        ? Colors.white54
                                        : KroweTheme.krowePrimaryText,
                                fontFamily: KroweTheme.fontInder,
                                fontWeight: FontWeight.w700,
                                fontSize: 17,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        );
      },
    );
  }

  Future<void> _createAiCapsule({
    required WardrobeRepository repo,
    required List<WardrobeItem> wardrobe,
  }) async {
    if (_isAiCreating) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      final prof =
          await FirebaseFirestore.instance
              .collection('profiles')
              .doc(uid)
              .get();
      if (prof.data()?['isPremium'] != true) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('AI-капсулы доступны в Premium')),
          );
        }
        return;
      }
    }
    if (!mounted) return;
    if (!CapsuleAiLogic.wardrobeHasTripleBase(wardrobe)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Для AI капсулы нужны: минимум 1 верх, 1 низ и 1 обувь',
          ),
        ),
      );
      return;
    }
    if (!_gemini.isConfigured) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Добавьте ключ Zveno в ai_api_keys.txt (Zveno.ai = ...) или --dart-define=ZVENOAI_API_KEY=...',
          ),
        ),
      );
      return;
    }

    setState(() => _isAiCreating = true);
    try {
      final tasteRepo = TasteProfileRepository(
        FirebaseAuth.instance.currentUser!.uid,
      );
      final suggestion = await _gemini.suggestCapsule(
        wardrobe: wardrobe,
        userTaste: await tasteRepo.getTasteSummary(),
        tasteProfile: await tasteRepo.getTasteStructured(),
      );
      await repo.addCapsule(
        name: suggestion.name,
        season: suggestion.season,
        itemIds: suggestion.itemIds,
        aiGenerated: true,
        aiReason: suggestion.reason,
      );
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        barrierDismissible: true,
        builder:
            (ctx) => AlertDialog(
              backgroundColor: const Color(0xFF2F2E3A),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: const BorderSide(color: Color(0x55FFFFFF)),
              ),
              title: Text(
                'Капсула собрана',
                style: TextStyle(
                  color: Colors.white,
                  fontFamily: KroweTheme.fontGotham,
                  fontWeight: FontWeight.w700,
                  fontSize: 20,
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      suggestion.name,
                      style: TextStyle(
                        color: KroweTheme.krowePrimaryText,
                        fontFamily: KroweTheme.fontGotham,
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Почему эта капсула',
                      style: TextStyle(
                        color: Colors.white70,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      suggestion.reason,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: Text(
                    'Понятно',
                    style: TextStyle(
                      color: KroweTheme.krowePrimaryText,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось собрать AI капсулу: $e')),
      );
    } finally {
      if (mounted) setState(() => _isAiCreating = false);
    }
  }

  void _openCapsuleDetails(CapsuleModel c, WardrobeRepository repo) {
    final rootContext = context;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder:
          (ctx) => DraggableScrollableSheet(
            initialChildSize: 0.45,
            minChildSize: 0.35,
            maxChildSize: 0.92,
            builder:
                (context, scroll) => StreamBuilder<CapsuleModel?>(
                  stream: repo.watchCapsule(c.id),
                  initialData: c,
                  builder: (context, capSnap) {
                    final model = capSnap.data;
                    if (model == null) {
                      return Container(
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
                        padding: const EdgeInsets.all(24),
                        child: const Center(
                          child: Text(
                            'Капсула удалена',
                            style: TextStyle(color: Colors.white70),
                          ),
                        ),
                      );
                    }
                    return Container(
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
                      child: ListView(
                        controller: scroll,
                        children: [
                          Text(
                            model.name,
                            style: TextStyle(
                              color: Colors.white,
                              fontFamily: KroweTheme.fontGotham,
                              fontWeight: FontWeight.w700,
                              fontSize: 22,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Сезон: ${model.season} · вещей: ${model.itemIds.length}',
                            style: const TextStyle(color: Colors.white70),
                          ),
                          if (model.aiGenerated) ...[
                            const SizedBox(height: 14),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: const Color(0x22000000),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: const Color(0x44FFFFFF),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.auto_awesome,
                                        size: 18,
                                        color: KroweTheme.krowePrimaryText,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        'Почему эта капсула',
                                        style: TextStyle(
                                          color: KroweTheme.krowePrimaryText,
                                          fontFamily: KroweTheme.fontGotham,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 15,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    (model.aiReason != null &&
                                            model.aiReason!.trim().isNotEmpty)
                                        ? model.aiReason!.trim()
                                        : 'Описание недоступно.',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 14,
                                      height: 1.4,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          if (model.tryOnImageUrl != null &&
                              model.tryOnImageUrl!.trim().isNotEmpty) ...[
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Icon(
                                  Icons.face_retouching_natural,
                                  size: 20,
                                  color: KroweTheme.krowePrimaryText,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Сохранённая примерка',
                                  style: TextStyle(
                                    color: KroweTheme.krowePrimaryText,
                                    fontFamily: KroweTheme.fontGotham,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: AspectRatio(
                                aspectRatio: 3 / 4,
                                child: KroweSafeImage(
                                  url: model.tryOnImageUrl!.trim(),
                                  fit: BoxFit.cover,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 16),
                          const Text(
                            'Состав капсулы',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          FutureBuilder<List<WardrobeItem>>(
                            future: repo.watchItems().first,
                            builder: (context, snap) {
                              if (snap.connectionState ==
                                  ConnectionState.waiting) {
                                return const SizedBox(
                                  height: 60,
                                  child: Center(
                                    child: CircularProgressIndicator(),
                                  ),
                                );
                              }
                              if (!snap.hasData) {
                                return const Text(
                                  'Не удалось загрузить состав',
                                  style: TextStyle(color: Colors.white70),
                                );
                              }
                              final map = {
                                for (final it in snap.data!) it.id: it,
                              };
                              final selectedItems =
                                  model.itemIds
                                      .map((id) => map[id])
                                      .whereType<WardrobeItem>()
                                      .toList();

                              if (selectedItems.isEmpty) {
                                return const Text(
                                  'Пока нет вещей',
                                  style: TextStyle(color: Colors.white70),
                                );
                              }

                              return SizedBox(
                                height: 64,
                                child: ListView.separated(
                                  scrollDirection: Axis.horizontal,
                                  padding: const EdgeInsets.only(
                                    left: 4,
                                    right: 4,
                                  ),
                                  itemCount: selectedItems.length,
                                  separatorBuilder:
                                      (_, __) => const SizedBox(width: 10),
                                  itemBuilder: (context, i) {
                                    final it = selectedItems[i];
                                    return _wardrobeThumb(
                                      it,
                                      size: 44,
                                      onTap:
                                          () => _openImagesGallery(
                                            items: selectedItems,
                                            initialIndex: i,
                                          ),
                                    );
                                  },
                                ),
                              );
                            },
                          ),
                          Builder(
                            builder: (context) {
                              final uid =
                                  FirebaseAuth.instance.currentUser?.uid;
                              if (uid == null) return const SizedBox.shrink();
                              return StreamBuilder<
                                DocumentSnapshot<Map<String, dynamic>>
                              >(
                                stream:
                                    FirebaseFirestore.instance
                                        .collection('profiles')
                                        .doc(uid)
                                        .snapshots(),
                                builder: (context, profSnap) {
                                  final isPremium =
                                      (profSnap.data?.data()?['isPremium']
                                          as bool?) ??
                                      false;
                                  if (!isPremium) {
                                    return const SizedBox.shrink();
                                  }
                                  return Padding(
                                    padding: const EdgeInsets.only(
                                      top: 12,
                                      bottom: 12,
                                    ),
                                    child: SizedBox(
                                      width: double.infinity,
                                      child: OutlinedButton.icon(
                                        onPressed:
                                            () => _openTryOnSheet(
                                              rootContext,
                                              model,
                                              repo,
                                            ),
                                        icon: const Icon(
                                          Icons.face_retouching_natural,
                                          color: Colors.white,
                                        ),
                                        label: const Text(
                                          'Примерить капсулу на себя',
                                          style: TextStyle(color: Colors.white),
                                        ),
                                        style: OutlinedButton.styleFrom(
                                          side: const BorderSide(
                                            color: Color(0x88FFFFFF),
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              );
                            },
                          ),
                          OutlinedButton.icon(
                            onPressed: () async {
                              await repo.deleteCapsule(model.id);
                              if (ctx.mounted) Navigator.of(ctx).pop();
                              if (!rootContext.mounted) return;
                              ScaffoldMessenger.of(rootContext).showSnackBar(
                                const SnackBar(
                                  content: Text('Капсула удалена'),
                                ),
                              );
                            },
                            icon: const Icon(
                              Icons.delete_outline,
                              color: Color(0xFFFFB4B4),
                            ),
                            label: const Text(
                              'Удалить капсулу',
                              style: TextStyle(color: Color(0xFFFFB4B4)),
                            ),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: Color(0x55FFFFFF)),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
          ),
    );
  }

  void _openTryOnSheet(
    BuildContext context,
    CapsuleModel capsule,
    WardrobeRepository repo,
  ) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _CapsuleTryOnSheet(capsule: capsule, repo: repo),
    );
  }

  void _openImagesGallery({
    required List<WardrobeItem> items,
    required int initialIndex,
  }) {
    showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) {
        final controller = PageController(initialPage: initialIndex);
        return Scaffold(
          backgroundColor: Colors.black,
          body: SafeArea(
            child: Stack(
              children: [
                PageView.builder(
                  controller: controller,
                  itemCount: items.length,
                  itemBuilder: (context, i) {
                    final it = items[i];
                    final url = it.imageUrl;
                    return Center(
                      child: InteractiveViewer(
                        minScale: 0.8,
                        child:
                            url != null && url.isNotEmpty
                                ? SizedBox(
                                  width: MediaQuery.of(context).size.width,
                                  height:
                                      MediaQuery.of(context).size.height * 0.7,
                                  child: KroweSafeImage(
                                    url: url,
                                    fit: BoxFit.contain,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                )
                                : SizedBox(
                                  width: 220,
                                  height: 220,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: const Color(0x55FFFFFF),
                                        width: 1,
                                      ),
                                    ),
                                    alignment: Alignment.center,
                                    child: const Icon(
                                      Icons.image_not_supported_outlined,
                                      color: Colors.white54,
                                      size: 44,
                                    ),
                                  ),
                                ),
                      ),
                    );
                  },
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _wardrobeThumb(
    WardrobeItem it, {
    required double size,
    VoidCallback? onTap,
  }) {
    Widget child;
    final url = it.imageUrl;
    if (url != null && url.isNotEmpty) {
      child = KroweSafeImage(
        url: url,
        width: size,
        height: size,
        fit: BoxFit.cover,
        borderRadius: BorderRadius.circular(14),
      );
    } else {
      child = Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0x55FFFFFF), width: 1),
          color: const Color(0x22000000),
        ),
        alignment: Alignment.center,
        child: const Icon(
          Icons.image_not_supported_outlined,
          color: Colors.white54,
          size: 22,
        ),
      );
    }

    if (onTap == null) return child;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: child,
      ),
    );
  }

  Widget _capsuleImagesCollage(
    CapsuleModel c, {
    required Map<String, WardrobeItem> wardrobeById,
  }) {
    final items =
        c.itemIds
            .map((id) => wardrobeById[id])
            .whereType<WardrobeItem>()
            .toList();

    final imageItems =
        items
            .where((it) => it.imageUrl != null && it.imageUrl!.isNotEmpty)
            .toList();

    if (imageItems.isEmpty) {
      return Container(
        color: const Color(0x22000000),
        alignment: Alignment.center,
        child: Icon(
          Icons.layers_outlined,
          size: 30,
          color: Colors.white.withValues(alpha: 0.9),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;
        final cellSize = w < h ? w : h;
        const gap = 5.0;
        final thumb = (cellSize - gap) / 2;
        final leftPad = (w - cellSize) / 2;
        final topPad = (h - cellSize) / 2;

        return Stack(
          children: [
            for (int i = 0; i < 4; i++)
              if (i < imageItems.length)
                Positioned(
                  left: leftPad + (i % 2) * (thumb + gap / 2),
                  top: topPad + (i ~/ 2) * (thumb + gap / 2),
                  width: thumb,
                  height: thumb,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: KroweSafeImage(
                      url: imageItems[i].imageUrl!,
                      width: thumb,
                      height: thumb,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final repo = _repo(context);

    return Container(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(-0.7, -0.8),
          radius: 1.0,
          colors: [Color(0xFF9B9CF4), Color(0xFF211F1F)],
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Мои капсулы',
                      style: TextStyle(
                        color: Colors.white,
                        fontFamily: KroweTheme.fontGotham,
                        fontWeight: FontWeight.w700,
                        fontSize: 36,
                      ),
                    ),
                  ),
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () async {
                        if (repo == null) return;
                        final items = await repo.watchItems().first;
                        await _openCreateCapsule(items, repo);
                      },
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: const Color(0x88FFFFFF)),
                        ),
                        child: const Icon(
                          Icons.add,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Builder(
                    builder: (context) {
                      final uid = FirebaseAuth.instance.currentUser?.uid;
                      if (uid == null) {
                        return const SizedBox(width: 44, height: 44);
                      }
                      return StreamBuilder<
                        DocumentSnapshot<Map<String, dynamic>>
                      >(
                        stream:
                            FirebaseFirestore.instance
                                .collection('profiles')
                                .doc(uid)
                                .snapshots(),
                        builder: (context, profSnap) {
                          final isPremium =
                              (profSnap.data?.data()?['isPremium'] as bool?) ??
                              false;
                          return Opacity(
                            opacity: isPremium ? 1 : 0.45,
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                customBorder: const CircleBorder(),
                                onTap:
                                    _isAiCreating || repo == null
                                        ? null
                                        : () async {
                                          if (!isPremium) {
                                            ScaffoldMessenger.of(
                                              context,
                                            ).showSnackBar(
                                              const SnackBar(
                                                content: Text(
                                                  'AI-капсулы доступны в Premium',
                                                ),
                                              ),
                                            );
                                            return;
                                          }
                                          final items =
                                              await repo.watchItems().first;
                                          if (!mounted) return;
                                          await _createAiCapsule(
                                            repo: repo,
                                            wardrobe: items,
                                          );
                                        },
                                child: Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: const Color(0x88FFFFFF),
                                    ),
                                  ),
                                  child:
                                      _isAiCreating
                                          ? const Padding(
                                            padding: EdgeInsets.all(10),
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          )
                                          : const Icon(
                                            Icons.auto_awesome,
                                            color: Colors.white,
                                            size: 22,
                                          ),
                                ),
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'Категория      Сезон',
                style: TextStyle(color: Colors.white70, fontSize: 13),
              ),
              const SizedBox(height: 14),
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
                          builder: (context, wSnap) {
                            return StreamBuilder<List<CapsuleModel>>(
                              stream: repo.watchCapsules(),
                              builder: (context, cSnap) {
                                if (cSnap.hasError || wSnap.hasError) {
                                  return Center(
                                    child: Text(
                                      'Ошибка: ${cSnap.error ?? wSnap.error}',
                                      style: const TextStyle(
                                        color: Colors.white70,
                                      ),
                                    ),
                                  );
                                }
                                if (!cSnap.hasData || !wSnap.hasData) {
                                  return const Center(
                                    child: CircularProgressIndicator(),
                                  );
                                }
                                final capsules = cSnap.data!;
                                final wardrobeItems = wSnap.data!;
                                final wardrobeById = <String, WardrobeItem>{
                                  for (final it in wardrobeItems) it.id: it,
                                };
                                if (capsules.isEmpty) {
                                  return const Center(
                                    child: Text(
                                      'Создайте капсулу — кнопка «+»\n'
                                      '(нужны вещи в гардеробе)',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: Colors.white70,
                                        fontSize: 16,
                                      ),
                                    ),
                                  );
                                }
                                return GridView.builder(
                                  itemCount: capsules.length,
                                  physics: const BouncingScrollPhysics(),
                                  gridDelegate:
                                      const SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: 2,
                                        crossAxisSpacing: 12,
                                        mainAxisSpacing: 12,
                                        childAspectRatio: 0.88,
                                      ),
                                  itemBuilder: (context, index) {
                                    final c = capsules[index];
                                    final left = index.isEven;
                                    return GestureDetector(
                                      onTap: () => _openCapsuleDetails(c, repo),
                                      child: Container(
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(
                                            22,
                                          ),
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
                                                      Color(0xFFAFB0FF),
                                                      Color(0xFF2E2D2D),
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
                                            Padding(
                                              padding:
                                                  const EdgeInsets.fromLTRB(
                                                    8,
                                                    8,
                                                    8,
                                                    8,
                                                  ),
                                              child: _capsuleImagesCollage(
                                                c,
                                                wardrobeById: wardrobeById,
                                              ),
                                            ),
                                            if (c.tryOnImageUrl != null &&
                                                c.tryOnImageUrl!
                                                    .trim()
                                                    .isNotEmpty)
                                              Positioned(
                                                top: 6,
                                                right: 6,
                                                child: Container(
                                                  padding: const EdgeInsets.all(
                                                    6,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: const Color(
                                                      0xCC000000,
                                                    ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          12,
                                                        ),
                                                    border: Border.all(
                                                      color: const Color(
                                                        0x88FFFFFF,
                                                      ),
                                                    ),
                                                  ),
                                                  child: Icon(
                                                    Icons
                                                        .face_retouching_natural,
                                                    size: 18,
                                                    color:
                                                        KroweTheme
                                                            .krowePrimaryText,
                                                  ),
                                                ),
                                              ),
                                            Positioned(
                                              left: 0,
                                              right: 0,
                                              bottom: 0,
                                              height: 66,
                                              child: Container(
                                                decoration: const BoxDecoration(
                                                  gradient: LinearGradient(
                                                    begin: Alignment.topCenter,
                                                    end: Alignment.bottomCenter,
                                                    colors: [
                                                      Color(0x00000000),
                                                      Color(0xAA111111),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ),
                                            Positioned(
                                              left: 12,
                                              right: 12,
                                              bottom: 10,
                                              child: Text(
                                                '${c.name} · ${c.season}',
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  color: Colors.white,
                                                  fontFamily:
                                                      KroweTheme.fontGotham,
                                                  fontWeight: FontWeight.w700,
                                                  fontSize: 14,
                                                  height: 1.1,
                                                  shadows: const [
                                                    Shadow(
                                                      blurRadius: 8,
                                                      color: Color(0xAA000000),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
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
}

/// Примерка капсулы: фото пользователя → Zveno (Gemini image) → сохранение в капсулу.
class _CapsuleTryOnSheet extends StatefulWidget {
  const _CapsuleTryOnSheet({required this.capsule, required this.repo});

  final CapsuleModel capsule;
  final WardrobeRepository repo;

  @override
  State<_CapsuleTryOnSheet> createState() => _CapsuleTryOnSheetState();
}

class _CapsuleTryOnSheetState extends State<_CapsuleTryOnSheet> {
  final ZvenoTryOnService _tryOn = ZvenoTryOnService();
  final ImagePicker _picker = ImagePicker();

  Uint8List? _userPhotoBytes;
  Uint8List? _resultBytes;
  bool _generating = false;
  String? _error;

  Future<void> _pick(ImageSource source) async {
    final x = await _picker.pickImage(
      source: source,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 90,
    );
    if (x == null) return;
    final bytes = await x.readAsBytes();
    setState(() {
      _userPhotoBytes = bytes;
      _resultBytes = null;
      _error = null;
    });
  }

  Future<void> _generateAndSave() async {
    final photo = _userPhotoBytes;
    if (photo == null) return;
    if (GeminiCapsuleService.zvenoApiKey.isEmpty) {
      setState(() => _error = 'Нет ключа Zveno в ai_api_keys.txt');
      return;
    }

    setState(() {
      _generating = true;
      _error = null;
      _resultBytes = null;
    });

    try {
      final all = await widget.repo.watchItems().first;
      final idSet = widget.capsule.itemIds.toSet();
      final items = all.where((e) => idSet.contains(e.id)).toList();
      if (items.isEmpty) {
        throw Exception('Не найдены вещи капсулы');
      }

      final bytes = await _tryOn.generateTryOn(
        userPhotoBytes: photo,
        capsuleName: widget.capsule.name,
        capsuleItems: items,
      );

      final url = await widget.repo.uploadCapsuleTryOnBytes(bytes);
      await widget.repo.setCapsuleTryOnImage(
        capsuleId: widget.capsule.id,
        imageUrl: url,
      );

      if (!mounted) return;
      setState(() {
        _resultBytes = bytes;
        _generating = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Примерка сохранена — откройте капсулу, чтобы посмотреть',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _generating = false;
        _error = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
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
      padding: EdgeInsets.only(
        left: 18,
        right: 18,
        top: 16,
        bottom: 16 + bottom,
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Примерка: ${widget.capsule.name}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontFamily: KroweTheme.fontGotham,
                        fontWeight: FontWeight.w700,
                        fontSize: 18,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, color: Colors.white),
                  ),
                ],
              ),
              const Text(
                '1. Выберите своё фото\n2. Нажмите «Собрать образ» — результат сохранится в этой капсуле',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 12),
              AspectRatio(
                aspectRatio: 3 / 4,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0x55FFFFFF)),
                    color: const Color(0x22000000),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child:
                      _generating
                          ? const Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                CircularProgressIndicator(color: Colors.white),
                                SizedBox(height: 12),
                                Text(
                                  'Генерируем образ…',
                                  style: TextStyle(color: Colors.white70),
                                ),
                              ],
                            ),
                          )
                          : _resultBytes != null
                          ? Image.memory(_resultBytes!, fit: BoxFit.cover)
                          : _userPhotoBytes != null
                          ? Image.memory(_userPhotoBytes!, fit: BoxFit.cover)
                          : const Center(
                            child: Text(
                              'Выберите фото',
                              style: TextStyle(color: Colors.white54),
                            ),
                          ),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(
                  _error!,
                  style: const TextStyle(
                    color: Color(0xFFFFB4B4),
                    fontSize: 13,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed:
                          _generating ? null : () => _pick(ImageSource.camera),
                      icon: const Icon(
                        Icons.camera_alt,
                        color: Colors.white,
                        size: 20,
                      ),
                      label: const Text(
                        'Камера',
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
                          _generating ? null : () => _pick(ImageSource.gallery),
                      icon: const Icon(
                        Icons.photo_library,
                        color: Colors.white,
                        size: 20,
                      ),
                      label: const Text(
                        'Галерея',
                        style: TextStyle(color: Colors.white),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Color(0x55FFFFFF)),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed:
                    _generating || _userPhotoBytes == null
                        ? null
                        : _generateAndSave,
                style: FilledButton.styleFrom(
                  backgroundColor: KroweTheme.krowePrimaryBlob,
                  foregroundColor: KroweTheme.krowePrimaryText,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: const Text(
                  'Собрать образ и сохранить в капсулу',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
