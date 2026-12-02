import 'package:crytpo_research/features/market/data/coin_data_source.dart';
import 'package:crytpo_research/features/market/data/coin_model.dart';

/// Filters, ranks, and caches market coins to protect against API rate limits.
class CoinRepository {
  CoinRepository(this._dataSource);

  final CoinDataSource _dataSource;

  static const _minVolume = 1000000.0;
  static const _maxCoins = 100;
  static const _cacheDuration = Duration(seconds: 10);

  List<Coin>? _cachedCoins;
  DateTime? _lastFetchTime;

  Future<List<Coin>> fetchCoins() async {
    final now = DateTime.now();
    if (_cachedCoins != null &&
        _lastFetchTime != null &&
        now.difference(_lastFetchTime!) < _cacheDuration) {
      return _cachedCoins!;
    }

    final rawCoins = await _dataSource.fetchCoins();
    final filtered = rawCoins.where((c) => c.volume >= _minVolume).toList()
      ..sort((a, b) => b.volume.compareTo(a.volume));

    final result = filtered.take(_maxCoins).toList(growable: false);
    _cachedCoins = result;
    _lastFetchTime = now;
    return result;
  }
}
