# CRYPTEX AI V8 — manual test plan

Run these checks on the deployed HTTPS preview and, after Android packaging exists, repeat the applicable checks on a physical Android device.

## Authentication

- [ ] Register with a new email and valid password.
- [ ] Verify the configured email-confirmation behavior.
- [ ] Sign in with email/password.
- [ ] Sign in with Google from the exact production origin.
- [ ] Refresh the page and confirm the session is restored.
- [ ] Sign out and confirm protected pages are no longer available.
- [ ] Test expired/revoked sessions and network failures.

## Profile and consent

- [ ] Load profile fields from Supabase.
- [ ] Update name, bio, and Telegram; refresh and verify persistence.
- [ ] Test empty/long/invalid values and database errors.
- [ ] Verify consent gate behavior for a new user and previously accepted versions.
- [ ] Verify consent rows are stored with the correct user ID and document version.
- [ ] Confirm legal documents shown to users are final, not preview text, before production.

## Market data and chart

- [ ] Load Bybit spot tickers and verify symbol/price formatting.
- [ ] Open chart and confirm historical candles load.
- [ ] Confirm WebSocket kline, trade, and order-book updates.
- [ ] Switch symbols and intervals repeatedly; confirm old streams close.
- [ ] Simulate offline/network interruption and verify reconnect/error state.
- [ ] Test fullscreen, drawing tools, and small-screen layout.
- [ ] Confirm the UI does not present stale/mock values as live data.

## Academy and navigation

- [ ] Open every academy lesson.
- [ ] Test quiz correct/incorrect/no-answer states.
- [ ] Complete a lesson, refresh, and verify expected progress behavior.
- [ ] Close lesson using all close controls and Escape.
- [ ] Test all five bottom navigation items and every secondary section.
- [ ] Verify back navigation and modal behavior on Android.

## Support and roles

- [ ] User A creates a ticket and sends a message.
- [ ] User B cannot read or modify User A's ticket/messages.
- [ ] Staff can view assigned support tickets and reply.
- [ ] Staff can update allowed ticket statuses only.
- [ ] Ordinary users cannot perform staff actions by calling the database/API directly.
- [ ] Verify notification delivery, rate limits, and abuse handling once implemented.

## Referral, deletion, and admin

- [ ] Referral links attribute a new account server-side (currently not implemented).
- [ ] Self-referral and duplicate attribution are rejected (currently not implemented).
- [ ] Account deletion removes/deactivates the cloud account and handles related records (currently not implemented).
- [ ] Admin endpoint authenticates the session and checks server-side roles (endpoint currently absent).
- [ ] Owner-only role assignment/revocation is enforced server-side (currently not implemented).

## Android / RuStore

- [ ] Confirm package ID matches the RuStore pre-order.
- [ ] Build and install a debug APK.
- [ ] Test cold start, splash, back button, keyboard, safe areas, orientation, and network loss.
- [ ] Build a signed release artifact.
- [ ] Verify versionCode/versionName and signing certificate.
- [ ] Upload to RuStore test track and verify installation/update before production.

Record device, OS version, app build, test date, result, and screenshots/logs for every failed check.
