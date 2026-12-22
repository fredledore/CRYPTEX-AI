# CRYPTEX AI V9 — Market Intelligence UI refresh

## Scope implemented

This update is isolated to `v9/minimal-luxury-global`. It does not merge or modify `main` or the V8 branch.

### Home
- Replaced the previous V8-style carousel and large mixed dashboard with a Market Intelligence landing screen.
- Added a restrained dark hero panel inside a light interface.
- Added a compact 24-hour market summary derived from the current public Bybit Spot ticker list: average change, advancing pairs, and declining pairs.
- Added leader/laggard lists and a compact tracked-assets preview.
- No sample prices or fake balance values are shown while the market data is unavailable.

### Markets and tracked assets
- Reworked the markets list with search, sorting, current prices, 24-hour change, and add/remove watchlist actions.
- Reworked the Assets destination into a watchlist/tracker. It displays public prices and 24-hour changes for user-selected coins.
- Watchlist selection is stored locally under `cryptex_watch_v9`.
- Removed the previous demo-balance/holdings UI from the Assets screen. No wallet balance or real account holdings are implied.
- Removed the demo-practice tile from the More screen.

### Chart and market activity
- Reworked the chart layout for mobile and desktop with the chosen mixed theme: light chart surface with graphite accents.
- Kept the existing Lightweight Charts dependency and existing Bybit public REST/WebSocket functions.
- Added Candles / Line / Area display modes using the same candle history and live kline updates.
- Added functioning EMA 20 and EMA 50 overlays and a volume visibility control.
- Kept existing interval controls, crosshair, chart drawing layer, fullscreen action, order book, and public trade stream.
- Restyled the order book and recent-trades feed. Each public trade shows buy/sell side, price, base quantity, quote notional calculated from price × quantity, and exchange time.
- The trade feed does not identify individuals; Bybit public trades do not provide buyer/seller identities.

### Copy and navigation
- Changed the primary bottom navigation label from “Торговля” to “График”.
- Updated the sign-in description to describe market tracking and analytics rather than a trading terminal.
- Clarified that wallet and trade execution are not connected in this tracker stage.

## Data integrity rules
- Public Bybit Spot market data remains the source for prices, candles, order book and recent trades.
- No fabricated balances, wallet holdings, sample trades or sample quote values are introduced into the refreshed screens.
- The tracked-assets list is a personal watchlist, not a financial portfolio or custody wallet.
- The simulator entry is removed from More and legacy navigation redirects that route to Markets. Historical demo code remains internal but is not exposed in the tracker UI.

## Validation performed
- Parsed the injected V9 JavaScript and the complete final inline application script with the JavaScript engine; both syntax checks passed.
- Confirmed the source remains on the V9 branch.
- Full browser/device regression testing has not yet been performed. In particular, verify live Bybit reconnects, chart mode switching after interval/symbol changes, mobile touch interactions, fullscreen resize, watchlist persistence, and empty/offline states before release.
- This remains an HTML preview; it is not an Android APK/AAB or a production release.
