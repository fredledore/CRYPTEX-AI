# CRYPTEX AI V8 — release readiness audit

**Audit scope:** repository branch `v8/supabase-auth-foundation`, current HTML preview, Supabase setup notes, and SQL schema.

**Important:** this is a source-level review. It is not a successful browser/device QA run, penetration test, legal review, or RuStore validation.

## Repository inventory

| Path | Purpose | Status |
|---|---|---|
| `CRYPTEX_AI_V8_GLOBAL_PREVIEW.html` | Single-file web preview and client logic | Present; requires runtime QA |
| `index.html` | Entry/redirect page | Present |
| `supabase/schema.sql` | Database tables, triggers, RLS policies, consent records | Present; must be applied and tested against the target project |
| `docs/SUPABASE_SETUP.md` | Auth and database setup | Present |
| `README.md` | Project overview | Present |
| Android Gradle/Capacitor project | Native Android packaging | **Missing** |
| Automated test/build workflow | Repeatable build and regression checks | **Missing** |

## Implemented in the preview

- Supabase email/password registration and sign-in.
- Google OAuth through Supabase; exact deployed origins must be allow-listed.
- Cloud profile read/update.
- Bybit public spot ticker, candle history, WebSocket chart updates, trades and order book.
- Five-item mobile navigation, additional sections, academy lesson interface and local lesson progress.
- Support ticket/message client flows and related database tables/RLS policies.

These are implementation claims based on source inspection. They are not a statement that every path has passed runtime testing.

## Known release blockers

1. **Android package is absent.** There is no Gradle project, Capacitor configuration, Android manifest, signing setup, or APK/AAB build workflow. The HTML file is not an installable Android package.
2. **No automated QA pipeline.** There is no repository test suite or CI workflow proving syntax, browser behavior, or Android build success.
3. **Admin backend is absent.** The preview checks `/api/admin/me`, but no matching server route is present in this repository. Do not treat the admin panel as operational. Role assignment must remain server-side and owner-authorized.
4. **Referral processing is preview-only.** Referral codes/counts use browser-local storage; there is no verified server-side attribution, anti-self-referral protection, or reward ledger.
5. **Account deletion is incomplete.** The current action removes selected local browser keys; it does not delete the Supabase Auth account or associated cloud records.
6. **Legal documents are drafts.** The in-app texts are marked preview and do not contain the complete operator details and processing disclosures needed for public launch. The consent versions are preview versions. Obtain a legal review and publish finalized, versioned documents before collecting production consent.
7. **News is not connected.** The news screen describes a future aggregator and does not provide a production news feed.
8. **Support requires end-to-end validation.** Ticket creation and message flows exist in the client/schema, but staff reply, status changes, authorization, notifications, and abuse/rate-limit handling need tests and possibly server-side hardening.
9. **External dependencies require resilience checks.** Supabase JS and Lightweight Charts load from CDNs; Bybit REST/WebSocket and course images depend on external network services. Test failures, timeouts, reconnects, and offline behavior.
10. **Data persistence is mixed.** Some preview features/progress remain local to the browser and do not sync across devices.

## Security review points

- The client contains a Supabase publishable key, which is intended for public clients; this is safe only with correctly configured RLS and grants.
- Never ship a service-role key, OAuth client secret, Bybit private API key, or Telegram bot token in HTML, APK assets, or Git.
- Test RLS with at least two ordinary users and separate staff roles. Confirm users cannot read another user's profile/tickets/messages or modify roles.
- Do not rely on hidden UI, local flags, or client-side role checks for privileged operations.
- Add server-side validation, rate limiting, audit logging, and secure secret storage before enabling privileged operations.

## Release gate

Do not mark the app ready for RuStore until all of these are true:

- [ ] Native Android project created and package ID confirmed against the RuStore pre-order.
- [ ] Debug APK installed and tested on a physical Android device.
- [ ] Release AAB/APK built with a protected signing key and documented recovery process.
- [ ] Google OAuth works from the final Android package and production domain.
- [ ] All Supabase migrations applied; RLS tests pass for user, support, admin, and owner roles.
- [ ] Account deletion actually deletes/deactivates the cloud account and handles related data lawfully.
- [ ] Admin API exists and verifies roles server-side; owner-only role assignment is enforced.
- [ ] Referral backend and reward rules are implemented, or the feature is hidden until ready.
- [ ] Legal texts, privacy disclosures, consent flows, operator details, and data retention are finalized and reviewed.
- [ ] Support workflows and notifications are tested.
- [ ] Market data, chart reconnects, empty/error states, and mobile layouts pass device QA.
- [ ] RuStore privacy, data safety, screenshots, icon, age rating, and release metadata are complete.
- [ ] Release build passes regression tests and is uploaded to RuStore's test track before production.

## Audit conclusion

The repository is a substantial web preview and Supabase foundation, not a finished Android release. It is not accurate to say that all functionality is fully working or that the app is ready to upload as a binary. Complete the blockers above and record test evidence before release.
