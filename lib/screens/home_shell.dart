import 'package:flutter/material.dart';

import 'exercises_screen.dart';
import 'history_screen.dart';
import 'more_screen.dart';
import 'today_screen.dart';
import '../l10n/l10n.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: const [
          TodayScreen(),
          HistoryScreen(),
          ExercisesScreen(),
          MoreScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: [
          NavigationDestination(icon: Icon(Icons.fitness_center), label: t('Workout')),
          NavigationDestination(icon: Icon(Icons.history), label: t('History')),
          NavigationDestination(icon: Icon(Icons.show_chart), label: t('Progress')),
          NavigationDestination(icon: Icon(Icons.more_horiz), label: t('More')),
        ],
      ),
    );
  }
}
