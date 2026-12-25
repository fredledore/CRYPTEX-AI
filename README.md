# CRYPTEX AI

CRYPTEX AI is a mobile-first cryptocurrency market and analytics application. The active V10 development branch is `v10/modern-glass`; the V9 baseline remains preserved.

## Main application

- Web application and mobile interface: `mobile/www/index.html`
- Android wrapper: Capacitor 7 in `mobile/`
- Application ID: `com.cryptexai.app`
- Supabase schema and migrations: `supabase/`
- Android test build: `.github/workflows/android-test-apk.yml`

## V10 development direction

V10 is being implemented on `v10/modern-glass` with a restrained emerald glass visual system, a minimalist market dashboard, two AI Analyst tools (Market Scenarios and Coin Analysis), and a redesigned authentication flow. Existing Bybit, Supabase and OpenAI integrations must be preserved. New features are being introduced in staged commits and must not be described as production-ready until backend migrations and end-to-end tests pass.

## Current product scope

- Market overview and cryptocurrency lists powered by public Bybit Spot data.
- Trading charts and market details.
- AI Analyst with market scenarios and coin analysis through a server-side Supabase Edge Function.
- Profile, settings, notification center, Academy, support and referral interface.
- Android app shell with five main navigation destinations.

Existing working integrations and user data must be preserved during further changes. The client may contain only a Supabase publishable/anon key. Never embed service-role keys, OAuth client secrets, private exchange keys or bot tokens.

## Android build

The GitHub Actions workflow produces a **debug test APK**. It is not a signed production release and is not sufficient for RuStore publication. A protected signing setup and signed release artifact are still required.

## Release status

The app is not yet verified as production-ready. Review:

- `docs/RELEASE_READINESS.md` for current blockers.
- `docs/TEST_PLAN.md` for device and integration acceptance checks.
- `docs/RUSTORE_RELEASE_OWNER_INPUTS.md` for owner-provided legal and release information.

Do not describe unfinished modules as operational. In particular, remote push notifications, server-backed referral rewards, complete futures analytics/backtesting, production news aggregation, and production account deletion require deployment and end-to-end verification.

## Security

- Keep Supabase Row Level Security enabled and test it using separate user and staff accounts.
- Privileged role changes and staff operations must be authorized server-side.
- Never commit secrets, signing keys or keystore passwords.
- A successful debug build does not prove OAuth, privacy, security or store-release readiness.
