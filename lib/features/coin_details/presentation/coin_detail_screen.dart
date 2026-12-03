import 'package:crytpo_research/core/theme/app_theme.dart';
import 'package:crytpo_research/core/widgets/state_views.dart';
import 'package:crytpo_research/features/coin_details/data/chart_data_source.dart';
import 'package:crytpo_research/features/coin_details/data/chart_repository.dart';
import 'package:crytpo_research/features/coin_details/presentation/coin_detail_provider.dart';
import 'package:crytpo_research/features/market/data/coin_model.dart';
import 'package:crytpo_research/features/watchlist/presentation/watchlist_provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';

enum _ChartMetric { price, marketCap }

enum _ChartType { line, candle }

/// CoinGecko-inspired coin details screen with Line/Candlestick & Price/Market Cap toggles.
class CoinDetailScreen extends StatelessWidget {
  const CoinDetailScreen({super.key, required this.coin, this.rank});

  final Coin coin;
  final int? rank;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<CoinDetailProvider>(
      create: (ctx) =>
          CoinDetailProvider(ctx.read<ChartRepository>())..load(coin.symbol),
      child: _CoinDetailView(coin: coin, rank: rank),
    );
  }
}

class _CoinDetailView extends StatefulWidget {
  const _CoinDetailView({required this.coin, this.rank});

  final Coin coin;
  final int? rank;

  @override
  State<_CoinDetailView> createState() => _CoinDetailViewState();
}

class _CoinDetailViewState extends State<_CoinDetailView> {
  static final _largePriceFormatter = NumberFormat('#,##0.00');
  static final _compactFormatter = NumberFormat.compact();
  static final _tooltipDateFormatter = DateFormat('MMM d, HH:mm');

  _ChartMetric _metric = _ChartMetric.price;
  _ChartType _chartType = _ChartType.line;

  String _formatValue(double value) {
    if (_metric == _ChartMetric.marketCap) {
      return '\$${_compactFormatter.format(value)}';
    }
    if (value >= 1000) return '\$${_largePriceFormatter.format(value)}';
    if (value >= 1) return '\$${value.toStringAsFixed(2)}';
    if (value >= 0.01) return '\$${value.toStringAsFixed(4)}';
    return '\$${value.toStringAsFixed(6)}';
  }

  String _formatPrice(double price) {
    if (price >= 1000) return '\$${_largePriceFormatter.format(price)}';
    if (price >= 1) return '\$${price.toStringAsFixed(2)}';
    if (price >= 0.01) return '\$${price.toStringAsFixed(4)}';
    return '\$${price.toStringAsFixed(6)}';
  }

