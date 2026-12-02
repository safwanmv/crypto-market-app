import 'package:crytpo_research/core/theme/app_theme.dart';
import 'package:crytpo_research/core/widgets/state_views.dart';
import 'package:crytpo_research/features/coin_details/data/chart_data_source.dart';
import 'package:crytpo_research/features/coin_details/data/chart_repository.dart';
import 'package:crytpo_research/features/coin_details/presentation/coin_detail_provider.dart';
import 'package:crytpo_research/features/market/data/coin_model.dart';
import 'package:crytpo_research/features/watchlist/presentation/watchlist_provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';

/// Displays coin price header, interactive fl_chart, timeframe chips, and key stats.
class CoinDetailScreen extends StatelessWidget {
  const CoinDetailScreen({super.key, required this.coin});

  final Coin coin;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<CoinDetailProvider>(
      create: (ctx) =>
          CoinDetailProvider(ctx.read<ChartRepository>())..load(coin.symbol),
      child: _CoinDetailView(coin: coin),
    );
  }
}

class _CoinDetailView extends StatelessWidget {
  const _CoinDetailView({required this.coin});

  final Coin coin;

  static final _largePriceFormatter = NumberFormat('#,##0.00');
  static final _compactFormatter = NumberFormat.compact();
  static final _tooltipDateFormatter = DateFormat('MMM d, HH:mm');

  String _formatPrice(double price) {
    if (price >= 1000) return '\$${_largePriceFormatter.format(price)}';
    if (price >= 1) return '\$${price.toStringAsFixed(2)}';
    if (price >= 0.01) return '\$${price.toStringAsFixed(4)}';
    return '\$${price.toStringAsFixed(6)}';
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CoinDetailProvider>();
    final watchlist = context.watch<WatchlistProvider>();
    final isWatchlisted = watchlist.contains(coin.symbol);
    final isPositive = coin.changePercent >= 0;
    final changeColor = isPositive ? AppTheme.green : AppTheme.red;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Hero(
              tag: 'coin-avatar-${coin.symbol}',
              child: CircleAvatar(
                radius: 14,
                backgroundColor: changeColor.withValues(alpha: 0.16),
                child: Text(
                  coin.symbol.isNotEmpty ? coin.symbol[0] : '?',
                  style: textTheme.labelMedium?.copyWith(
                    color: changeColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(coin.symbol),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () => watchlist.toggle(coin.symbol),
            icon: Icon(
              isWatchlisted ? Icons.star_rounded : Icons.star_outline_rounded,
              color: isWatchlisted ? Colors.amber : Colors.white54,
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _formatPrice(coin.price),
              style: textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(
                  isPositive
                      ? Icons.arrow_drop_up_rounded
                      : Icons.arrow_drop_down_rounded,
                  color: changeColor,
                  size: 22,
                ),
                Text(
                  '${coin.changePercent.abs().toStringAsFixed(2)}% (24h)',
                  style: textTheme.bodyMedium?.copyWith(
                    color: changeColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(height: 220, child: _buildChart(provider)),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: ChartRange.values.map((range) {
                final selected = provider.range == range;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ChoiceChip(
                      label: SizedBox(
                        width: double.infinity,
                        child: Text(range.label, textAlign: TextAlign.center),
                      ),
                      selected: selected,
                      onSelected: (_) => provider.load(coin.symbol, range),
                      selectedColor: AppTheme.green.withValues(alpha: 0.2),
                      labelStyle: TextStyle(
                        color: selected ? AppTheme.green : Colors.white70,
                        fontWeight: selected
                            ? FontWeight.w600
                            : FontWeight.normal,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
            Text(
              'Market Stats',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            _StatsGrid(
              items: [
                _StatItem('Price', _formatPrice(coin.price)),
                _StatItem('24h High', _formatPrice(coin.high)),
                _StatItem('24h Low', _formatPrice(coin.low)),
                _StatItem(
                  '24h Volume',
                  '\$${_compactFormatter.format(coin.volume)}',
                ),
                _StatItem(
                  'Market Cap',
                  coin.marketCap != null
                      ? '\$${_compactFormatter.format(coin.marketCap)}'
                      : '-',
                ),
                _StatItem(
                  'Circulating Supply',
                  coin.circulatingSupply != null
                      ? _compactFormatter.format(coin.circulatingSupply)
                      : '-',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChart(CoinDetailProvider provider) {
    return switch (provider.status) {
      ChartStatus.loading => Shimmer.fromColors(
        baseColor: AppTheme.card,
        highlightColor: const Color(0xFF242A35),
        child: Container(
          decoration: BoxDecoration(
            color: AppTheme.card,
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      ChartStatus.error => ErrorView(
        onRetry: () => provider.load(coin.symbol),
        message: provider.errorMessage ?? 'Failed to load chart.',
      ),
      ChartStatus.empty => const EmptyView(message: 'No chart data available.'),
      ChartStatus.success => _PriceLineChart(
        points: provider.points,
        formatPrice: _formatPrice,
        dateFormatter: _tooltipDateFormatter,
      ),
    };
  }
}

class _PriceLineChart extends StatelessWidget {
  const _PriceLineChart({
    required this.points,
    required this.formatPrice,
    required this.dateFormatter,
  });

  final List<ChartPoint> points;
  final String Function(double) formatPrice;
  final DateFormat dateFormatter;

  @override
  Widget build(BuildContext context) {
    final isUptrend = points.last.price >= points.first.price;
    final lineColor = isUptrend ? AppTheme.green : AppTheme.red;
    final spots = [
      for (var i = 0; i < points.length; i++)
        FlSpot(i.toDouble(), points[i].price),
    ];

    return LineChart(
      LineChartData(
        gridData: const FlGridData(show: false),
        titlesData: const FlTitlesData(show: false),
        borderData: FlBorderData(show: false),
        lineTouchData: LineTouchData(
          handleBuiltInTouches: true,
          getTouchedSpotIndicator: (_, spotIndexes) => spotIndexes
              .map(
                (_) => TouchedSpotIndicatorData(
                  const FlLine(
                    color: Colors.white38,
                    strokeWidth: 1,
                    dashArray: [4, 4],
                  ),
                  FlDotData(
                    show: true,
                    getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                      radius: 4,
                      color: lineColor,
                      strokeWidth: 2,
                      strokeColor: Colors.white,
                    ),
                  ),
                ),
              )
              .toList(),
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) => AppTheme.card,
            getTooltipItems: (touchedSpots) => touchedSpots.map((spot) {
              final point = points[spot.spotIndex];
              return LineTooltipItem(
                '${formatPrice(point.price)}\n',
                const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
                children: [
                  TextSpan(
                    text: dateFormatter.format(point.time),
                    style: const TextStyle(
                      color: Colors.white60,
                      fontWeight: FontWeight.normal,
                      fontSize: 11,
                    ),
                  ),
                ],
              );
            }).toList(),
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            curveSmoothness: 0.2,
            color: lineColor,
            barWidth: 2,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  lineColor.withValues(alpha: 0.28),
                  lineColor.withValues(alpha: 0.0),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatItem {
  const _StatItem(this.label, this.value);

  final String label;
  final String value;
}

class _StatsGrid extends StatelessWidget {
  const _StatsGrid({required this.items});

  final List<_StatItem> items;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 2.2,
      ),
      itemBuilder: (_, index) {
        final item = items[index];
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: AppTheme.card,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodySmall?.copyWith(color: Colors.white54),
              ),
              const SizedBox(height: 4),
              Text(
                item.value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

