import 'package:crytpo_research/core/theme/app_theme.dart';
import 'package:crytpo_research/features/market/presentation/market_screen.dart';
import 'package:crytpo_research/features/statistics/presentation/statistics_screen.dart';
import 'package:crytpo_research/features/watchlist/presentation/watchlist_screen.dart';
import 'package:flutter/material.dart';

/// Root application widget with dark theme and bottom-navigation shell.
class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Crypto Market',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      home: const _AppShell(),
    );
  }
}

class _AppShell extends StatefulWidget {
  const _AppShell();

  @override
  State<_AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<_AppShell> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    // Keeps tab scroll positions and state alive across tab switches.
    final tabs = [
      const MarketScreen(),
      const StatisticsScreen(),
      WatchlistScreen(onAddCoins: () => setState(() => _currentIndex = 0)),
    ];

    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: tabs),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) => setState(() => _currentIndex = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.candlestick_chart_outlined),
            selectedIcon: Icon(Icons.candlestick_chart),
            label: 'Market',
          ),
          NavigationDestination(
            icon: Icon(Icons.pie_chart_outline),
            selectedIcon: Icon(Icons.pie_chart),
            label: 'Stats',
          ),
          NavigationDestination(
            icon: Icon(Icons.star_outline_rounded),
            selectedIcon: Icon(Icons.star_rounded),
            label: 'Watchlist',
          ),
        ],
      ),
    );
  }
}
