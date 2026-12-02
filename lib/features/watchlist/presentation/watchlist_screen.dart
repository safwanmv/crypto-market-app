import 'package:crytpo_research/core/theme/app_theme.dart';
import 'package:crytpo_research/core/widgets/state_views.dart';
import 'package:crytpo_research/features/coin_details/presentation/coin_detail_screen.dart';
import 'package:crytpo_research/features/market/data/coin_model.dart';
import 'package:crytpo_research/features/market/presentation/coin_tile.dart';
import 'package:crytpo_research/features/market/presentation/market_provider.dart';
import 'package:crytpo_research/features/watchlist/presentation/watchlist_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Displays saved watchlist coins joined with live MarketProvider data.
class WatchlistScreen extends StatelessWidget {
  const WatchlistScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final watchlist = context.watch<WatchlistProvider>();
    final market = context.watch<MarketProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Watchlist')),
      body: _buildBody(context, watchlist, market),
    );
  }

  Widget _buildBody(
    BuildContext context,
    WatchlistProvider watchlist,
    MarketProvider market,
  ) {
    if (watchlist.status == WatchlistStatus.empty) {
      return const EmptyView(
        message: 'Tap the star on any coin to add it here',
        icon: Icons.star_outline_rounded,
      );
    }

    return switch (market.status) {
      MarketStatus.loading => const ShimmerList(),
      MarketStatus.error => ErrorView(
        onRetry: () => market.load(),
        message: market.errorMessage ?? 'Unable to load market data.',
      ),
      MarketStatus.empty => const EmptyView(
        message: 'No market data available.',
      ),
      MarketStatus.success => _buildList(context, watchlist, market.all),
    };
  }

  Widget _buildList(
    BuildContext context,
    WatchlistProvider watchlist,
    List<Coin> allCoins,
  ) {
    final bySymbol = {for (final coin in allCoins) coin.symbol: coin};
    final savedCoins = watchlist.symbols
        .map((symbol) => bySymbol[symbol])
        .whereType<Coin>()
        .toList();

    if (savedCoins.isEmpty) {
      return const EmptyView(
        message: 'Tap the star on any coin to add it here',
        icon: Icons.star_outline_rounded,
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      itemCount: savedCoins.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final coin = savedCoins[index];
        return Dismissible(
          key: ValueKey(coin.symbol),
          direction: DismissDirection.endToStart,
          onDismissed: (_) => watchlist.toggle(coin.symbol),
          background: Container(
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 20),
            decoration: BoxDecoration(
              color: AppTheme.red.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.delete_outline_rounded,
              color: AppTheme.red,
            ),
          ),
          child: CoinTile(
            coin: coin,
            rank: index + 1,
            isWatchlisted: true,
            onToggleWatchlist: () => watchlist.toggle(coin.symbol),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => CoinDetailScreen(coin: coin),
              ),
            ),
          ),
        );
      },
    );
  }
}

