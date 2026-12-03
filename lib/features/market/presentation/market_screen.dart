import 'package:crytpo_research/core/theme/app_theme.dart';
import 'package:crytpo_research/core/widgets/state_views.dart';
import 'package:crytpo_research/features/coin_details/presentation/coin_detail_screen.dart';
import 'package:crytpo_research/features/market/data/coin_model.dart';
import 'package:crytpo_research/features/market/presentation/coin_tile.dart';
import 'package:crytpo_research/features/market/presentation/market_provider.dart';
import 'package:crytpo_research/features/watchlist/presentation/watchlist_provider.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

/// CoinGecko-inspired market screen with live summary cards, search, filter, and sort.
class MarketScreen extends StatefulWidget {
  const MarketScreen({super.key});

  @override
  State<MarketScreen> createState() => _MarketScreenState();
}

class _MarketScreenState extends State<MarketScreen> {
  final _searchController = TextEditingController();
  static final _compactFormatter = NumberFormat.compact();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _sortLabel(MarketSort sort) => switch (sort) {
    MarketSort.volume => 'Volume',
    MarketSort.marketCap => 'Market Cap',
    MarketSort.price => 'Price',
    MarketSort.change => '24h Change',
  };

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MarketProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                color: AppTheme.green.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.currency_bitcoin_rounded,
                size: 16,
                color: AppTheme.green,
              ),
            ),
            const SizedBox(width: 8),
            const Text('Crypto Market'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Notifications',
            icon: const Icon(Icons.notifications_none_rounded),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const _NotificationsScreen(),
              ),
            ),
          ),
          PopupMenuButton<MarketSort>(
            tooltip: 'Sort coins',
            icon: const Icon(Icons.swap_vert_rounded),
            initialValue: provider.sort,
            onSelected: provider.setSort,
            itemBuilder: (_) => MarketSort.values
                .map(
                  (sort) => PopupMenuItem(
                    value: sort,
                    child: Row(
                      children: [
                        Icon(
                          Icons.check_rounded,
                          size: 18,
                          color: provider.sort == sort
                              ? AppTheme.green
                              : Colors.transparent,
                        ),
                        const SizedBox(width: 8),
                        Text(_sortLabel(sort)),
                      ],
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ),
      body: Column(
        children: [
          if (provider.status == MarketStatus.success)
            _SummaryStrip(
              coins: provider.all,
              compactFormatter: _compactFormatter,
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              controller: _searchController,
              onChanged: (value) {
                setState(() {});
                provider.search(value);
              },
              decoration: InputDecoration(
                hintText: 'Search symbol (e.g. BTC, ETH)...',
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                          provider.search('');
                        },
                      )
                    : null,
                filled: true,
                fillColor: AppTheme.card,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                _FilterChip(
                  label: 'All',
                  selected: provider.filter == MarketFilter.all,
                  onSelected: () => provider.setFilter(MarketFilter.all),
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: 'Gainers',
                  selected: provider.filter == MarketFilter.gainers,
                  onSelected: () => provider.setFilter(MarketFilter.gainers),
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: 'Losers',
                  selected: provider.filter == MarketFilter.losers,
                  onSelected: () => provider.setFilter(MarketFilter.losers),
                ),
                const Spacer(),
                Text(
                  _sortLabel(provider.sort),
                  style: Theme.of(
                    context,
                  ).textTheme.labelSmall?.copyWith(color: Colors.white54),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          const _TableHeader(),
          const Divider(height: 1, color: Colors.white10),
          Expanded(child: _buildBody(provider)),
        ],
      ),
    );
  }

  Widget _buildBody(MarketProvider provider) {
    return switch (provider.status) {
      MarketStatus.loading => const ShimmerList(),
      MarketStatus.error => ErrorView(
        onRetry: () => provider.load(),
        message: provider.errorMessage ?? 'Unable to load market data.',
      ),
      MarketStatus.empty => const EmptyView(message: 'No coins available.'),
      MarketStatus.success => _buildList(provider),
    };
  }

  Widget _buildList(MarketProvider provider) {
    final coins = provider.coins;
    final watchlist = context.watch<WatchlistProvider>();

    if (coins.isEmpty) {
      return const EmptyView(
        message: 'No coins match your search',
        icon: Icons.search_off_rounded,
      );
    }

    return RefreshIndicator(
      onRefresh: () => provider.load(silent: true),
      child: ListView.separated(
        padding: const EdgeInsets.only(bottom: 16),
        itemCount: coins.length,
        separatorBuilder: (_, _) =>
            const Divider(height: 1, color: Colors.white10),
        itemBuilder: (_, index) {
          final coin = coins[index];
          final rank = index + 1;
          return CoinTile(
            coin: coin,
            rank: rank,
            isWatchlisted: watchlist.contains(coin.symbol),
            onToggleWatchlist: () => watchlist.toggle(coin.symbol),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => CoinDetailScreen(coin: coin, rank: rank),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SummaryStrip extends StatelessWidget {
  const _SummaryStrip({required this.coins, required this.compactFormatter});

  final List<Coin> coins;
  final NumberFormat compactFormatter;

  @override
  Widget build(BuildContext context) {
    var totalCap = 0.0;
    var totalVol = 0.0;
    var btcCap = 0.0;

    for (final c in coins) {
      totalVol += c.volume;
      if (c.marketCap != null) {
        totalCap += c.marketCap!;
        if (c.symbol == 'BTC') btcCap = c.marketCap!;
      }
    }
    final btcDom = totalCap > 0 ? (btcCap / totalCap) * 100 : 0.0;

    return SizedBox(
      height: 66,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
        children: [
          _MiniStatCard(
            label: 'Top 100 Cap',
            value: '\$${compactFormatter.format(totalCap)}',
          ),
          const SizedBox(width: 10),
          _MiniStatCard(
            label: '24H Volume',
            value: '\$${compactFormatter.format(totalVol)}',
          ),
          const SizedBox(width: 10),
          _MiniStatCard(
            label: 'BTC Dominance',
            value: '${btcDom.toStringAsFixed(1)}%',
          ),
        ],
      ),
    );
  }
}

class _MiniStatCard extends StatelessWidget {
  const _MiniStatCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            style: textTheme.labelSmall?.copyWith(color: Colors.white54),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}

class _TableHeader extends StatelessWidget {
  const _TableHeader();

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(
      context,
    ).textTheme.labelSmall?.copyWith(color: Colors.white54);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        children: [
          SizedBox(width: 24, child: Text('#', style: style)),
          const SizedBox(width: 42),
          Expanded(flex: 3, child: Text('Coin', style: style)),
          Expanded(
            flex: 3,
            child: Text('Price', textAlign: TextAlign.right, style: style),
          ),
          SizedBox(
            width: 68,
            child: Text('24H', textAlign: TextAlign.right, style: style),
          ),
          const SizedBox(width: 32),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelected(),
      visualDensity: VisualDensity.compact,
      selectedColor: AppTheme.green.withValues(alpha: 0.2),
      labelStyle: TextStyle(
        fontSize: 12,
        color: selected ? AppTheme.green : Colors.white70,
        fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
      ),
    );
  }
}

class _NotificationsScreen extends StatelessWidget {
  const _NotificationsScreen();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const SizedBox(height: 12),
          Center(
            child: Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                color: AppTheme.green.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.notifications_active_rounded,
                size: 42,
                color: Colors.amber,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Your notifications are off',
            textAlign: TextAlign.center,
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            'Enable push notifications in your device settings to start receiving personalized alerts.',
            textAlign: TextAlign.center,
            style: textTheme.bodySmall?.copyWith(color: Colors.white60),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Demo mode: Notifications are not configured.'),
                  duration: Duration(seconds: 2),
                ),
              );
            },
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.primary,
              foregroundColor: Colors.black,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text(
              'Open Device Settings',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Portfolio',
            style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          _NotificationCard(
            children: const [
              _NotificationRow(
                title: 'Insight alerts',
                subtitle: 'Get insights for coins in your watchlist',
                enabled: true,
              ),
              Divider(height: 1, color: Colors.white10),
              _NotificationRow(
                title: 'Price movements',
                subtitle: 'Major price changes for coins in your watchlist',
                enabled: false,
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            'Coins',
            style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          _NotificationCard(
            children: const [
              _NotificationRow(
                title: 'Custom Price Alerts',
                subtitle: 'Stay on top of the markets',
                isArrow: true,
              ),
              Divider(height: 1, color: Colors.white10),
              _NotificationRow(
                title: 'Large Mover Notification',
                subtitle: 'For Bitcoin, Ethereum & Solana',
                enabled: false,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(children: children),
    );
  }
}

class _NotificationRow extends StatelessWidget {
  const _NotificationRow({
    required this.title,
    required this.subtitle,
    this.enabled = false,
    this.isArrow = false,
  });

  final String title;
  final String subtitle;
  final bool enabled;
  final bool isArrow;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return ListTile(
      title: Text(
        title,
        style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        subtitle,
        style: textTheme.bodySmall?.copyWith(color: Colors.white54),
      ),
      trailing: isArrow
          ? const Icon(Icons.chevron_right_rounded, color: Colors.white54)
          : Switch(value: enabled, onChanged: null),
    );
  }
}
