# CRYPTEX AI — owner inputs required for RuStore release

This file is intentionally a checklist. Do not replace placeholders with guessed data.

## Legal operator details
Provide the exact legal name / full name of the service operator as it must appear in the documents, country and legal address, public contact email, and any required registration/tax details. Confirm the operator's legal status and obtain review of the Russian-language terms, privacy policy and personal-data consent.

## Data processing
Confirm:
- what personal data is collected by Supabase, Google OAuth, support, analytics and crash reporting;
- purpose and legal basis for each category;
- storage location, retention periods, deletion/backup behavior and subprocessors;
- whether any data is transferred outside Russia and the applicable legal basis/notice;
- contact channel for privacy requests and withdrawal of consent.

## Account deletion
A server-side Supabase Edge Function can delete the authenticated user and cascade related records. Deployment requires the Supabase project to have the function deployed and the service-role key configured as a server-side secret. Never send that key to the app or commit it to Git. Confirm retention exceptions before enabling permanent deletion.

## Release signing
Create a release/upload keystore locally. Keep the keystore and passwords outside Git. Configure GitHub Actions secrets only after the owner has backed up the key securely. Needed secret names and exact workflow setup should be documented separately; do not paste secret values into chat or source files.

## RuStore listing
Provide final app icon, screenshots from the actual candidate build, public support contact, product description, age rating answers, privacy policy URL and the RuStore app/pre-order identifier. Confirm the registered package ID is `com.cryptexai.app`.

## External services
Confirm production Supabase project, redirect allow-list, Google OAuth configuration, Bybit public API usage, and any planned push/email provider. Do not provide service-role keys, OAuth client secrets, Telegram bot tokens or private exchange credentials in chat.
