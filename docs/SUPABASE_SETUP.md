# CRYPTEX AI V9 — Supabase setup

The V8 preview now uses Supabase Auth for email/password and Google sign-in. The browser client uses only the Supabase publishable key.

## 1. Configure Supabase Auth
1. Open the existing CRYPTEX AI project.
2. In **Authentication → URL Configuration**, set the Site URL to the real HTTPS origin where the app will be hosted.
3. Add that same origin to **Redirect URLs**. Add any separate staging/preview origin too. OAuth redirects use `location.origin`, so the exact origin must be allow-listed.
4. In **Authentication → Providers → Google**, enable Google and enter the Google OAuth Client ID and Client Secret from Google Cloud.
5. In Google Cloud, keep this authorized redirect URI:
   `https://fslmcxlsfmqbdpprryob.supabase.co/auth/v1/callback`
6. Keep the Google OAuth Client Secret only in Supabase. Never add it to HTML or GitHub.

## 2. Create the database
Run `supabase/schema.sql` in the Supabase SQL Editor.
Then create/sign in to the first CRYPTEX AI account. Find its UUID in **Authentication → Users** and run the owner bootstrap SQL at the bottom of `supabase/schema.sql`, replacing the placeholder UUID. Assign the `owner` role only to the owner's account.

## 3. App configuration
The preview HTML contains the project URL and publishable key. A publishable/anon key is intended for browser use when Row Level Security is correctly enabled. Never use a service_role or secret key in the app.
The app currently supports:
- Email/password sign-up and sign-in.
- Google OAuth sign-in.
- Supabase-managed persistent sessions and sign-out.
- Loading the signed-in user's display name from `public.profiles`.

Email confirmation may be required depending on the Supabase Auth settings. If enabled, a new user must confirm the email before signing in.

## 4. Deploy account deletion

The V9 security settings now call the `delete-account` Supabase Edge Function. The function source is `supabase/functions/delete-account/index.ts`.

1. Install and authenticate the Supabase CLI in a trusted local environment.
2. Link the correct production project: `supabase link --project-ref YOUR_PROJECT_REF`.
3. Confirm the project has the required server-side `SUPABASE_URL` and `SUPABASE_SERVICE_ROLE_KEY` secrets. Supabase provides these to Edge Functions; never copy them into the app, source control, or chat.
4. Deploy: `supabase functions deploy delete-account`.
5. Verify the function is deployed to the same Supabase project configured in the app.
6. Test with a disposable account. Confirm an unauthenticated request is rejected, a valid session can delete only its own account, and the Auth user plus related rows are removed according to the database foreign-key cascade and retention policy.

The app's delete button is not production-ready until this function is deployed and the end-to-end deletion test passes. Review legal retention/backup obligations before enabling permanent deletion.

## 5. Deploy support hardening migration

The support UI now uses transactional RPC functions for ticket creation and replies. Apply `supabase/migrations/202612220001_support_hardening.sql` in the production Supabase SQL Editor (or through your controlled migration workflow) before using the updated app. The migration creates:

- `create_support_ticket`: creates the ticket and its first message atomically, preventing empty tickets if message insertion fails;
- `send_support_message`: verifies the authenticated user is the ticket owner or staff, rejects closed tickets, inserts the reply and updates status to `answered` for staff or `open` for the customer.

The RPC functions are now the only supported write path for ticket creation and replies. The hardening migration drops direct-insert policies and revokes direct INSERT privileges on `support_tickets` and `support_messages`, so clients cannot bypass the atomic-create and closed-ticket checks. It also disables direct referral inserts until a trusted server-side attribution workflow exists. Test with separate ordinary-user and staff accounts. Do not assign staff roles to users for testing in production without explicit authorization.

## 6. Security and remaining work
- RLS is enabled on profiles, roles, referrals, support tickets and support messages.
- Users can read/update only their own profile.
- Users cannot grant or edit roles from the client. Role-management endpoints must be implemented as server-side functions that verify the current user has the owner role.
- Staff access is limited to explicit owner/admin/support role records.
- Referral and support UI still need to be connected to the database.
- The admin panel still needs secure server-side endpoints; do not expose service-role credentials in the client.
- Never put a Supabase service_role key, Bybit private key, Telegram bot token, or Google OAuth Client Secret in HTML, APK assets, or GitHub.

## 7. Testing
1. Finish the Supabase settings above and run the SQL schema.
2. Open the deployed HTTPS preview (not the GitHub source-code page).
3. Test email registration and sign-in, then Google sign-in.
4. If OAuth returns a redirect error, check that the exact app origin is listed in Supabase **Redirect URLs**.