  List<ChartPoint> _scaledPoints(List<ChartPoint> raw) {
    final supply = widget.coin.circulatingSupply;
    if (_metric == _ChartMetric.price || supply == null) return raw;
    return raw
        .map(
          (p) => ChartPoint(
            time: p.time,
            price: p.price * supply,
            open: p.open * supply,
            high: p.high * supply,
            low: p.low * supply,
          ),
        )
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final coin = widget.coin;
    final provider = context.watch<CoinDetailProvider>();
    final watchlist = context.watch<WatchlistProvider>();
    final isWatchlisted = watchlist.contains(coin.symbol);
    final isPositive = coin.changePercent >= 0;
    final changeColor = isPositive ? AppTheme.green : AppTheme.red;
    final textTheme = Theme.of(context).textTheme;
    final hasSupply = coin.circulatingSupply != null;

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
            if (widget.rank != null) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppTheme.card,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '#${widget.rank}',
                  style: textTheme.labelSmall?.copyWith(color: Colors.white70),
                ),
              ),
            ],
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
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              runSpacing: 4,
              children: [
                Text(
                  _formatPrice(coin.price),
                  style: textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isPositive
                          ? Icons.arrow_drop_up_rounded
                          : Icons.arrow_drop_down_rounded,
                      color: changeColor,
                      size: 22,
                    ),
                    Text(
                      '${coin.changePercent.abs().toStringAsFixed(2)}% (24H)',
                      style: textTheme.bodyMedium?.copyWith(
                        color: changeColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                _SegmentedToggle(
                  children: [
                    _SegmentOption(
                      label: 'Price',
                      selected: _metric == _ChartMetric.price,
                      onTap: () => setState(() => _metric = _ChartMetric.price),
                    ),
                    _SegmentOption(
                      label: 'Market Cap',
                      selected: _metric == _ChartMetric.marketCap,
                      enabled: hasSupply,
                      onTap: hasSupply
                          ? () => setState(() {
                              _metric = _ChartMetric.marketCap;
                              _chartType = _ChartType.line;
                            })
                          : null,
                    ),
                  ],
                ),
                if (_metric == _ChartMetric.price) ...[
                  const SizedBox(width: 10),
                  _SegmentedToggle(
                    children: [
                      _SegmentIconOption(
                        icon: Icons.show_chart_rounded,
                        selected: _chartType == _ChartType.line,
                        onTap: () =>
                            setState(() => _chartType = _ChartType.line),
                      ),
                      _SegmentIconOption(
                        icon: Icons.candlestick_chart_rounded,
                        selected: _chartType == _ChartType.candle,
                        onTap: () =>
                            setState(() => _chartType = _ChartType.candle),
                      ),
                    ],
                  ),
                ],
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(height: 230, child: _buildChart(provider)),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppTheme.card,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: ChartRange.values.map((range) {
                  final selected = provider.range == range;
                  return Expanded(
                    child: GestureDetector(
                      onTap: () => provider.load(coin.symbol, range),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: selected
                              ? Colors.white.withValues(alpha: 0.1)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          range.label,
                          textAlign: TextAlign.center,
                          style: textTheme.labelMedium?.copyWith(
                            color: selected ? Colors.white : Colors.white54,
                            fontWeight: selected
                                ? FontWeight.w600
                                : FontWeight.normal,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 16),
            _DayRangeBar(
              low: coin.low,
              high: coin.high,
              current: coin.price,
              formatPrice: _formatPrice,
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
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Demo mode: Buying crypto is not enabled.'),
                  duration: Duration(seconds: 2),
                ),
              );
            },
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.primary,
              foregroundColor: Colors.black,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text(
              'Buy Cryptocurrency',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
          ),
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
        onRetry: () => provider.load(widget.coin.symbol),
        message: provider.errorMessage ?? 'Failed to load chart.',
      ),
      ChartStatus.empty => const EmptyView(message: 'No chart data available.'),
      ChartStatus.success => () {
        final points = _scaledPoints(provider.points);
        if (_metric == _ChartMetric.price && _chartType == _ChartType.candle) {
          return _CandlestickChart(
            points: points,
            range: provider.range,
            formatValue: _formatValue,
            dateFormatter: _tooltipDateFormatter,
          );
        }
        return _PriceLineChart(
          points: points,
          range: provider.range,
          formatValue: _formatValue,
          dateFormatter: _tooltipDateFormatter,
        );
      }(),
    };
  }
}

class _SegmentedToggle extends StatelessWidget {
  const _SegmentedToggle({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: children),
    );
  }
}

class _SegmentOption extends StatelessWidget {
  const _SegmentOption({
    required this.label,
    required this.selected,
    this.enabled = true,
    this.onTap,
  });

  final String label;
  final bool selected;
  final bool enabled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? Colors.white.withValues(alpha: 0.12)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(7),
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: !enabled
                ? Colors.white24
                : (selected ? Colors.white : Colors.white54),
            fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}

class _SegmentIconOption extends StatelessWidget {
  const _SegmentIconOption({
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: selected
              ? Colors.white.withValues(alpha: 0.12)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(7),
        ),
        child: Icon(
          icon,
          size: 18,
          color: selected ? Colors.white : Colors.white54,
        ),
      ),
    );
  }
}

class _PriceLineChart extends StatelessWidget {
  const _PriceLineChart({
    required this.points,
    required this.range,
    required this.formatValue,
    required this.dateFormatter,
  });

  final List<ChartPoint> points;
  final ChartRange range;
  final String Function(double) formatValue;
  final DateFormat dateFormatter;

  static final _compactPrice = NumberFormat.compact();

