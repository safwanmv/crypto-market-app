# Crypto Market

A CoinGecko-style cryptocurrency research app built with Flutter, Provider, and a lightweight Django caching proxy (`../crypto_market_backend`) backed by the Binance public Spot API.

## Screenshots

| Market List | Coin Details | Market Statistics | Watchlist |
| --- | --- | --- | --- |
| _Placeholder_ | _Placeholder_ | _Placeholder_ | _Placeholder_ |

## Features

- **Market List:** Live summary strip (`Top 100 Cap`, `24H Volume`, `BTC Dominance`), top 100 USDT pairs by 24h volume, debounced search (300 ms), filter chips (`All`, `Gainers`, `Losers`), 4 sort modes (`Volume`, `Market Cap`, `Price`, `24h Change`), pull-to-refresh, 600 ms price-change flash, 15-second auto-refresh paused when backgrounded, and a `Notifications` preview screen.
- **Coin Details:** Hero avatar transition with rank badge, `Price` / `Market Cap` toggle, interactive Line (`fl_chart`) and OHLC Candlestick (`CustomPainter`) charts with touch crosshair & tooltip, `1H` / `24H` / `7D` / `30D` timeframe chips, 24h Low/High range bar, 6-card stats grid, and a demo `Buy Cryptocurrency` CTA.
- **Market Statistics:** Aggregated metrics (`Total Market Cap`, `Total 24h Volume`, `BTC`/`ETH` dominance bar, `Top 3 Gainers`, `Top 3 Losers`) computed locally from the top 100 coins.
- **Watchlist:** Hive-persisted favorite symbols joined against live market data, swipe-to-remove (`Dismissible`), `+ Add Coins` CTA, and synced star toggles across Market and Details.
- **Complete UI States:** Shimmer skeletons, error views with retry, and contextual empty states across every screen.

## Architecture

Feature-first layered architecture using **Provider + Repository** (no domain/usecases boilerplate):

```text
Screen (UI) ──▶ Provider (ChangeNotifier) ──▶ Repository (Cache & Fallback)
                                                    │
                    ┌───────────────────────────────┴───────────────────────────────┐
                    ▼ (when useBackend = true, 15s timeout)                         ▼ (fallback)
          Django Backend (Render)                                         Binance Public API
          /coins, /coins/<symbol>/chart                                   data-api.binance.vision
                    │
                    ▼
          Binance Public API
```

### Folder Structure

```text
lib/
├── main.dart                                  # Hive init + MultiProvider DI root
├── app/app.dart                               # MaterialApp, dark theme, IndexedStack shell
├── core/
│   ├── constants/app_constants.dart           # Binance & backend URLs, useBackend flag
│   ├── network/dio_client.dart                # Global dio (10s) & backendDio (15s)
│   ├── theme/app_theme.dart                   # Dark palette & ThemeData
│   └── widgets/state_views.dart               # ShimmerList, ErrorView, EmptyView
└── features/
    ├── market/{data,presentation}/            # Coin model, data sources, repo, provider, list & tile
    ├── coin_details/{data,presentation}/      # ChartPoint, data sources, repo, provider, detail screen
    ├── watchlist/presentation/                # Hive-backed WatchlistProvider & WatchlistScreen
    └── statistics/presentation/               # Local-aggregation StatisticsScreen
```

## API Endpoints Used

Official documentation: [Binance Spot REST API — Market Data Endpoints](https://developers.binance.com/docs/binance-spot-api-docs/rest-api/market-data-endpoints)

| Source | Endpoint | Purpose |
| --- | --- | --- |
| Binance | `GET /api/v3/ticker/24hr` | Single call for all 24h tickers (filtered to `*USDT`, top 100 by volume) |
| Binance | `GET /api/v3/klines?symbol=BTCUSDT&interval=...&limit=...` | Historical OHLC candlesticks (`1m`/`60`, `15m`/`96`, `1h`/`168`, `4h`/`180`) |
| Backend | `GET /coins`, `GET /coins/<symbol>/chart`, `GET /stats`, `GET /health` | Cached proxy returning the normalized JSON contract |

## Rate-Limit Strategy

1. **Single all-tickers call:** Fetches `/api/v3/ticker/24hr` once instead of polling per-coin endpoints.
2. **10 s repository cache:** `CoinRepository` returns cached coins if called again within 10 seconds.
3. **Lifecycle-aware 15 s refresh:** `MarketProvider` uses `WidgetsBindingObserver` to pause its 15 s timer when the app is `paused`/`inactive` and silently refreshes on `resumed`.
4. **60 s chart cache:** `ChartRepository` caches klines per `(symbol, range)` for 60 seconds.
5. **Zero-API UI interactions:** Search, filter, sort, Watchlist joins, and Market Statistics all run locally on `MarketProvider.all`.
6. **Backend in-memory cache:** The Django proxy caches `/coins` (10 s) and charts (60 s) across all clients and serves stale data if Binance fails.

## Market Cap & Supply Limitation

Binance's public Spot API does not provide circulating supply or market cap. Both the Flutter app and Django backend include an approximate **2025** static supply map for 12 major assets (`BTC`, `ETH`, `BNB`, `SOL`, `XRP`, `ADA`, `DOGE`, `TRX`, `AVAX`, `LINK`, `DOT`, `LTC`) to compute `marketCap = price * circulatingSupply`. Coins outside this map display `-`.

## Running the Flutter App

```bash
flutter pub get
flutter run
```

- Configure backend connection in [app_constants.dart](lib/core/constants/app_constants.dart):
  - `useBackend`: set `true` to try the Django backend first (with silent Binance fallback), or `false` to call Binance directly.
  - `backendUrl`: configured for the live Render deployment (`https://crypto-market-backend.onrender.com`), or `http://10.0.2.2:8000` when testing on an Android emulator against a local Django server.
- Build a release APK:
  ```bash
  flutter build apk --release
  ```

## Running & Deploying the Backend

The Django backend lives in a separate repository: **`../crypto_market_backend`**.

- **Local:** `DEBUG=True python manage.py runserver 0.0.0.0:8000`
- **Render deployment:** Web Service, build `pip install -r requirements.txt`, start `gunicorn cryptoapi.wsgi`, **Singapore or Frankfurt region** (Binance can return HTTP 451 from US servers). See the backend `README.md` for full details.

## Known Limitations

- **Render free tier cold start (~50 s):** If the backend has spun down due to inactivity, `backendDio` times out at 15 s and the app silently falls back to the direct Binance API so the user is never blocked.
- **Static supply map:** Market cap and dominance figures are approximate and cover the 12 mapped major coins within the top 100 by volume.

## What I Would Do Next

- Add unit & widget tests for `CoinRepository`, `MarketProvider`, and `CoinTile` price-flash behavior.
- Integrate a dedicated market-data metadata endpoint (e.g., CoinGecko `/coins/markets`) on the backend for full circulating supply coverage and coin logos.
- Add WebSocket (`wss://stream.binance.com:9443/ws/!miniTicker@arr`) support for sub-second live ticker updates.
