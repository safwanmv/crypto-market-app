import 'package:crytpo_research/core/theme/app_theme.dart';
import 'package:crytpo_research/core/widgets/state_views.dart';
import 'package:crytpo_research/features/coin_details/presentation/coin_detail_screen.dart';
import 'package:crytpo_research/features/market/data/coin_model.dart';
import 'package:crytpo_research/features/market/presentation/market_provider.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

/// Displays aggregated market metrics derived locally from MarketProvider.all.
class StatisticsScreen extends StatelessWidget {
  const StatisticsScreen({super.key});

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
    final provider = context.watch<MarketProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Market Statistics')),
      body: switch (provider.status) {
        MarketStatus.loading => const ShimmerList(),
        MarketStatus.error => ErrorView(
          onRetry: () => provider.load(),
          message: provider.errorMessage ?? 'Unable to load market data.',
        ),
        MarketStatus.empty => const EmptyView(
          message: 'No market data available.',
        ),
        MarketStatus.success => _buildContent(context, provider),
      },
    );
  }

  Widget _buildContent(BuildContext context, MarketProvider provider) {
    final coins = provider.all;
    final textTheme = Theme.of(context).textTheme;

    var totalMarketCap = 0.0;
    var totalVolume = 0.0;
    var btcCap = 0.0;
    var ethCap = 0.0;

    for (final coin in coins) {
      totalVolume += coin.volume;
      final cap = coin.marketCap;
      if (cap != null) {
        totalMarketCap += cap;
        if (coin.symbol == 'BTC') btcCap = cap;
        if (coin.symbol == 'ETH') ethCap = cap;
      }
    }

    final btcDom = totalMarketCap > 0 ? (btcCap / totalMarketCap) * 100 : 0.0;
    final ethDom = totalMarketCap > 0 ? (ethCap / totalMarketCap) * 100 : 0.0;
    final otherDom = (100.0 - btcDom - ethDom).clamp(0.0, 100.0);

    final byChangeDesc = List<Coin>.from(coins)
      ..sort((a, b) => b.changePercent.compareTo(a.changePercent));
    final topGainers = byChangeDesc.take(3).toList();
    final topLosers = byChangeDesc.reversed.take(3).toList();

    return RefreshIndicator(
      onRefresh: () => provider.load(silent: true),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Top 100 by volume',
              style: textTheme.bodySmall?.copyWith(color: Colors.white54),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _SummaryCard(
                    label: 'Total Market Cap',
                    value: '\$${_compactFormatter.format(totalMarketCap)}',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _SummaryCard(
                    label: 'Total 24h Volume',
                    value: '\$${_compactFormatter.format(totalVolume)}',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _DominanceCard(
              btcDom: btcDom,
              ethDom: ethDom,
              otherDom: otherDom,
            ),
            const SizedBox(height: 20),
            Text(
              'Top 3 Gainers',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            ...topGainers.map(
              (coin) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _MoverTile(
                  coin: coin,
                  priceText: _formatPrice(coin.price),
                  onTap: () => _openDetails(context, coin),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Top 3 Losers',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            ...topLosers.map(
              (coin) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _MoverTile(
                  coin: coin,
                  priceText: _formatPrice(coin.price),
                  onTap: () => _openDetails(context, coin),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openDetails(BuildContext context, Coin coin) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => CoinDetailScreen(coin: coin)),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodySmall?.copyWith(color: Colors.white54),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}

class _DominanceCard extends StatelessWidget {
  const _DominanceCard({
    required this.btcDom,
    required this.ethDom,
    required this.otherDom,
  });

  final double btcDom;
  final double ethDom;
  final double otherDom;

  static const _btcColor = Colors.amber;
  static const _ethColor = Color(0xFF627EEA);
  static const _otherColor = Colors.white24;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final btcFlex = (btcDom * 10).round().clamp(1, 1000);
    final ethFlex = (ethDom * 10).round().clamp(1, 1000);
    final otherFlex = (otherDom * 10).round().clamp(1, 1000);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Market Dominance',
            style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: SizedBox(
              height: 12,
              child: Row(
                children: [
                  Expanded(
                    flex: btcFlex,
                    child: Container(color: _btcColor),
                  ),
                  Expanded(
                    flex: ethFlex,
                    child: Container(color: _ethColor),
                  ),
                  Expanded(
                    flex: otherFlex,
                    child: Container(color: _otherColor),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 16,
            runSpacing: 6,
            children: [
              _LegendDot(
                color: _btcColor,
                label: 'BTC ${btcDom.toStringAsFixed(1)}%',
              ),
              _LegendDot(
                color: _ethColor,
                label: 'ETH ${ethDom.toStringAsFixed(1)}%',
              ),
              _LegendDot(
                color: _otherColor,
                label: 'Others ${otherDom.toStringAsFixed(1)}%',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Colors.white70,
          ),
        ),
      ],
    );
  }
}

class _MoverTile extends StatelessWidget {
  const _MoverTile({
    required this.coin,
    required this.priceText,
    required this.onTap,
  });

  final Coin coin;
  final String priceText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isPositive = coin.changePercent >= 0;
    final color = isPositive ? AppTheme.green : AppTheme.red;
    final textTheme = Theme.of(context).textTheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppTheme.card,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: color.withValues(alpha: 0.16),
              child: Text(
                coin.symbol.isNotEmpty ? coin.symbol[0] : '?',
                style: textTheme.labelMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                coin.symbol,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Text(
              priceText,
              style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
            ),
            const SizedBox(width: 12),
            Text(
              '${isPositive ? '+' : ''}${coin.changePercent.toStringAsFixed(2)}%',
              style: textTheme.bodyMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