  @override
  Widget build(BuildContext context) {
    final isUptrend = points.last.price >= points.first.price;
    final lineColor = isUptrend ? AppTheme.green : AppTheme.red;
    final spots = [
      for (var i = 0; i < points.length; i++)
        FlSpot(i.toDouble(), points[i].price),
    ];

    final timeFormat =
        range == ChartRange.oneHour || range == ChartRange.oneDay
        ? DateFormat('HH:mm')
        : DateFormat('MMM d');

    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (_) => const FlLine(
            color: Colors.white10,
            strokeWidth: 1,
            dashArray: [4, 4],
          ),
        ),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 54,
              getTitlesWidget: (value, meta) {
                if (value == meta.min || value == meta.max) {
                  return const SizedBox.shrink();
                }
                final label = value >= 1000
                    ? '\$${_compactPrice.format(value)}'
                    : formatValue(value);
                return Text(
                  label,
                  style: const TextStyle(color: Colors.white38, fontSize: 10),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 22,
              interval: (points.length / 4).clamp(1, 100).toDouble(),
              getTitlesWidget: (value, _) {
                final idx = value.round();
                if (idx < 0 || idx >= points.length) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    timeFormat.format(points[idx].time),
                    style: const TextStyle(color: Colors.white38, fontSize: 10),
                  ),
                );
              },
            ),
          ),
        ),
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
                '${formatValue(point.price)}\n',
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

/// Interactive OHLC candlestick chart rendered with CustomPainter.
class _CandlestickChart extends StatefulWidget {
  const _CandlestickChart({
    required this.points,
    required this.range,
    required this.formatValue,
    required this.dateFormatter,
  });

  final List<ChartPoint> points;
  final ChartRange range;
  final String Function(double) formatValue;
  final DateFormat dateFormatter;

  @override
  State<_CandlestickChart> createState() => _CandlestickChartState();
}

class _CandlestickChartState extends State<_CandlestickChart> {
  static const double _leftAxisWidth = 54;
  static const double _bottomAxisHeight = 22;
  static final _compactPrice = NumberFormat.compact();

  int? _touchedIndex;

  void _updateTouch(Offset localPos, double chartWidth) {
    if (widget.points.isEmpty || chartWidth <= 0) return;
    final x = (localPos.dx - _leftAxisWidth).clamp(0.0, chartWidth);
    final idx = ((x / chartWidth) * (widget.points.length - 1))
        .round()
        .clamp(0, widget.points.length - 1);
    if (idx != _touchedIndex) {
      setState(() => _touchedIndex = idx);
    }
  }

