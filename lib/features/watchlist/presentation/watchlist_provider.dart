import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';

enum WatchlistStatus { loading, success, error, empty }

/// Persists favorite coin symbols in Hive and notifies listeners on changes.
class WatchlistProvider extends ChangeNotifier {
  WatchlistProvider(this._box) {
    final stored = _box.get(_symbolsKey);
    if (stored is List) {
      _symbols = List<String>.from(stored);
    }
  }

  static const _symbolsKey = 'symbols';

  final Box<dynamic> _box;
  List<String> _symbols = [];

  List<String> get symbols => List.unmodifiable(_symbols);

  WatchlistStatus get status =>
      _symbols.isEmpty ? WatchlistStatus.empty : WatchlistStatus.success;

  bool contains(String symbol) => _symbols.contains(symbol);

  Future<void> toggle(String symbol) async {
    if (_symbols.contains(symbol)) {
      _symbols.remove(symbol);
    } else {
      _symbols.add(symbol);
    }
    await _box.put(_symbolsKey, _symbols);
    notifyListeners();
  }
}

