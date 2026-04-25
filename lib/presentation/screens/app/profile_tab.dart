import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../data/wardrobe_repository.dart';
import '../../theme/krowe_theme.dart';
import '../welcome/welcome_page.dart';

class ProfileTab extends StatefulWidget {
  const ProfileTab({super.key});

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  final _nameController = TextEditingController();
  bool _avatarUploading = false;
  bool _nameInitialized = false;
  bool _localNotifications = true;

  User? get _user => FirebaseAuth.instance.currentUser;

  DocumentReference<Map<String, dynamic>> get _profileRef =>
      FirebaseFirestore.instance.collection('profiles').doc(_user!.uid);

  @override
  void initState() {
    super.initState();
    _ensureProfileExists();
  }

  Future<void> _ensureProfileExists() async {
    final user = _user;
    if (user == null) return;
    try {
      final doc = await _profileRef.get();
      if (doc.exists) return;
      await _profileRef.set({
        'uid': user.uid,
        'email': user.email ?? '',
        'displayName': user.displayName ?? '',
        'notificationsEnabled': true,
        'isPremium': false,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {
      // Rules/сеть могут быть недоступны — UI не должен блокироваться.
    }
  }

  Future<void> _saveDisplayName() async {
    final user = _user;
    if (user == null) return;
    try {
      final displayName = _nameController.text.trim();
      await _profileRef.set({
        'uid': user.uid,
        'email': user.email ?? '',
        'displayName': displayName,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Профиль сохранен')));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Не удалось сохранить в облако')),
        );
      }
    }
  }

  Future<void> _openEditNameDialog(String currentName) async {
    _nameController.text = currentName;
    final saved = await showDialog<bool>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            backgroundColor: const Color(0xFF2A2929),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: const Text(
              'Изменить имя',
              style: TextStyle(color: Colors.white),
            ),
            content: TextField(
              controller: _nameController,
              autofocus: true,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Введите имя',
                hintStyle: const TextStyle(color: Colors.white54),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0x88FFFFFF)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFF9B9CF4)),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text(
                  'Отмена',
                  style: TextStyle(color: Colors.white70),
                ),
              ),
              ElevatedButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF9B9CF4),
                  foregroundColor: Colors.black,
                ),
                child: const Text('Сохранить'),
              ),
            ],
          ),
    );
    if (saved == true) {
      await _saveDisplayName();
    }
  }

  Future<void> _setPremium(bool value) async {
    try {
      await _profileRef.set({
        'isPremium': value,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (_) {}
  }

  Future<void> _toggleNotifications(bool value) async {
    setState(() => _localNotifications = value);
    try {
      await _profileRef.set({
        'notificationsEnabled': value,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (_) {
      // Оставляем локальное значение, чтобы UI не блокировался.
    }
  }

  Future<void> _logout() async {
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const WelcomePage()),
      (route) => false,
    );
  }

  Future<void> _pickAvatar(ImageSource source) async {
    final user = _user;
    if (user == null) return;
    final picker = ImagePicker();
    final x = await picker.pickImage(
      source: source,
      maxWidth: 1280,
      maxHeight: 1280,
      imageQuality: 88,
    );
    if (x == null) return;
    setState(() => _avatarUploading = true);
    try {
      final bytes = await x.readAsBytes();
      final repo = WardrobeRepository(user.uid);
      final url = await repo.uploadAvatarBytes(bytes);
      await _profileRef.set({
        'avatarUrl': url,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Аватар обновлен')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Не удалось загрузить аватар: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _avatarUploading = false);
    }
  }

  void _openAvatarSourceSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder:
          (c) => Container(
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(20),
              ),
              color: const Color(0xFF2A2929),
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
                      await _pickAvatar(ImageSource.camera);
                    },
                  ),
                  ListTile(
                    leading: const Icon(
                      Icons.photo_library,
                      color: Colors.white,
                    ),
                    title: const Text(
                      'Выбрать из галереи',
                      style: TextStyle(color: Colors.white),
                    ),
                    onTap: () async {
                      Navigator.of(c).pop();
                      await _pickAvatar(ImageSource.gallery);
                    },
                  ),
                ],
              ),
            ),
          ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = _user;
    if (user == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _profileRef.snapshots(),
      builder: (context, snapshot) {
        final hasFirestoreError = snapshot.hasError;
        final data = snapshot.data?.data() ?? <String, dynamic>{};

        final displayName =
            (data['displayName'] as String?)?.trim().isNotEmpty == true
                ? (data['displayName'] as String).trim()
                : (user.displayName ?? '').trim();
        final email =
            (data['email'] as String?)?.trim().isNotEmpty == true
                ? data['email'] as String
                : (user.email ?? '—');
        final notificationsEnabled =
            (data['notificationsEnabled'] as bool?) ?? _localNotifications;
        final isPremium = (data['isPremium'] as bool?) ?? false;
        final avatarUrl = (data['avatarUrl'] as String?)?.trim();
        final tasteSummary = (data['tasteSummary'] as String?)?.trim();
        final tasteV2 = _toMap(data['tasteProfileV2']);
        final likedV2 = _toMap(tasteV2?['liked']);
        final dislikedV2 = _toMap(tasteV2?['disliked']);
        final likedTags = _toIntMap(likedV2?['tags'])
          ..addAll(_toIntMap(data['tasteLikedStats']));
        final dislikedTags = _toIntMap(dislikedV2?['tags'])
          ..addAll(_toIntMap(data['tasteDislikedStats']));
        final likedCategories = _toIntMap(likedV2?['categories']);
        final dislikedCategories = _toIntMap(dislikedV2?['categories']);
        final likedColors = _toIntMap(likedV2?['colors']);
        final dislikedColors = _toIntMap(dislikedV2?['colors']);
        final likedSeasons = _toIntMap(likedV2?['seasons']);
        final dislikedSeasons = _toIntMap(dislikedV2?['seasons']);

        if (!_nameInitialized) {
          _nameController.text = displayName;
          _nameInitialized = true;
        }

        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData &&
            !snapshot.hasError) {
          return const Center(child: CircularProgressIndicator());
        }

        return Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF8E8FDD), Color(0xFF211F1F), Color(0xFF211F1F)],
              stops: [0.0, 0.32, 1.0],
            ),
          ),
          child: SafeArea(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream:
                  FirebaseFirestore.instance
                      .collection('users')
                      .doc(user.uid)
                      .collection('wardrobeItems')
                      .snapshots(),
              builder: (context, itemsSnap) {
                return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream:
                      FirebaseFirestore.instance
                          .collection('users')
                          .doc(user.uid)
                          .collection('capsules')
                          .snapshots(),
                  builder: (context, capsSnap) {
                    final itemsCount = itemsSnap.data?.docs.length ?? 0;
                    final capsulesCount = capsSnap.data?.docs.length ?? 0;

                    return SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Align(
                            alignment: Alignment.centerRight,
                            child: IconButton(
                              onPressed: () {},
                              icon: const Icon(
                                Icons.more_horiz,
                                color: Color(0xFF1F1D1D),
                              ),
                            ),
                          ),
                          const SizedBox(height: 2),
                          GestureDetector(
                            onTap:
                                _avatarUploading
                                    ? null
                                    : _openAvatarSourceSheet,
                            child: Stack(
                              clipBehavior: Clip.none,
                              alignment: Alignment.center,
                              children: [
                                CircleAvatar(
                                  radius: 56,
                                  backgroundColor: const Color(0x30FFFFFF),
                                  backgroundImage:
                                      (avatarUrl != null &&
                                              avatarUrl.isNotEmpty)
                                          ? NetworkImage(avatarUrl)
                                          : null,
                                  child:
                                      (avatarUrl != null &&
                                              avatarUrl.isNotEmpty)
                                          ? null
                                          : Text(
                                            (displayName.isNotEmpty
                                                    ? displayName[0]
                                                    : (email.isNotEmpty
                                                        ? email[0]
                                                        : 'K'))
                                                .toUpperCase(),
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontFamily: KroweTheme.fontGotham,
                                              fontSize: 38,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                ),
                                Positioned(
                                  right:
                                      MediaQuery.of(context).size.width * 0.5 -
                                      74,
                                  bottom: -2,
                                  child: Container(
                                    width: 30,
                                    height: 30,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF9B9CF4),
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.white,
                                        width: 1.5,
                                      ),
                                    ),
                                    child:
                                        _avatarUploading
                                            ? const Padding(
                                              padding: EdgeInsets.all(7),
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: Colors.white,
                                              ),
                                            )
                                            : const Icon(
                                              Icons.camera_alt_outlined,
                                              size: 16,
                                              color: Colors.white,
                                            ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          Center(
                            child: GestureDetector(
                              onTap:
                                  () => _openEditNameDialog(
                                    displayName.isNotEmpty
                                        ? displayName
                                        : 'Пользователь',
                                  ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    ConstrainedBox(
                                      constraints: BoxConstraints(
                                        maxWidth:
                                            MediaQuery.sizeOf(context).width -
                                            72,
                                      ),
                                      child: Text(
                                        displayName.isNotEmpty
                                            ? displayName
                                            : 'Пользователь',
                                        textAlign: TextAlign.center,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontFamily: KroweTheme.fontGotham,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 32,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    const Icon(
                                      Icons.edit,
                                      color: Colors.white70,
                                      size: 16,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            email,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 14),
                          if (hasFirestoreError)
                            Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: const Color(0x33BC3D3D),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Text(
                                'Нет доступа к Firestore: проверь правила в Firebase Console.',
                                style: TextStyle(color: Colors.white),
                              ),
                            ),
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(22),
                              gradient: const LinearGradient(
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight,
                                colors: [Color(0xFF5B5B63), Color(0xFF292828)],
                              ),
                              border: Border.all(
                                color: const Color(0x88FFFFFF),
                                width: 1.4,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Вещей в гардеробе: $itemsCount',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  'Создано капсул: $capsulesCount',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          Container(
                            decoration: BoxDecoration(
                              color: const Color(0x1AFFFFFF),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: const Color(0x44FFFFFF),
                              ),
                            ),
                            child: SwitchListTile(
                              value: isPremium,
                              activeColor: KroweTheme.krowePrimaryBlob,
                              title: const Text(
                                'Premium (временно)',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              subtitle: const Text(
                                'AI-капсулы и примерка образа',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 13,
                                ),
                              ),
                              onChanged: _setPremium,
                            ),
                          ),
                          const SizedBox(height: 12),
                          _menuItem(title: 'Мои капсулы', onTap: () {}),
                          _menuItem(
                            title: 'Мои предпочтения',
                            onTap:
                                () => _openTasteDetails(
                                  tasteSummary: tasteSummary,
                                  likedTags: likedTags,
                                  dislikedTags: dislikedTags,
                                  likedCategories: likedCategories,
                                  dislikedCategories: dislikedCategories,
                                  likedColors: likedColors,
                                  dislikedColors: dislikedColors,
                                  likedSeasons: likedSeasons,
                                  dislikedSeasons: dislikedSeasons,
                                ),
                          ),
                          _menuItem(
                            title: 'Настройка уведомлений',
                            trailing: Switch(
                              value: notificationsEnabled,
                              activeColor: KroweTheme.krowePrimaryBlob,
                              onChanged: _toggleNotifications,
                            ),
                          ),
                          _menuItem(title: 'Помощь и FAQ', onTap: () {}),
                          _menuItem(title: 'О приложении', onTap: () {}),
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: _logout,
                            icon: const Icon(Icons.logout, color: Colors.white),
                            label: const Text('Выйти'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: const BorderSide(color: Color(0x88FFFFFF)),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        );
      },
    );
  }

  static Map<String, int> _toIntMap(dynamic raw) {
    if (raw is! Map) return {};
    final out = <String, int>{};
    raw.forEach((key, value) {
      if (key is String && value is num) {
        out[key] = value.toInt();
      }
    });
    return out;
  }

  Widget _menuItem({
    required String title,
    VoidCallback? onTap,
    Widget? trailing,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                ),
                trailing ??
                    const Icon(Icons.chevron_right, color: Colors.white70),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openTasteDetails({
    required String? tasteSummary,
    required Map<String, int> likedTags,
    required Map<String, int> dislikedTags,
    required Map<String, int> likedCategories,
    required Map<String, int> dislikedCategories,
    required Map<String, int> likedColors,
    required Map<String, int> dislikedColors,
    required Map<String, int> likedSeasons,
    required Map<String, int> dislikedSeasons,
  }) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder:
          (ctx) => Container(
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF2F2E3A), Color(0xFF211F1F)],
              ),
              border: Border.all(color: const Color(0x55FFFFFF)),
            ),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            child: SafeArea(
              child: SingleChildScrollView(
                child: _tasteTab(
                  tasteSummary: tasteSummary,
                  likedTags: likedTags,
                  dislikedTags: dislikedTags,
                  likedCategories: likedCategories,
                  dislikedCategories: dislikedCategories,
                  likedColors: likedColors,
                  dislikedColors: dislikedColors,
                  likedSeasons: likedSeasons,
                  dislikedSeasons: dislikedSeasons,
                ),
              ),
            ),
          ),
    );
  }

  Widget _tasteTab({
    required String? tasteSummary,
    required Map<String, int> likedTags,
    required Map<String, int> dislikedTags,
    required Map<String, int> likedCategories,
    required Map<String, int> dislikedCategories,
    required Map<String, int> likedColors,
    required Map<String, int> dislikedColors,
    required Map<String, int> likedSeasons,
    required Map<String, int> dislikedSeasons,
  }) {
    final topLikedTags = _sortedEntries(likedTags);
    final topDislikedTags = _sortedEntries(dislikedTags);
    final topLikedCategories = _sortedEntries(likedCategories);
    final topDislikedCategories = _sortedEntries(dislikedCategories);
    final topLikedColors = _sortedEntries(likedColors);
    final topDislikedColors = _sortedEntries(dislikedColors);
    final topLikedSeasons = _sortedEntries(likedSeasons);
    final topDislikedSeasons = _sortedEntries(dislikedSeasons);

    Widget listBlock(List<MapEntry<String, int>> entries) {
      if (entries.isEmpty) {
        return const Text(
          'Пока нет данных',
          style: TextStyle(color: Colors.white70, fontSize: 13),
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children:
            entries.take(5).map((e) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  '${e.key} (${e.value})',
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                ),
              );
            }).toList(),
      );
    }

    return Container(
      padding: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Расшифровка вкуса',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            tasteSummary?.isNotEmpty == true
                ? tasteSummary!
                : 'Пройдите тест свайпов на главной вкладке, чтобы получить профиль вкуса.',
            style: const TextStyle(color: Colors.white70, fontSize: 14),
          ),
          const SizedBox(height: 14),
          _axisSection(
            title: 'Теги стиля',
            liked: listBlock(topLikedTags),
            disliked: listBlock(topDislikedTags),
          ),
          const SizedBox(height: 12),
          _axisSection(
            title: 'Категории',
            liked: listBlock(topLikedCategories),
            disliked: listBlock(topDislikedCategories),
          ),
          const SizedBox(height: 12),
          _axisSection(
            title: 'Цвета',
            liked: listBlock(topLikedColors),
            disliked: listBlock(topDislikedColors),
          ),
          const SizedBox(height: 12),
          _axisSection(
            title: 'Сезоны',
            liked: listBlock(topLikedSeasons),
            disliked: listBlock(topDislikedSeasons),
          ),
        ],
      ),
    );
  }

  Widget _axisSection({
    required String title,
    required Widget liked,
    required Widget disliked,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 15,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Чаще нравится',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        liked,
        const SizedBox(height: 10),
        const Text(
          'Чаще не нравится',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        disliked,
      ],
    );
  }

  static List<MapEntry<String, int>> _sortedEntries(Map<String, int> values) {
    final out =
        values.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return out;
  }

  static Map<String, dynamic>? _toMap(dynamic raw) {
    if (raw is Map<String, dynamic>) return raw;
    if (raw is Map) {
      return raw.map((key, value) => MapEntry(key.toString(), value));
    }
    return null;
  }
}
