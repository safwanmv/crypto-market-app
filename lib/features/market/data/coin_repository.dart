import 'package:crytpo_research/core/constants/app_constants.dart';
import 'package:crytpo_research/features/market/data/coin_data_source.dart';
import 'package:crytpo_research/features/market/data/coin_model.dart';

/// Filters, ranks, and caches market coins to protect against API rate limits.
class CoinRepository {
  CoinRepository(this._dataSource, {this.backendDataSource});

  final CoinDataSource _dataSource;
  final BackendCoinDataSource? backendDataSource;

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

    final rawCoins = await _loadCoins();
    final filtered = rawCoins.where((c) => c.volume >= _minVolume).toList()
      ..sort((a, b) => b.volume.compareTo(a.volume));

    final result = filtered.take(_maxCoins).toList(growable: false);
    _cachedCoins = result;
    _lastFetchTime = now;
    return result;
  }

  Future<List<Coin>> _loadCoins() async {
    if (ApiConstants.useBackend && backendDataSource != null) {
      try {
        return await backendDataSource!.fetchCoins();
      } catch (_) {
        // Fall back silently to direct Binance API if the backend is sleeping or unreachable.
      }
    }
    return _dataSource.fetchCoins();
  }
}

