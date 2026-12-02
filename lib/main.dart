import 'package:crytpo_research/app/app.dart';
import 'package:crytpo_research/features/coin_details/data/chart_data_source.dart';
import 'package:crytpo_research/features/coin_details/data/chart_repository.dart';
import 'package:crytpo_research/features/market/data/coin_data_source.dart';
import 'package:crytpo_research/features/market/data/coin_repository.dart';
import 'package:crytpo_research/features/market/presentation/market_provider.dart';
import 'package:crytpo_research/features/watchlist/presentation/watchlist_provider.dart';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  await Hive.openBox('watchlist');

  final coinRepository = CoinRepository(
    CoinDataSource(),
    backendDataSource: BackendCoinDataSource(),
  );
  final chartRepository = ChartRepository(
    ChartDataSource(),
    backendDataSource: BackendChartDataSource(),
  );

  runApp(
    MultiProvider(
      providers: [
        Provider<CoinRepository>.value(value: coinRepository),
        Provider<ChartRepository>.value(value: chartRepository),
        ChangeNotifierProvider<MarketProvider>(
          create: (_) => MarketProvider(coinRepository)..load(),
        ),
        ChangeNotifierProvider<WatchlistProvider>(
          create: (_) => WatchlistProvider(Hive.box('watchlist')),
        ),
      ],
      child: const App(),
    ),
  );
}
