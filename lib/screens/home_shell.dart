import 'package:flutter/material.dart';

import '../app.dart';
import 'chart_screen.dart';
import 'levels_screen.dart';
import 'practice_screen.dart';
import 'translate_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;

  static const _pages = [
    LevelsScreen(),
    PracticeScreen(),
    ChartScreen(),
    TranslateScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: IndexedStack(index: _tab, children: _pages),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (index) {
          AppScope.of(context).player.stop();
          FocusManager.instance.primaryFocus?.unfocus();
          setState(() => _tab = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.flag_rounded),
            label: 'Levels',
          ),
          NavigationDestination(
            icon: Icon(Icons.fitness_center_rounded),
            label: 'Practice',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_tree_rounded),
            label: 'Chart',
          ),
          NavigationDestination(
            icon: Icon(Icons.translate_rounded),
            label: 'Translate',
          ),
        ],
      ),
    );
  }
}
