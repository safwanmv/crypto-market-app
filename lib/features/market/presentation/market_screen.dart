import 'package:crytpo_research/core/theme/app_theme.dart';
import 'package:crytpo_research/core/widgets/state_views.dart';
import 'package:crytpo_research/features/coin_details/presentation/coin_detail_screen.dart';
import 'package:crytpo_research/features/market/presentation/coin_tile.dart';
import 'package:crytpo_research/features/market/presentation/market_provider.dart';
import 'package:crytpo_research/features/watchlist/presentation/watchlist_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Main market screen with search, filter chips, sort menu, and pull-to-refresh.
class MarketScreen extends StatefulWidget {
  const MarketScreen({super.key});

  @override
  State<MarketScreen> createState() => _MarketScreenState();
}

class _MarketScreenState extends State<MarketScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _sortLabel(MarketSort sort) => switch (sort) {
    MarketSort.volume => 'Volume',
    MarketSort.marketCap => 'Market Cap',
    MarketSort.price => 'Price',
    MarketSort.change => '24h Change',
  };

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MarketProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Crypto Market'),
        actions: [
          PopupMenuButton<MarketSort>(
            tooltip: 'Sort coins',
            icon: const Icon(Icons.sort_rounded),
            initialValue: provider.sort,
            onSelected: provider.setSort,
            itemBuilder: (_) => MarketSort.values
                .map(
                  (sort) => PopupMenuItem(
                    value: sort,
                    child: Row(
                      children: [
                        Icon(
                          Icons.check_rounded,
                          size: 18,
                          color: provider.sort == sort
                              ? AppTheme.green
                              : Colors.transparent,
                        ),
                        const SizedBox(width: 8),
                        Text(_sortLabel(sort)),
                      ],
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              controller: _searchController,
              onChanged: (value) {
                setState(() {});
                provider.search(value);
              },
              decoration: InputDecoration(
                hintText: 'Search symbol (e.g. BTC, ETH)...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                          provider.search('');
                        },
                      )
                    : null,
                filled: true,
                fillColor: AppTheme.card,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                _FilterChip(
                  label: 'All',
                  selected: provider.filter == MarketFilter.all,
                  onSelected: () => provider.setFilter(MarketFilter.all),
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: 'Gainers',
                  selected: provider.filter == MarketFilter.gainers,
                  onSelected: () => provider.setFilter(MarketFilter.gainers),
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: 'Losers',
                  selected: provider.filter == MarketFilter.losers,
                  onSelected: () => provider.setFilter(MarketFilter.losers),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(child: _buildBody(provider)),
        ],
      ),
    );
  }

  Widget _buildBody(MarketProvider provider) {
    return switch (provider.status) {
      MarketStatus.loading => const ShimmerList(),
      MarketStatus.error => ErrorView(
        onRetry: () => provider.load(),
        message: provider.errorMessage ?? 'Unable to load market data.',
      ),
      MarketStatus.empty => const EmptyView(message: 'No coins available.'),
      MarketStatus.success => _buildList(provider),
    };
  }

  Widget _buildList(MarketProvider provider) {
    final coins = provider.coins;
    final watchlist = context.watch<WatchlistProvider>();

    if (coins.isEmpty) {
      return const EmptyView(
        message: 'No coins match your search',
        icon: Icons.search_off_rounded,
      );
    }

    return RefreshIndicator(
      onRefresh: () => provider.load(silent: true),
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        itemCount: coins.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (_, index) {
          final coin = coins[index];
          return CoinTile(
            coin: coin,
            rank: index + 1,
            isWatchlisted: watchlist.contains(coin.symbol),
            onToggleWatchlist: () => watchlist.toggle(coin.symbol),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => CoinDetailScreen(coin: coin),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelected(),
      selectedColor: AppTheme.green.withValues(alpha: 0.2),
      labelStyle: TextStyle(
        color: selected ? AppTheme.green : Colors.white70,
        fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
      ),
    );
  }
}

