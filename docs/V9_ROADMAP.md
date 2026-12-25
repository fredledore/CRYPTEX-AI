# CRYPTEX AI V9 — Global Evolution Roadmap

## Product direction
- Visual direction: Minimal Luxury.
- Scope: full V9, delivered in controlled milestones.
- Primary priority: visual quality and coherent product experience.
- Compatibility rule: preserve the V8 implementation and existing working flows; do not remove or replace functioning integrations with placeholders.
- V9 work is isolated on `v9/minimal-luxury-global`. Do not merge into `main` or the V8 branch until reviewed and tested.

## Design system
1. Establish a restrained palette, consistent typography, spacing, radii, borders, and elevation.
2. Use quiet motion for transitions and data emphasis; respect reduced-motion preferences.
3. Keep navigation compact and put secondary destinations in the existing “More” area.
4. Maintain responsive layouts for narrow phones, tablets, and desktop.
5. Provide accessible contrast, focus states, and touch targets.

## Product workstreams

### 1. Core experience
- Refresh Home, Markets, Trade, AI, Assets, and More with one design language.
- Preserve Bybit market data, charting, demo trading, saved assets, profile, and existing V8 flows.
- Add loading, empty, offline, and error states instead of silent failures.

### 2. Internationalization and display preferences
- Prepare a translation system for Russian, English, German, and additional locale packs.
- Separate UI locale from market display currency.
- Support USD, EUR, and additional display currencies with explicit conversion source and update time.
- Do not imply that changing display currency changes account balances or executes currency conversion.

### 3. Responsive experience
- Test phone portrait/landscape, tablet, and desktop widths.
- Keep charts, tables, dialogs, navigation, and academy content usable at each breakpoint.
- Support safe areas and keyboard/assistive navigation.

### 4. Unified notifications
- Centralize in-app notification preferences and event rendering.
- Define categories, read/unread state, quiet hours, and delivery status.
- Add push/email/Telegram delivery only after secure backend configuration and explicit user preferences.

### 5. Roles and administration
- Owner-only role assignment and revocation.
- Enforce authorization server-side; never trust hidden UI or local storage for privileges.
- Audit role changes and sensitive admin actions.
- Keep the owner identity bootstrap secure and documented.
- Existing admin endpoint gaps remain a release blocker until a real backend route and authorization tests exist.

### 6. CRYPTEX Academy 2.0
- Convert course units into short video-led lessons with chapters, captions/transcripts, playback progress, and knowledge checks.
- Add original animated explainers for candles, order books, volatility, risk sizing, and market structure.
- Include interactive charts and safe simulated examples.
- Use only verified, licensed or original video sources; do not ship fake player controls or unverified embeds.
- Preserve existing course text and completion records during migration.

### 7. Reliability and release readiness
- Add automated syntax/build checks and regression tests.
- Test Supabase auth/profile persistence, Bybit REST/WebSocket reconnects, charts, demo trading, support, referrals, and account flows.
- Add security review for RLS, secrets, admin permissions, and data deletion.
- Package Android using a maintained native wrapper/build pipeline only after browser and device QA.
- Keep RuStore APK/AAB packaging separate from the HTML preview.

## Milestones
- M0 — Branch and visual foundation: completed initial branch creation and first Minimal Luxury pass.
- M1 — Core screens: initial Market Intelligence home, compact market overview, Premium TradingView-style chart shell, redesigned live trade feed, and watchlist-based Assets screen implemented on the V9 branch. Browser/device regression and visual QA remain pending before M1 can be considered release-complete.
- M2 — Academy: implement video player integration, chapter navigation, captions/transcripts, animated explainers, quiz and progress persistence.
- M3 — Global preferences: locale/currency framework and responsive QA.
- M4 — Notifications and admin: backend-backed delivery, owner-controlled roles, audit trail and security tests.
- M5 — Regression and release: automated checks, browser/device QA, Android package, release documentation.

## Current limitations
The first V9 commit is a visual foundation and Academy layout preview, not a completed video platform. No real video catalogue, locale engine, currency conversion service, push delivery backend, or secure admin backend is claimed as implemented. These require verified sources and backend work before production.
