# CRYPTEX AI — release test plan

Run on a deployed HTTPS preview and on at least one physical Android device using the exact candidate build. Record device, Android version, build SHA, date, result and evidence.

## Authentication and account lifecycle
- [ ] Register with a new email and valid password.
- [ ] Verify configured email-confirmation behavior and resend/error states.
- [ ] Sign in with email/password.
- [ ] Sign in with Google from the installed Android app; verify both warm return (`appUrlOpen`) and cold-start return (`getLaunchUrl`) through `com.cryptexai.app://login-callback`.
- [ ] Verify missing local Supabase SDK shows a visible startup error instead of leaving all auth controls inert.
- [ ] Verify wrong password, duplicate email, offline and server-error handling.
- [ ] Restore session after app restart; sign out and verify protected UI is inaccessible.
- [ ] Test expired/revoked sessions and password recovery.
- [ ] Deploy `supabase/functions/delete-account/index.ts` to the production Supabase project, then verify the in-app delete flow removes the authenticated Auth user and associated cloud records. Confirm unauthenticated/expired tokens are rejected and retention exceptions are handled. Undeployed function or local-only cleanup is NOT a passing result.

## Legal and privacy
- [ ] Replace every `0.1-preview` consent version with approved, final version identifiers.
- [ ] Verify final terms/privacy/personal-data texts and operator/contact details.
- [ ] Verify separate required and optional consent behavior.
- [ ] Verify consent rows record correct user, document type, version and timestamp.
- [ ] Verify withdrawal and data-subject request handling.

## Market data and chart
- [ ] Verify Bybit Spot tickers, price, 24-hour change and symbol labels.
- [ ] Verify historical candles, WebSocket updates, order book and recent trades.
- [ ] Switch symbols and intervals repeatedly; verify old subscriptions close and old data clears.
- [ ] Simulate offline/network interruption and verify reconnect/error state.
- [ ] Verify no stale or example values are presented as live; before the first successful Bybit response, market lists must show a loading/empty state, never seeded prices.
- [ ] Verify chart axes, fullscreen, drawing tools and all visible indicator controls on small screens.

## Navigation and modules
- [ ] Open every visible navigation item and secondary module.
- [ ] Ensure unfinished AI/news/futures/backtesting features are either hidden or clearly marked unavailable.
- [ ] Verify simulator never submits real orders and clearly identifies simulated data.
- [ ] Verify portfolio is clearly described as a local tracker, not a connected wallet/exchange account.
- [ ] Verify academy lesson, quiz, progress and modal behavior.

## Support, referrals and roles
- [ ] Apply support migration `202612220001_support_hardening.sql` in the production Supabase project.
- [ ] User A creates a ticket; verify the first message and ticket are created atomically (no empty ticket on failure).
- [ ] Direct INSERT attempts against `support_tickets` and `support_messages` fail for authenticated users; only the RPC functions can write.
- [ ] Direct referral INSERT attempts fail until a trusted server-side referral workflow is implemented.
- [ ] User A sends a reply; verify ticket status returns to `open`.
- [ ] User B cannot read or modify User A's ticket/messages.
- [ ] Staff reply uses the support RPC, changes status to `answered`, and persists.
- [ ] Staff can update ticket status; ordinary users cannot change status even through direct API calls.
- [ ] Closed tickets reject new messages; verify UI explains the restriction.
- [ ] Ordinary users cannot perform staff actions through direct API/database requests.
- [ ] Referral attribution, duplicate/self-referral rejection and reward ledger are server-side, or the feature is hidden.
- [ ] Notifications are delivered on Android when the app is backgrounded, if push is advertised.

## Android and RuStore
- [ ] Verify package ID and versionCode/versionName.
- [ ] Test cold start, splash, Android back, keyboard, safe areas, orientation and process recreation.
- [ ] Verify app icon and launcher label.
- [ ] Build and verify signed release artifact.
- [ ] Install from RuStore test track and verify first install and update.
- [ ] Verify privacy/data-safety declarations match actual SDKs and data flows.


## AI Analyst, Academy and notification acceptance

- [ ] Apply `202612230001_ai_academy_notifications.sql` to the target Supabase project.
- [ ] Deploy `ai-analyst` and set `OPENAI_API_KEY` / `OPENAI_MODEL` as server-side Supabase secrets.
- [ ] Verify AI requests require a valid session and stop at 20 requests per UTC day per account.
- [ ] Verify AI provider timeout, unavailable key, quota exhaustion and malformed input are handled without exposing secrets.
- [ ] Verify all three Academy tracks, lesson quiz completion, resume state and cloud sync across two devices.
- [ ] Verify the new-user course welcome notification and the delayed course reminder on Android after permission is granted.
- [ ] Verify published announcements appear once in the notification inbox.
- [ ] Verify new symbols detected after the first Bybit market baseline create a notification; confirm this is a newly detected tracked symbol, not proof of a just-listed token.
- [ ] Verify notification preferences, read state and per-user isolation.
- [ ] Do not claim closed-app remote push until Firebase Cloud Messaging, device-token registration and a trusted server sender are configured and tested.

## V10 visual and feature acceptance

- [ ] Verify the restrained emerald glass design is readable in light conditions and on small Android screens.
- [ ] Verify login, registration, password confirmation, show/hide password and password recovery.
- [ ] Verify email/password and Google OAuth flows remain connected to the existing Supabase project.
- [ ] Verify the minimalist dashboard uses only real Bybit values and has a useful loading/empty state.
- [ ] Verify AI Analyst exposes only Market Scenarios and Coin Analysis and calls the existing server-side `ai-analyst` function.
- [ ] Apply `202612230003_v10_watchlist_sync.sql`; verify Watchlist syncs across sessions/devices and search works in both Markets and Watchlist. Confirm local fallback when the migration is not yet deployed.
- [ ] Verify Heatmap filters use real 24-hour changes and tile sizing is based on available 24-hour turnover, not an invented market-cap value.
- [ ] Verify portfolio totals and allocations use locally entered holdings and current Bybit prices; no purchase P&L is claimed without transaction cost basis.
- [ ] Verify price alerts persist locally, trigger once when a fresh Bybit quote meets the condition, and create an in-app notification.
- [ ] Verify Android local notification permission and delivery when supported; do not claim remote push delivery while the app is closed.
- [ ] Apply `202612230002_v10_support_read_access.sql` after the support hardening migration; verify User A can read only their own ticket/messages and staff can read tickets as authorized.
- [ ] Verify the support screen no longer shows a table permission error after the migration is applied to the target Supabase project.
