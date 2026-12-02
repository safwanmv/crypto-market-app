import 'package:crytpo_research/core/network/dio_client.dart';
import 'package:crytpo_research/features/market/data/coin_model.dart';

/// Fetches 24h market tickers directly from the Binance public API.
class CoinDataSource {
  // Approximate circulating supplies (2025) used because Binance provides no supply data.
  static const Map<String, double> _circulatingSupply = {
    'BTC': 19900000,
    'ETH': 120700000,
    'BNB': 145000000,
    'SOL': 480000000,
    'XRP': 59000000000,
    'ADA': 36000000000,
    'DOGE': 150000000000,
    'TRX': 95000000000,
    'AVAX': 410000000,
    'LINK': 630000000,
    'DOT': 1500000000,
    'LTC': 76000000,
  };

  Future<List<Coin>> fetchCoins() async {
    final response = await dio.get<List<dynamic>>('/api/v3/ticker/24hr');
    final rawList = response.data ?? const [];

    return rawList
        .cast<Map<String, dynamic>>()
        .where((item) => (item['symbol'] as String).endsWith('USDT'))
        .map((item) => Coin.fromJson(_mapBinanceTicker(item)))
        .toList();
  }

  /// Normalizes a Binance 24hr ticker into the app's standard Coin JSON contract.
  Map<String, dynamic> _mapBinanceTicker(Map<String, dynamic> raw) {
    final rawSymbol = raw['symbol'] as String;
    final symbol = rawSymbol.substring(0, rawSymbol.length - 4);
    final price = double.parse(raw['lastPrice'] as String);
    final supply = _circulatingSupply[symbol];

    return {
      'symbol': symbol,
      'price': price,
      'changePercent': double.parse(raw['priceChangePercent'] as String),
      'volume': double.parse(raw['quoteVolume'] as String),
      'high': double.parse(raw['highPrice'] as String),
      'low': double.parse(raw['lowPrice'] as String),
      'circulatingSupply': supply,
      'marketCap': supply != null ? price * supply : null,
    };
  }
}

/// Fetches pre-normalized coins from the Django backend.
class BackendCoinDataSource {
  Future<List<Coin>> fetchCoins() async {
    final response = await backendDio.get<List<dynamic>>('/coins');
    final rawList = response.data ?? const [];

    return rawList
        .cast<Map<String, dynamic>>()
        .map(Coin.fromJson)
        .toList();
  }
}

