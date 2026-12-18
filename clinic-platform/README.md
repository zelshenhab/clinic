# Multi-clinic platform

Phase 1–3 mobile foundation and Phase 5 administration implementation for one Flutter application, a React staff dashboard, and an Express API backed by Supabase. This repository is not yet a production booking product. See [phase status](docs/phase-status.md).

## Run locally

Prerequisites: Node 22+, Flutter 3.41+/Dart 3.11+, Supabase CLI and Docker for a local database.

1. `npm ci`
2. `cp .env.example .env` and replace Supabase keys with the local values from `supabase status`.
3. `supabase start` then `supabase db reset` (local reset deletes local data).
4. `npm run dev:api`
5. Copy `apps/dashboard/.env.example` to `apps/dashboard/.env`, provide the API URL and public Supabase configuration, then run `npm run dev:dashboard`.
6. Configure `apps/mobile/config/local.json` as described in [mobile setup](apps/mobile/README.md), then run Flutter with `--dart-define-from-file=config/local.json`.

The dashboard provides authenticated, clinic-scoped staff administration. Without the API/database it displays a retryable error, never fabricated successful data. Flutter now provides clinic selection, public catalog browsing, a four-tab shell, persisted localization, and Supabase phone-authentication integration. Live OTP delivery and verification still require external setup and have not been tested.

`npm run build` and `npm test` verify the JavaScript/TypeScript workspaces. Run `flutter analyze` and `flutter test` inside `apps/mobile`. UUID clinic keys are separate from the `clinic_001` / `clinic_002` slugs. All demo catalog values are fictional.

Never put the service role key in a client environment. Client builds receive only Supabase URL and public anon/publishable key. `.env` is ignored. Dependency versions and lockfiles are resolved and recorded for reproducible installation.

See [architecture](docs/architecture.md), [security](docs/security.md), and [API specification](docs/openapi.yaml).

[Phase 2 delivery and limitations](docs/phase-2.md) · [File inventory](docs/phase-2-files.md)

[Phase 3 delivery and limitations](docs/phase-3.md) · [Catalog API guide](docs/catalog-api.md) · [Phase 3 file inventory](docs/phase-3-files.md)

[Phase 5 delivery and local verification](docs/phase-5.md). Hosting and server setup are deferred in the current scope.

[Phase 5 doctor workspace](docs/phase-5-doctor.md): private doctor appointments, patients, calendar, requests and administrator approval. Apply incremental migration 007 after the existing schema before using these routes.

[Direct doctor availability, mobile booking and performance update](docs/availability-and-performance.md). Apply migration 008 after the earlier migrations.

[Family profile and add to calendar](docs/family-and-calendar.md). Apply migration 011 after 010.

[Medical documents](docs/medical-documents.md). Apply migration 012 after 011.

### Local demo phone (no Twilio / SMS)

For local development only, set `DEV_PHONE_LOGIN=true` in the root `.env` and `"DEV_PHONE_LOGIN": true` in `apps/mobile/config/local.json`; restart the API and run Flutter with `--dart-define-from-file=config/local.json`. Sign in with country code **+1**, phone **2025550123**, code **123456**. The phone fields are prefilled and the login page labels this as a local test. Complete the patient name after the first login.

This creates a dedicated Supabase test patient and uses a real session for booking, profile, family, documents and private updates. Supabase must be available and database migrations must already be applied. It sends no SMS and requires no Phone provider. The backend accepts only this fixed phone on loopback connections, requires both development mode and the explicit flag, rate-limits attempts, and rejects staff/unmarked accounts. Password authentication uses a separate client so the service-role database client is never signed into a patient session. Production routes and Flutter release builds ignore the demo flags. Disable the flags to return to normal phone OTP. The test account's server-derived password depends on the service key; if rotating it, remove/recreate only the dedicated demo account.

[Doctor availability board and outside-schedule booking](docs/admin-availability-board.md). Apply migration 013 after 012.

[Design system and motion](docs/design-system.md).

Doctor ratings and reviews: patients can rate a finished visit (1–5 stars, optional comment) from the Appointments history; doctor cards show the published average and count. Apply migration 014 after 013. Reviews are stored server-side only (no browser database access); staff can hide a review by setting `doctor_reviews.status='hidden'`.

### Production deployment

- `NODE_ENV` defaults to `production` when unset; local development sets `NODE_ENV=development` in `.env`. The Docker image sets it explicitly.
- Appointment reminders and waitlist offers run inside the database every minute through `pg_cron` (migration 015). Apply it in the Supabase SQL Editor; this is required on serverless hosts such as Vercel, where the API process is not kept running. The API's own timer stays as a fallback and both can run at once safely.
- Set `TRUST_PROXY=1` when the API runs behind one reverse proxy or load balancer (Railway, Render, Fly, nginx). Without it, every user shares the proxy's IP and the per-IP rate limit (120 requests/minute) applies to all users together.
