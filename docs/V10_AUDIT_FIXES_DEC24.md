# CRYPTEX AI — V10 audit fixes (24 Dec 2026)

This branch is a safe continuation of `v10/modern-glass`. It does not replace the V10 application or remove existing modules.

## Applied in this tranche

- Replaced text-only coin marks with lazy-loaded CoinCap icon images and readable ticker fallbacks.
- Applied the same coin mark to the primary market list and main dashboard mover rows.
- Made the launch splash animation one-shot per app runtime, so auth/session refreshes do not replay the full launch animation.
- Added narrow-screen overflow safeguards for mobile market and dashboard layouts.
- Enabled Android build workflow on this audit branch and on `main`.

## Important limitations

- Referral rewards remain a local preview; do not display them as server-confirmed rewards.
- A CRYPTEX internal coin/gift ledger is not present in the V10 client/backend schema reviewed for this tranche.
- Local price alerts are device-local; remote push delivery requires a push provider and deployment.
- The Android workflow produces a debug test APK, not a signed store release.
- Physical Android QA and end-to-end testing against the target Supabase project are still required.

## Next gates

1. Verify coin icons and fallback rendering on Android and slow networks.
2. Run Android build and source validation from this branch.
3. Test login, password recovery, AI Analyst, support, watchlist sync, notifications and account deletion with separate test accounts.
4. Add server-backed referral rewards and internal CRYPTEX coin/gift accounting only with a ledger, idempotency, abuse controls and RLS.
5. Prepare a signed release build only after store owner inputs, privacy/legal texts and device QA are complete.

## Connected Supabase project checks

- The target Supabase project is active and the `ai-analyst` Edge Function is deployed with JWT verification enabled.
- All nine V10 SQL migrations listed by the repository are present in the target project's migration history.
- The public tables inspected have RLS enabled.
- The `user_roles` table currently has zero rows. Owner/admin/support tools therefore have no configured role assignment in this project; do not silently grant an owner role without confirming the intended account.
- Supabase security checks report leaked-password protection disabled and six callable `SECURITY DEFINER` functions. The inspected functions reject missing auth and scope writes to `auth.uid()` or ticket ownership; the warnings still need a deliberate review. Anonymous execution is disabled for these functions.
