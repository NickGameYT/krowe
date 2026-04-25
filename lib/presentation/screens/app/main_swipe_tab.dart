import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../data/fashion_subset_loader.dart';
import '../../../data/taste_profile_repository.dart';
import '../../theme/krowe_theme.dart';
import '../../widgets/krowe_catalog_image.dart';

enum _DeckLoadState { loading, error, ready }

class MainSwipeTab extends StatefulWidget {
  const MainSwipeTab({super.key});

  @override
  State<MainSwipeTab> createState() => _MainSwipeTabState();
}

class _MainSwipeTabState extends State<MainSwipeTab> {
  _DeckLoadState _deckLoadState = _DeckLoadState.loading;
  List<FashionStyleCard> _cards = const [];
  int _index = 0;
  double _dragDx = 0;
  bool _animatingOut = false;
  bool _saving = false;
  bool _savedResult = false;
  final Map<String, int> _likedTagStats = {};
  final Map<String, int> _dislikedTagStats = {};
  final Map<String, int> _likedCategoryStats = {};
  final Map<String, int> _dislikedCategoryStats = {};
  final Map<String, int> _likedColorStats = {};
  final Map<String, int> _dislikedColorStats = {};
  final Map<String, int> _likedSeasonStats = {};
  final Map<String, int> _dislikedSeasonStats = {};
  int _likes = 0;
  int _dislikes = 0;
  bool _tasteAlreadyCompleted = false;
  String? _existingTasteSummary;

  @override
  void initState() {
    super.initState();
    _loadDeck();
  }

  Future<void> _loadDeck() async {
    setState(() {
      _deckLoadState = _DeckLoadState.loading;
      _index = 0;
      _dragDx = 0;
      _savedResult = false;
      _tasteAlreadyCompleted = false;
      _existingTasteSummary = null;
      _likedTagStats.clear();
      _dislikedTagStats.clear();
      _likedCategoryStats.clear();
      _dislikedCategoryStats.clear();
      _likedColorStats.clear();
      _dislikedColorStats.clear();
      _likedSeasonStats.clear();
      _dislikedSeasonStats.clear();
      _likes = 0;
      _dislikes = 0;
    });
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid != null) {
        final repo = TasteProfileRepository(uid);
        final completed = await repo.hasCompletedTasteTest();
        if (completed) {
          final summary = await repo.getTasteSummary();
          if (!mounted) return;
          setState(() {
            _cards = const [];
            _savedResult = true;
            _existingTasteSummary = summary;
            _tasteAlreadyCompleted = true;
            _deckLoadState = _DeckLoadState.ready;
          });
          return;
        }
      }

