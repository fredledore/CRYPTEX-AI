# CRYPTEX AI V8 GLOBAL

CRYPTEX AI is currently a browser-based preview of the V8 interface. The repository does **not** yet contain a native Android/Capacitor project and does **not** produce an APK or AAB. Do not upload the HTML preview to RuStore as an Android release.

## Current source

- Main preview: `CRYPTEX_AI_V8_GLOBAL_PREVIEW.html`
- Entry page: `index.html`
- Supabase schema: `supabase/schema.sql`
- Supabase setup: `docs/SUPABASE_SETUP.md`
- Release status and blockers: `docs/RELEASE_READINESS.md`
- Manual test plan: `docs/TEST_PLAN.md`

The active development branch is `v8/supabase-auth-foundation`. The `main` branch is not the target of this V8 work.

## Run the preview

Serve the repository over HTTPS or from a local static web server. Open the preview HTML or the configured Pages URL. OAuth redirect URLs must match the exact deployed origin in Supabase.

The page loads Supabase JS and Lightweight Charts from public CDNs and calls the public Bybit market API/WebSocket. Internet access is required for those integrations.

## Current capabilities and limitations

Implemented in the preview: email/password and Google authentication through Supabase, profile read/update, Bybit public spot market data and chart stream, local interface modules, academy lesson UI, and initial support ticket flows backed by Supabase tables.

Not production-complete: native Android packaging, verified end-to-end testing, secure admin backend/API, server-backed referral processing, account deletion, finalized legal documents, production news aggregation, and a complete support/admin workflow. Some screens are informational previews and must not be represented as fully operational features.

## Security

- Only a Supabase publishable/anon key may be embedded in the client.
- Never commit Supabase service-role keys, Google OAuth client secrets, Bybit private keys, or Telegram bot tokens.
- Keep Row Level Security enabled and test policies with separate user and staff accounts.
- Client-side visibility checks are not authorization. Privileged actions must be authorized by a server-side endpoint or database policy.

## Before a RuStore release

Follow `docs/RELEASE_READINESS.md` and complete the manual checks in `docs/TEST_PLAN.md`. A successful static preview is not proof of a release-ready Android app.
