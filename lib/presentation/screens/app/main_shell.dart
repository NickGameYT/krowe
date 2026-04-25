import 'package:flutter/material.dart';

import '../../theme/krowe_theme.dart';
import 'capsules_tab.dart';
import 'main_swipe_tab.dart';
import 'profile_tab.dart';
import 'wardrobe_tab.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  final _tabs = const [
    MainSwipeTab(),
    WardrobeTab(),
    CapsulesTab(),
    ProfileTab(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF211F1F),
      body: IndexedStack(index: _index, children: _tabs),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Color(0xFF201E1E),
          border: Border(top: BorderSide(color: Color(0x33000000))),
        ),
        child: BottomNavigationBar(
          type: BottomNavigationBarType.fixed,
          elevation: 0,
          backgroundColor: Colors.transparent,
          selectedItemColor: KroweTheme.krowePrimaryBlob,
          unselectedItemColor: Colors.white54,
          selectedIconTheme: const IconThemeData(size: 26),
          unselectedIconTheme: const IconThemeData(size: 24),
          currentIndex: _index,
          onTap: (v) => setState(() => _index = v),
          showSelectedLabels: false,
          showUnselectedLabels: false,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.auto_awesome),
              label: 'Главная',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.checkroom),
              label: 'Гардероб',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.grid_view_rounded),
              label: 'Капсулы',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person),
              label: 'Профиль',
            ),
          ],
        ),
      ),
    );
  }
}

