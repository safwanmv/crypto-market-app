import 'package:crytpo_research/app/app.dart';
import 'package:crytpo_research/features/market/data/coin_data_source.dart';
import 'package:crytpo_research/features/market/data/coin_repository.dart';
import 'package:crytpo_research/features/market/presentation/market_provider.dart';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  await Hive.openBox('watchlist');

  final coinRepository = CoinRepository(CoinDataSource());

  runApp(
    MultiProvider(
      providers: [
        Provider<CoinRepository>.value(value: coinRepository),
        ChangeNotifierProvider<MarketProvider>(
          create: (_) => MarketProvider(coinRepository)..load(),
        ),
      ],
      child: const App(),
    ),
  );
}
