import 'package:crytpo_research/features/coin_details/data/chart_data_source.dart';

/// Wraps ChartDataSource with a 60-second per-(symbol, range) cache.
class ChartRepository {
  ChartRepository(this._dataSource);

  final ChartDataSource _dataSource;

  static const _cacheDuration = Duration(seconds: 60);
  final Map<String, _ChartCacheEntry> _cache = {};

  Future<List<ChartPoint>> fetchChart(String symbol, ChartRange range) async {
    final key = '${symbol.toUpperCase()}_${range.name}';
    final now = DateTime.now();
    final cached = _cache[key];

    if (cached != null && now.difference(cached.timestamp) < _cacheDuration) {
      return cached.points;
    }

    final points = await _dataSource.fetchChart(symbol, range);
    _cache[key] = _ChartCacheEntry(points: points, timestamp: now);
    return points;
  }
}

class _ChartCacheEntry {
  const _ChartCacheEntry({required this.points, required this.timestamp});

  final List<ChartPoint> points;
  final DateTime timestamp;
}
