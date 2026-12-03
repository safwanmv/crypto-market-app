import 'package:crytpo_research/core/theme/app_theme.dart';
import 'package:crytpo_research/core/widgets/state_views.dart';
import 'package:crytpo_research/features/coin_details/presentation/coin_detail_screen.dart';
import 'package:crytpo_research/features/market/data/coin_model.dart';
import 'package:crytpo_research/features/market/presentation/market_provider.dart';
import 'package:crytpo_research/features/watchlist/presentation/watchlist_provider.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

/// CoinGecko-inspired Watchlist screen with swipe-to-remove and + Add Coins CTA.
class WatchlistScreen extends StatelessWidget {
  const WatchlistScreen({super.key, this.onAddCoins});

  final VoidCallback? onAddCoins;

  static final _compactFormatter = NumberFormat.compact();
  static final _largePriceFormatter = NumberFormat('#,##0.00');

  String _formatPrice(double price) {
    if (price >= 1000) return '\$${_largePriceFormatter.format(price)}';
    if (price >= 1) return '\$${price.toStringAsFixed(2)}';
    if (price >= 0.01) return '\$${price.toStringAsFixed(4)}';
    return '\$${price.toStringAsFixed(6)}';
  }

  @override
  Widget build(BuildContext context) {
    final watchlist = context.watch<WatchlistProvider>();
    final market = context.watch<MarketProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: const BoxDecoration(
                color: AppTheme.card,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.star_rounded,
                size: 17,
                color: Colors.amber,
              ),
            ),
            const SizedBox(width: 10),
            const Text('Watchlist'),
          ],
        ),
        actions: [
          if (onAddCoins != null)
            IconButton(
              tooltip: 'Add coins',
              onPressed: onAddCoins,
              icon: const Icon(Icons.add_circle_outline_rounded),
            ),
        ],
      ),
      body: _buildBody(context, watchlist, market),
    );
  }

  Widget _buildBody(
    BuildContext context,
    WatchlistProvider watchlist,
    MarketProvider market,
  ) {
    if (watchlist.status == WatchlistStatus.empty) {
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const EmptyView(
            message: 'Tap the star on any coin to add it here',
            icon: Icons.star_outline_rounded,
          ),
          if (onAddCoins != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: _AddCoinsButton(onTap: onAddCoins!),
            ),
        ],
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

    final headerStyle = Theme.of(
      context,
    ).textTheme.labelSmall?.copyWith(color: Colors.white54);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
          child: Row(
            children: [
              Expanded(flex: 3, child: Text('Asset', style: headerStyle)),
              Expanded(
                flex: 3,
                child: Text(
                  'Price / 24H',
                  textAlign: TextAlign.right,
                  style: headerStyle,
                ),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  'MCap / Vol',
                  textAlign: TextAlign.right,
                  style: headerStyle,
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1, color: Colors.white10),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.only(bottom: 16),
            itemCount: savedCoins.length + (onAddCoins != null ? 1 : 0),
            separatorBuilder: (_, index) => index < savedCoins.length - 1
                ? const Divider(height: 1, color: Colors.white10)
                : const SizedBox.shrink(),
            itemBuilder: (context, index) {
              if (index == savedCoins.length) {
                return Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: _AddCoinsButton(onTap: onAddCoins!),
                );
              }

              final coin = savedCoins[index];
              return Dismissible(
                key: ValueKey(coin.symbol),
                direction: DismissDirection.endToStart,
                onDismissed: (_) => watchlist.toggle(coin.symbol),
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 24),
                  color: AppTheme.red,
                  child: const Icon(
                    Icons.delete_outline_rounded,
                    color: Colors.white,
                  ),
                ),
                child: _WatchlistRow(
                  coin: coin,
                  priceText: _formatPrice(coin.price),
                  capOrVolText:
                      '\$${_compactFormatter.format(coin.marketCap ?? coin.volume)}',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => CoinDetailScreen(coin: coin),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _WatchlistRow extends StatelessWidget {
  const _WatchlistRow({
    required this.coin,
    required this.priceText,
    required this.capOrVolText,
    required this.onTap,
  });

  final Coin coin;
  final String priceText;
  final String capOrVolText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isPositive = coin.changePercent >= 0;
    final changeColor = isPositive ? AppTheme.green : AppTheme.red;
    final textTheme = Theme.of(context).textTheme;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Expanded(
              flex: 3,
              child: Row(
                children: [
                  Hero(
                    tag: 'coin-avatar-${coin.symbol}',
                    child: CircleAvatar(
                      radius: 16,
                      backgroundColor: changeColor.withValues(alpha: 0.16),
                      child: Text(
                        coin.symbol.isNotEmpty ? coin.symbol[0] : '?',
                        style: textTheme.labelLarge?.copyWith(
                          color: changeColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      coin.symbol,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    priceText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isPositive
                            ? Icons.arrow_drop_up_rounded
                            : Icons.arrow_drop_down_rounded,
                        size: 16,
                        color: changeColor,
                      ),
                      Text(
                        '${coin.changePercent.abs().toStringAsFixed(1)}%',
                        style: textTheme.bodySmall?.copyWith(
                          color: changeColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 2,
              child: Text(
                capOrVolText,
                textAlign: TextAlign.right,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddCoinsButton extends StatelessWidget {
  const _AddCoinsButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: onTap,
        style: FilledButton.styleFrom(
          backgroundColor: AppTheme.primary,
          foregroundColor: Colors.black,
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        icon: const Icon(Icons.add_rounded, size: 20),
        label: const Text(
          'Add Coins',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}
