/// Market ticker snapshot for a single cryptocurrency pair.
class Coin {
  const Coin({
    required this.symbol,
    required this.price,
    required this.changePercent,
    required this.volume,
    required this.high,
    required this.low,
    this.marketCap,
    this.circulatingSupply,
  });

  final String symbol;
  final double price;
  final double changePercent;
  final double volume;
  final double high;
  final double low;
  final double? marketCap;
  final double? circulatingSupply;

  factory Coin.fromJson(Map<String, dynamic> json) {
    return Coin(
      symbol: json['symbol'] as String,
      price: (json['price'] as num).toDouble(),
      changePercent: (json['changePercent'] as num).toDouble(),
      volume: (json['volume'] as num).toDouble(),
      high: (json['high'] as num).toDouble(),
      low: (json['low'] as num).toDouble(),
      marketCap: (json['marketCap'] as num?)?.toDouble(),
      circulatingSupply: (json['circulatingSupply'] as num?)?.toDouble(),
    );
  }
}