  @override
  Widget build(BuildContext context) {
    final points = widget.points;
    if (points.isEmpty) return const SizedBox.shrink();

    var minLow = points.first.low;
    var maxHigh = points.first.high;
    for (final p in points) {
      if (p.low < minLow) minLow = p.low;
      if (p.high > maxHigh) maxHigh = p.high;
    }

    final timeFormat =
        widget.range == ChartRange.oneHour || widget.range == ChartRange.oneDay
        ? DateFormat('HH:mm')
        : DateFormat('MMM d');

    return LayoutBuilder(
      builder: (context, constraints) {
        final chartWidth = constraints.maxWidth - _leftAxisWidth;
        final touched = _touchedIndex != null ? points[_touchedIndex!] : null;

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) => _updateTouch(d.localPosition, chartWidth),
          onHorizontalDragStart: (d) =>
              _updateTouch(d.localPosition, chartWidth),
          onHorizontalDragUpdate: (d) =>
              _updateTouch(d.localPosition, chartWidth),
          onHorizontalDragEnd: (_) => setState(() => _touchedIndex = null),
          onTapUp: (_) => setState(() => _touchedIndex = null),
          child: Stack(
            children: [
              CustomPaint(
                size: Size(constraints.maxWidth, constraints.maxHeight),
                painter: _CandlePainter(
                  points: points,
                  minLow: minLow,
                  maxHigh: maxHigh,
                  leftAxisWidth: _leftAxisWidth,
                  bottomAxisHeight: _bottomAxisHeight,
                  touchedIndex: _touchedIndex,
                  timeFormat: timeFormat,
                  formatAxisPrice: (v) => v >= 1000
                      ? '\$${_compactPrice.format(v)}'
                      : widget.formatValue(v),
                ),
              ),
              if (touched != null)
                Positioned(
                  left: _leftAxisWidth + 8,
                  top: 4,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.card.withValues(alpha: 0.95),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: Text(
                      '${widget.dateFormatter.format(touched.time)}\n'
                      'O ${widget.formatValue(touched.open)}  '
                      'H ${widget.formatValue(touched.high)}\n'
                      'L ${widget.formatValue(touched.low)}  '
                      'C ${widget.formatValue(touched.price)}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        height: 1.35,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _CandlePainter extends CustomPainter {
  _CandlePainter({
    required this.points,
    required this.minLow,
    required this.maxHigh,
    required this.leftAxisWidth,
    required this.bottomAxisHeight,
    required this.touchedIndex,
    required this.timeFormat,
    required this.formatAxisPrice,
  });

  final List<ChartPoint> points;
  final double minLow;
  final double maxHigh;
  final double leftAxisWidth;
  final double bottomAxisHeight;
  final int? touchedIndex;
  final DateFormat timeFormat;
  final String Function(double) formatAxisPrice;

  @override
  void paint(Canvas canvas, Size size) {
    final chartW = size.width - leftAxisWidth;
    final chartH = size.height - bottomAxisHeight;
    if (chartW <= 0 || chartH <= 0) return;

    final range = (maxHigh - minLow) == 0 ? 1.0 : (maxHigh - minLow);
    double toY(double price) => chartH - ((price - minLow) / range) * chartH;

    final gridPaint = Paint()
      ..color = Colors.white10
      ..strokeWidth = 1;
    final textPainter = TextPainter(textDirection: TextDirection.ltr);

    // Draw 4 horizontal grid lines and left price labels.
    for (var i = 0; i <= 3; i++) {
      final frac = i / 3;
      final y = chartH * frac;
      canvas.drawLine(Offset(leftAxisWidth, y), Offset(size.width, y), gridPaint);

      final price = maxHigh - (range * frac);
      textPainter.text = TextSpan(
        text: formatAxisPrice(price),
        style: const TextStyle(color: Colors.white38, fontSize: 10),
      );
      textPainter.layout(maxWidth: leftAxisWidth - 4);
      textPainter.paint(canvas, Offset(0, (y - 6).clamp(0, chartH - 12)));
    }

    // Draw 4 bottom time labels.
    for (var i = 0; i < 4; i++) {
      final idx = ((i / 3) * (points.length - 1)).round();
      final x = leftAxisWidth + (idx / points.length) * chartW;
      textPainter.text = TextSpan(
        text: timeFormat.format(points[idx].time),
        style: const TextStyle(color: Colors.white38, fontSize: 10),
      );
      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(x.clamp(leftAxisWidth, size.width - textPainter.width), chartH + 6),
      );
    }

    // Draw candles.
    final slotW = chartW / points.length;
    final bodyW = (slotW * 0.62).clamp(1.5, 8.0);
    final wickPaint = Paint()..strokeWidth = 1;
    final bodyPaint = Paint()..style = PaintingStyle.fill;

    for (var i = 0; i < points.length; i++) {
      final p = points[i];
      final isBull = p.price >= p.open;
      final color = isBull ? AppTheme.green : AppTheme.red;
      final centerX = leftAxisWidth + (i + 0.5) * slotW;

      wickPaint.color = color;
      canvas.drawLine(
        Offset(centerX, toY(p.high)),
        Offset(centerX, toY(p.low)),
        wickPaint,
      );

      final openY = toY(p.open);
      final closeY = toY(p.price);
      final top = openY < closeY ? openY : closeY;
      final height = (openY - closeY).abs().clamp(1.5, chartH);
      bodyPaint.color = color;
      canvas.drawRect(
        Rect.fromLTWH(centerX - bodyW / 2, top, bodyW, height),
        bodyPaint,
      );
    }

    if (touchedIndex != null) {
      final cx = leftAxisWidth + (touchedIndex! + 0.5) * slotW;
      final crosshairPaint = Paint()
        ..color = Colors.white38
        ..strokeWidth = 1;
      canvas.drawLine(Offset(cx, 0), Offset(cx, chartH), crosshairPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _CandlePainter old) =>
      old.points != points || old.touchedIndex != touchedIndex;
}

class _DayRangeBar extends StatelessWidget {
  const _DayRangeBar({
    required this.low,
    required this.high,
    required this.current,
    required this.formatPrice,
  });

  final double low;
  final double high;
  final double current;
  final String Function(double) formatPrice;

  @override
  Widget build(BuildContext context) {
    final span = high - low;
    final ratio = span > 0 ? ((current - low) / span).clamp(0.0, 1.0) : 0.5;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '24h Low: ${formatPrice(low)}',
                style: textTheme.labelSmall?.copyWith(color: Colors.white60),
              ),
              Text(
                '24h High: ${formatPrice(high)}',
                style: textTheme.labelSmall?.copyWith(color: Colors.white60),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 6,
              backgroundColor: Colors.white12,
              valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.green),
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
