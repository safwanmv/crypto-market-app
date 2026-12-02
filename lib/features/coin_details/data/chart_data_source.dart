import 'package:crytpo_research/core/network/dio_client.dart';

/// Single candlestick close point used to render the price chart.
class ChartPoint {
  const ChartPoint({required this.time, required this.price});

  final DateTime time;
  final double price;

  factory ChartPoint.fromJson(Map<String, dynamic> json) {
    return ChartPoint(
      time: DateTime.fromMillisecondsSinceEpoch(json['t'] as int),
      price: (json['c'] as num).toDouble(),
    );
  }
}

/// Supported chart timeframes with their Binance kline parameters.
enum ChartRange {
  oneHour(label: '1H', apiValue: '1h', interval: '1m', limit: 60),
  oneDay(label: '24H', apiValue: '24h', interval: '15m', limit: 96),
  sevenDays(label: '7D', apiValue: '7d', interval: '1h', limit: 168),
  thirtyDays(label: '30D', apiValue: '30d', interval: '4h', limit: 180);

  const ChartRange({
    required this.label,
    required this.apiValue,
    required this.interval,
    required this.limit,
  });

  final String label;
  final String apiValue;
  final String interval;
  final int limit;
}

/// Fetches historical kline points directly from Binance's public API.
class ChartDataSource {
  Future<List<ChartPoint>> fetchChart(String symbol, ChartRange range) async {
    final response = await dio.get<List<dynamic>>(
      '/api/v3/klines',
      queryParameters: {
        'symbol': '${symbol.toUpperCase()}USDT',
        'interval': range.interval,
        'limit': range.limit,
      },
    );

    final rawList = response.data ?? const [];
    return rawList
        .cast<List<dynamic>>()
        .map((kline) => ChartPoint.fromJson(_mapBinanceKline(kline)))
        .toList(growable: false);
  }

  /// Normalizes a Binance kline array [openTime, o, h, l, close, ...] into the backend JSON shape.
  Map<String, dynamic> _mapBinanceKline(List<dynamic> row) {
    return {
      't': row[0] as int,
      'o': double.parse(row[1] as String),
      'h': double.parse(row[2] as String),
      'l': double.parse(row[3] as String),
      'c': double.parse(row[4] as String),
    };
  }
}

/// Fetches pre-normalized chart points from the Django backend.
class BackendChartDataSource {
  Future<List<ChartPoint>> fetchChart(String symbol, ChartRange range) async {
    final response = await backendDio.get<List<dynamic>>(
      '/coins/${symbol.toUpperCase()}/chart',
      queryParameters: {'range': range.apiValue},
    );

    final rawList = response.data ?? const [];
    return rawList
        .cast<Map<String, dynamic>>()
        .map(ChartPoint.fromJson)
        .toList(growable: false);
  }
}

