# CRYPTEX AI V8 GLOBAL — Supabase setup

This branch adds the database/security foundation. It does not claim that cloud sign-in is live yet.

## 1. Configure Supabase
1. Open the Supabase project already created for CRYPTEX AI.
2. In **Project Settings → API**, copy the **Project URL** and the **publishable/anon key**. These are client-side values; never use the service_role/secret key in the app.
3. In **Authentication → URL Configuration**, set the production Site URL and add the app's HTTPS callback/preview URLs to Redirect URLs.
4. In **Authentication → Providers → Google**, enable Google and paste the OAuth Client ID and Client Secret from Google Cloud. The Google Cloud authorized redirect URI must remain:
   `https://fslmcxlsfmqbdpprryob.supabase.co/auth/v1/callback`
5. Keep the OAuth Client Secret only in Supabase.

## 2. Create the database
Run `supabase/schema.sql` in the Supabase SQL Editor.
Then create the first owner account using Google or email/password. Find its UUID in Authentication → Users and run the owner bootstrap SQL at the bottom of the schema, replacing the placeholder UUID. Only that account should receive the `owner` role.

## 3. Security model
- RLS is enabled on profiles, roles, referrals, support tickets and support messages.
- Users can read/update only their own profile.
- Users cannot grant or edit roles from the client. Role-management endpoints must be implemented as server-side functions that verify the current user has the owner role.
- Staff access is limited to explicit owner/admin/support role records.
- Never put a Supabase service_role key, Bybit private key, Telegram bot token, or Google OAuth Client Secret in HTML, APK assets, or GitHub.

## 4. Values needed to finish app integration
Provide only:
- Supabase Project URL (expected host: `fslmcxlsfmqbdpprryob.supabase.co`)
- Supabase publishable/anon key

Do not send service_role/secret keys, OAuth Client Secret, passwords, or recovery codes. Once the public URL/key are supplied, wire the existing login/register UI to Supabase Auth (email/password + Google), replace local demo-session persistence, and connect profile/referral/support screens. Until then, the current preview continues to use its explicitly labelled local demo authentication.
