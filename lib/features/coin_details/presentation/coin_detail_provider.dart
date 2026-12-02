import 'package:crytpo_research/features/coin_details/data/chart_data_source.dart';
import 'package:crytpo_research/features/coin_details/data/chart_repository.dart';
import 'package:flutter/foundation.dart';

enum ChartStatus { loading, success, error, empty }

/// Per-screen provider managing historical chart points and timeframe selection.
class CoinDetailProvider extends ChangeNotifier {
  CoinDetailProvider(this._repository);

  final ChartRepository _repository;

  ChartStatus _status = ChartStatus.loading;
  ChartRange _range = ChartRange.oneDay;
  List<ChartPoint> _points = const [];
  String? _errorMessage;
  bool _disposed = false;

  ChartStatus get status => _status;
  ChartRange get range => _range;
  List<ChartPoint> get points => _points;
  String? get errorMessage => _errorMessage;

  Future<void> load(String symbol, [ChartRange? newRange]) async {
    if (newRange != null) {
      _range = newRange;
    }

    _status = ChartStatus.loading;
    _errorMessage = null;
    _safeNotify();

    try {
      final fetched = await _repository.fetchChart(symbol, _range);
      _points = fetched;
      _status = fetched.isEmpty ? ChartStatus.empty : ChartStatus.success;
    } catch (_) {
      _errorMessage = 'Failed to load chart data.';
      _status = ChartStatus.error;
    }

    _safeNotify();
  }

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

