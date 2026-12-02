import 'dart:async';

import 'package:crytpo_research/features/market/data/coin_model.dart';
import 'package:crytpo_research/features/market/data/coin_repository.dart';
import 'package:flutter/widgets.dart';

enum MarketStatus { loading, success, error, empty }

enum MarketFilter { all, gainers, losers }

enum MarketSort { volume, marketCap, price, change }

/// Manages market coin list, local search/filter/sort, and lifecycle-aware auto-refresh.
class MarketProvider extends ChangeNotifier with WidgetsBindingObserver {
  MarketProvider(this._repository) {
    WidgetsBinding.instance.addObserver(this);
    _startAutoRefresh();
  }

  final CoinRepository _repository;

  static const _refreshInterval = Duration(seconds: 15);

  MarketStatus _status = MarketStatus.loading;
  List<Coin> _all = const [];
  String _query = '';
  MarketFilter _filter = MarketFilter.all;
  MarketSort _sort = MarketSort.volume;
  String? _errorMessage;
  Timer? _searchDebounce;
  Timer? _refreshTimer;

  MarketStatus get status => _status;
  List<Coin> get all => _all;
  String get query => _query;
  MarketFilter get filter => _filter;
  MarketSort get sort => _sort;
  String? get errorMessage => _errorMessage;

  /// Returns locally filtered and sorted coins without making any API calls.
  List<Coin> get coins {
    final q = _query.trim().toLowerCase();

    final result = _all.where((coin) {
      if (q.isNotEmpty && !coin.symbol.toLowerCase().contains(q)) {
        return false;
      }
      return switch (_filter) {
        MarketFilter.all => true,
        MarketFilter.gainers => coin.changePercent > 0,
        MarketFilter.losers => coin.changePercent < 0,
      };
    }).toList();

    result.sort((a, b) => switch (_sort) {
      MarketSort.volume => b.volume.compareTo(a.volume),
      MarketSort.marketCap => (b.marketCap ?? -1).compareTo(a.marketCap ?? -1),
      MarketSort.price => b.price.compareTo(a.price),
      MarketSort.change => b.changePercent.compareTo(a.changePercent),
    });

    return result;
  }

  Future<void> load({bool silent = false}) async {
    if (!silent) {
      _status = MarketStatus.loading;
      notifyListeners();
    }

    try {
      final fetched = await _repository.fetchCoins();
      _all = fetched;
      _errorMessage = null;
      _status = fetched.isEmpty ? MarketStatus.empty : MarketStatus.success;
    } catch (_) {
      // Keep existing data visible if a background/silent refresh fails.
      if (!silent || _all.isEmpty) {
        _errorMessage = 'Failed to load market data. Please try again.';
        _status = MarketStatus.error;
      }
    }

    notifyListeners();
  }

  void search(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 300), () {
      if (_query == value) return;
      _query = value;
      notifyListeners();
    });
  }

  void setFilter(MarketFilter value) {
    if (_filter == value) return;
    _filter = value;
    notifyListeners();
  }

  void setSort(MarketSort value) {
    if (_sort == value) return;
    _sort = value;
    notifyListeners();
  }

  void _startAutoRefresh() {
    _refreshTimer?.cancel();
    _refreshTimer = Timer.periodic(_refreshInterval, (_) => load(silent: true));
  }

  void _stopAutoRefresh() {
    _refreshTimer?.cancel();
    _refreshTimer = null;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden) {
      _stopAutoRefresh();
    } else if (state == AppLifecycleState.resumed) {
      load(silent: true);
      _startAutoRefresh();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _refreshTimer?.cancel();
    _searchDebounce?.cancel();
    super.dispose();
  }
}

