import 'dart:async';

import 'package:crytpo_research/core/theme/app_theme.dart';
import 'package:crytpo_research/features/market/data/coin_model.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Displays a CoinGecko-style coin row with rank, volume, price flash, 24h %, and star toggle.
class CoinTile extends StatefulWidget {
  const CoinTile({
    super.key,
    required this.coin,
    required this.rank,
    this.isWatchlisted = false,
    this.onTap,
    this.onToggleWatchlist,
  });

  final Coin coin;
  final int rank;
  final bool isWatchlisted;
  final VoidCallback? onTap;
  final VoidCallback? onToggleWatchlist;

  @override
  State<CoinTile> createState() => _CoinTileState();
}

class _CoinTileState extends State<CoinTile> {
  static final _compactFormatter = NumberFormat.compact();
  static final _largePriceFormatter = NumberFormat('#,##0.00');

  Color? _flashColor;
  Timer? _flashTimer;

  @override
  void didUpdateWidget(covariant CoinTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.coin.symbol == widget.coin.symbol &&
        oldWidget.coin.price != widget.coin.price) {
      _flashTimer?.cancel();
      setState(() {
        _flashColor = widget.coin.price > oldWidget.coin.price
            ? AppTheme.green
            : AppTheme.red;
      });
      _flashTimer = Timer(const Duration(milliseconds: 600), () {
        if (mounted) setState(() => _flashColor = null);
      });
    }
  }

  @override
  void dispose() {
    _flashTimer?.cancel();
    super.dispose();
  }

  String _formatPrice(double price) {
    if (price >= 1000) return '\$${_largePriceFormatter.format(price)}';
    if (price >= 1) return '\$${price.toStringAsFixed(2)}';
    if (price >= 0.01) return '\$${price.toStringAsFixed(4)}';
    return '\$${price.toStringAsFixed(6)}';
  }

  @override
  Widget build(BuildContext context) {
    final coin = widget.coin;
    final isPositive = coin.changePercent >= 0;
    final changeColor = isPositive ? AppTheme.green : AppTheme.red;
    final textTheme = Theme.of(context).textTheme;

    return InkWell(
      onTap: widget.onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            SizedBox(
              width: 24,
              child: Text(
                '${widget.rank}',
                style: textTheme.bodySmall?.copyWith(color: Colors.white54),
              ),
            ),
            Hero(
              tag: 'coin-avatar-${coin.symbol}',
              child: CircleAvatar(
                radius: 16,
                backgroundColor: changeColor.withValues(alpha: 0.16),
                child: Text(
                  coin.symbol.isNotEmpty ? coin.symbol[0] : '?',
                  style: textTheme.labelLarge?.copyWith(
                    color: changeColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    coin.symbol,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Vol \$${_compactFormatter.format(coin.volume)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelSmall?.copyWith(
                      color: Colors.white54,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 3,
              child: Align(
                alignment: Alignment.centerRight,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 600),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: _flashColor?.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    _formatPrice(coin.price),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(
              width: 68,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Icon(
                    isPositive
                        ? Icons.arrow_drop_up_rounded
                        : Icons.arrow_drop_down_rounded,
                    size: 18,
                    color: changeColor,
                  ),
                  Flexible(
                    child: Text(
                      '${coin.changePercent.abs().toStringAsFixed(1)}%',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: changeColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              width: 32,
              child: IconButton(
                onPressed: widget.onToggleWatchlist,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                icon: Icon(
                  widget.isWatchlisted
                      ? Icons.star_rounded
                      : Icons.star_outline_rounded,
                  size: 20,
                  color: widget.isWatchlisted ? Colors.amber : Colors.white38,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