      final deck = await FashionSubsetLoader.loadDeck(rootBundle);
      if (!mounted) return;
      setState(() {
        _cards = deck;
        _deckLoadState =
            deck.isEmpty ? _DeckLoadState.error : _DeckLoadState.ready;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _cards = const [];
        _deckLoadState = _DeckLoadState.error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final ready = _deckLoadState == _DeckLoadState.ready;
    final hasCards = ready && !_tasteAlreadyCompleted && _index < _cards.length;
    final width = MediaQuery.of(context).size.width;
    final tilt = (_dragDx / width).clamp(-0.2, 0.2);

    return Container(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(-0.95, 0.25),
          radius: 1.05,
          colors: [Color(0xFF9B9CF4), Color(0xFF211F1F)],
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 22, 24, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      'Найди\nсвой стиль',
                      style: TextStyle(
                        color: Colors.white,
                        fontFamily: KroweTheme.fontGotham,
                        fontWeight: FontWeight.w700,
                        fontSize: 54,
                        height: 1.0,
                      ),
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.only(top: 18),
                    child: CircleAvatar(
                      radius: 10,
                      backgroundColor: Color(0x55FFFFFF),
                      child: Text(
                        'i',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Expanded(
                child: _buildDeckBody(
                  context: context,
                  hasCards: hasCards,
                  ready: ready,
                  width: width,
                  tilt: tilt,
                ),
              ),
              if (!_tasteAlreadyCompleted) ...[
                const SizedBox(height: 10),
                AnimatedOpacity(
                  duration: const Duration(milliseconds: 160),
                  opacity: hasCards ? 1 : 0.4,
                  child: SizedBox(
                    height: 10,
                    child: Align(
                      alignment: Alignment.center,
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            for (var i = 0; i < _cards.length; i++)
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                ),
                                width: i == _index ? 24 : 10,
                                height: 6,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(10),
                                  color:
                                      i == _index
                                          ? const Color(0xFF111827)
                                          : Colors.white30,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    GestureDetector(
                      onTap:
                          hasCards
                              ? () {
                                _applyChoice(liked: false);
                                setState(() {
                                  _index++;
                                  _dragDx = 0;
                                });
                                if (_index >= _cards.length) _saveTasteResult();
                              }
                              : null,
                      child: _actionCircle(
                        icon: Icons.close,
                        color: const Color(0xFF111111),
                      ),
                    ),
                    GestureDetector(
                      onTap:
                          hasCards
                              ? () {
                                _applyChoice(liked: true);
                                setState(() {
                                  _index++;
                                  _dragDx = 0;
                                });
                                if (_index >= _cards.length) _saveTasteResult();
                              }
                              : null,
                      child: _actionCircle(
                        icon: Icons.favorite,
                        color: const Color(0xFFBC3D3D),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDeckBody({
    required BuildContext context,
    required bool hasCards,
    required bool ready,
    required double width,
    required double tilt,
  }) {
    if (_deckLoadState == _DeckLoadState.loading) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.white70),
      );
    }
    if (_deckLoadState == _DeckLoadState.error || !ready) {
      return Container(
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: const Color(0x55FFFFFF)),
          color: const Color(0x22000000),
        ),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Не удалось загрузить образцы стиля',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white70,
                    fontFamily: KroweTheme.fontGotham,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 16),
                TextButton(
                  onPressed: _loadDeck,
                  child: const Text(
                    'Повторить',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_tasteAlreadyCompleted) {
      return Container(
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: const Color(0x55FFFFFF)),
          color: const Color(0x22000000),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Тест вкуса уже пройден',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontFamily: KroweTheme.fontGotham,
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                _existingTasteSummary?.trim().isNotEmpty == true
                    ? _existingTasteSummary!
                    : 'Ваш стиль уже сохранён.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 14),
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: _saving ? null : _resetTasteProfile,
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Сбросить мой стиль'),
              ),
            ],
          ),
        ),
      );
    }

    if (!hasCards) {
      return Container(
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: const Color(0x55FFFFFF)),
          color: const Color(0x22000000),
        ),
        child: Center(
          child: Text(
            _saving
                ? 'Сохраняем результат...'
                : (_savedResult
                    ? 'Тест завершен,\nвкус сохранен'
                    : 'Карточки закончились'),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white70,
              fontFamily: KroweTheme.fontGotham,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      );
    }

    final card = _cards[_index];

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth;
        final maxH = constraints.maxHeight;
        var cardW = maxW;
        var cardH = cardW * 4 / 3;
        if (cardH > maxH) {
          cardH = maxH;
          cardW = cardH * 3 / 4;
        }

        return Center(
          child: GestureDetector(
            onHorizontalDragUpdate: (details) {
              if (_animatingOut) return;
              setState(() => _dragDx += details.delta.dx);
            },
            onHorizontalDragEnd: (_) {
              if (_dragDx.abs() > 90) {
                setState(() => _animatingOut = true);
                Future.delayed(const Duration(milliseconds: 180), () {
                  if (!mounted) return;
                  final liked = _dragDx > 0;
                  _applyChoice(liked: liked);
                  setState(() {
                    _index++;
                    _dragDx = 0;
                    _animatingOut = false;
                  });
                  if (_index >= _cards.length) {
                    _saveTasteResult();
                  }
                });
              } else {
                setState(() => _dragDx = 0);
              }
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              transform:
                  Matrix4.identity()
                    ..translate(_animatingOut ? _dragDx.sign * width : _dragDx)
                    ..rotateZ(tilt),
              width: cardW,
              height: cardH,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(26),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF9B9CF4), Color(0xFF2A2929)],
                ),
                border: Border.all(color: const Color(0x80FFFFFF), width: 2),
                boxShadow: [
                  BoxShadow(
                    color: (_dragDx > 0
                            ? const Color(0x332ECC71)
                            : const Color(0x33BC3D3D))
                        .withValues(alpha: (_dragDx.abs() / 120).clamp(0, 1)),
                    blurRadius: 28,
                    spreadRadius: 2,
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: AnimatedScale(
                duration: const Duration(milliseconds: 120),
                scale: 1 + (_dragDx.abs() / 800),
                child: SizedBox(
                  width: cardW,
                  height: cardH,
                  child: Stack(
                    fit: StackFit.expand,
                    clipBehavior: Clip.none,
                    children: [
                      KroweCatalogImage(
                        imageUrl: card.imageUrl,
                        localAssetPath: card.localAssetPath,
                        fit: BoxFit.contain,
                        alignment: Alignment.center,
                        errorBuilder:
                            (_, __, ___) => Container(
                              color: const Color(0x552A2929),
                              alignment: Alignment.center,
                              child: const Icon(
                                Icons.broken_image_outlined,
                                color: Colors.white54,
                                size: 64,
                              ),
                            ),
                      ),
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(16, 28, 16, 16),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.bottomCenter,
                              end: Alignment.topCenter,
                              colors: [
                                Colors.black.withValues(alpha: 0.88),
                                Colors.black.withValues(alpha: 0),
                              ],
                            ),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                card.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontFamily: KroweTheme.fontGotham,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                  height: 1.15,
                                ),
                              ),
                              if (card.subtitle.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Text(
                                  card.subtitle,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12,
                                    height: 1.2,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  static Widget _actionCircle({required IconData icon, required Color color}) {
    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFB7B8F7), Color(0xFF2B2A2A)],
        ),
        border: Border.all(color: const Color(0x88FFFFFF), width: 2),
      ),
      child: Icon(icon, color: color, size: 34),
    );
  }

  void _applyChoice({required bool liked}) {
    if (_index >= _cards.length) return;
    final card = _cards[_index];
    final target = liked ? _likedTagStats : _dislikedTagStats;
    for (final tag in card.tags) {
      target[tag] = (target[tag] ?? 0) + 1;
    }
    final categoryTarget = liked ? _likedCategoryStats : _dislikedCategoryStats;
    final colorTarget = liked ? _likedColorStats : _dislikedColorStats;
    final seasonTarget = liked ? _likedSeasonStats : _dislikedSeasonStats;
    categoryTarget[card.category] = (categoryTarget[card.category] ?? 0) + 1;
    colorTarget[card.color] = (colorTarget[card.color] ?? 0) + 1;
    seasonTarget[card.season] = (seasonTarget[card.season] ?? 0) + 1;
    if (liked) {
      _likes++;
    } else {
      _dislikes++;
    }
  }

  Future<void> _saveTasteResult() async {
    if (_saving || _savedResult) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    setState(() => _saving = true);
    try {
      final repo = TasteProfileRepository(uid);
      await repo.saveTasteProfile(
        likedTagStats: _likedTagStats,
        dislikedTagStats: _dislikedTagStats,
        likedCategoryStats: _likedCategoryStats,
        dislikedCategoryStats: _dislikedCategoryStats,
        likedColorStats: _likedColorStats,
        dislikedColorStats: _dislikedColorStats,
        likedSeasonStats: _likedSeasonStats,
        dislikedSeasonStats: _dislikedSeasonStats,
        totalSwipes: _cards.length,
        likes: _likes,
        dislikes: _dislikes,
      );
      if (!mounted) return;
      setState(() => _savedResult = true);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Предпочтения сохранены')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _resetTasteProfile() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    setState(() => _saving = true);
    try {
      await TasteProfileRepository(uid).resetTasteProfile();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Стиль сброшен. Пройдите тест заново.')),
      );
      await _loadDeck();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}
