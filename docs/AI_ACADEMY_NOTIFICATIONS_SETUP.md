# CRYPTEX AI — AI Analyst, Academy and notifications setup

Apply this before testing the new modules. The source changes do not deploy anything to the production Supabase project.

## 1. Database

Run in the production Supabase SQL Editor, after the existing support migration:

- `supabase/migrations/202612230001_ai_academy_notifications.sql`

It creates:
- `app_announcements`: published product updates, new-coin announcements and general notices. Authenticated users can read published rows; only trusted server/admin tooling should publish.
- `user_notifications`: per-user inbox schema with owner-only read/update access. Client inserts are intentionally revoked.
- `academy_progress`: cloud-synced completed lesson IDs and resume position, with per-user RLS.

The app currently stores its notification inbox locally and reads published announcements. The user_notifications table is reserved for a future trusted server-side delivery workflow.

## 2. AI Analyst

Deploy the Edge Function:

```bash
supabase functions deploy ai-analyst
supabase secrets set OPENAI_API_KEY=YOUR_SERVER_SIDE_KEY
supabase secrets set OPENAI_MODEL=gpt-4.1-mini
```

The function also uses the standard Supabase runtime variables. Keep the provider key in Supabase secrets only; never put it in HTML, APK, GitHub source, or a public client setting.

The function requires a signed-in Supabase user, enforces a server-side limit of 20 requests per UTC day per account, validates input length, applies a 30-second timeout, limits the market snapshot size, and returns a safe error when the provider is unavailable. Monitor provider usage and adjust the quota before public launch.

## 3. Academy

Three learning tracks are built from the existing ten lessons:
- Crypto market basics
- Technical analysis
- Risk and trading plan

Progress is saved locally for offline fallback and synced to `academy_progress` when a user is signed in. Verify progress survives sign-out/sign-in and a second device after the migration is applied.

The 72-hour course reminder is a local Android notification. Android notification permission must be granted by the user.

## 4. Notifications

The app can currently:
- show an in-app notification inbox;
- schedule local Android course reminders;
- detect symbols newly appearing in the app's tracked Bybit market list after the first baseline scan;
- read published release/product announcements from `app_announcements`.

To publish an update or a new-coin announcement, insert a row through a trusted Supabase admin/server workflow and set `published=true` and `published_at=now()`. Do not grant ordinary clients insert/update access to this table.

**Remote push when the app is fully closed is not configured yet.** That requires a Firebase project, Android `google-services.json`, Firebase Cloud Messaging setup, device-token registration, and a trusted server sender. The current local notifications must not be described as guaranteed remote push delivery.

## 5. Acceptance tests

- Ask AI Analyst a question while signed in; verify an answer from the configured model and verify no provider key appears in network responses or app files.
- Test missing key, invalid session, provider timeout and provider error.
- Start a course, complete a lesson, close/reopen the app, and verify resume position.
- Sign in on a second device and verify cloud progress after migration.
- Grant notification permission and verify the 72-hour reminder is scheduled.
- Publish a test announcement and verify it appears once in the inbox after app refresh.
- Verify newly detected Bybit symbols generate a notification only after the initial market baseline has been stored.
- Verify notification preference toggles suppress the matching notification categories.
