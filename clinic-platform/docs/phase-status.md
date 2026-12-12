# Delivery status

## Phase 1

Implemented: monorepo workspaces, Android/iOS Flutter bootstrap, Russian/English ARB files, mobile network/failure groundwork, Cubit cancellation groundwork, React clinic catalog shell, Node configuration validation and error handling, health/public clinic endpoints, reusable authentication/RBAC helpers, shared contracts, SQL schema for all requested tables, composite tenant foreign keys, RLS and Realtime publication, overlapping-booking exclusion, deterministic repeatable catalog seeds, build and foundation tests, container API configuration.

Pending verification: migrations against a live Supabase instance; native Android/iOS binary builds. No hosted Supabase credentials were provided. Docker/PostgreSQL are unavailable on this host.

Demo patient profiles and appointments are intentionally deferred until the development auth seeder can create valid auth identities; no auth.users internals or real patient information are fabricated. Dashboard statistics will be derived from those records in Phase 5. Foundation tests do not claim to verify the later booking or realtime flows.

## Phase 2

Implemented: design system, complete RU/EN static localization and preference persistence, clinic selection/UUID restoration, domain cancellation and scoped state invalidation, go_router guards, real Supabase OTP adapter with secure storage/refresh/logout, profile completion APIs, four-tab shell and initial real catalog/personal appointment views. See [delivery](phase-2.md) and [files](phase-2-files.md).

Live SMS delivery/verification, migration execution and native device builds remain unverified. No fake OTP or session exists. This is not a production-verified authentication release.

## Phase 3

Implemented: API/database-backed clinic home, promotion carousel/list, searchable paginated doctor/specialty/service catalogs, clinic-specific professional details/services/prices, related-record navigation, scoped request cancellation/invalidation, cached images with original SVG placeholders, RU/EN localization, validated read-only booking preparation and guarded personal notification reads. Migration 003 adds catalog metadata, indexes and server-only catalog views; the revised seed targets 10/9 doctors, 8/7 specialties, 20/18 services and 4 promotions per clinic. See [delivery and limitations](phase-3.md), [source inventory](phase-3-files.md) and [API guide](catalog-api.md).

Verified locally: Flutter analysis and 43 tests; TypeScript/Vite builds; 27 backend and 1 dashboard tests. Supabase SDK/HTTP and mobile transport tests use controlled test-only responses. Live Supabase migrations/seeds/RLS, SMS and native/device behavior remain unverified. No production completeness or live end-to-end success is claimed.

## Phase 4 integration

Shared SQL availability, booking, rescheduling and cancellation now serve staff and patient API routes. The Flutter booking/confirmation screens and patient Realtime consumer remain pending; the existing mobile catalog and authentication phases are preserved.

## Phase 5

Implemented locally: RU/EN staff authentication, authorized clinic selection, overview and analytics, appointments, day/week/month calendar, doctors, specialties, services, promotions, patients, schedules, clinic settings, staff management and global booking settings. Backend membership checks, tenant SQL predicates, shared booking transactions, private Realtime audiences, uploads and audits accompany the interface. See [delivery and verification](phase-5.md).

Acceptance remains pending live Supabase Auth, invitations, Storage and private Realtime verification. Hosting and server configuration are explicitly deferred at the user's request. No deployment or production-completeness claim is made.

## Phase 5 doctor extension

Implemented: dedicated doctor workspace in the existing dashboard, server-derived doctor identity, own appointment/calendar/patient/profile reads, real SQL statistics, safe status actions, durable notifications and clinic-scoped private updates. Added schedule/day-off/vacation/rescheduling requests with administrator review, atomic conflict checks and stale schedule protection. See [doctor delivery](phase-5-doctor.md).

Verified locally through migrated SQL, HTTP/UI tests, browser doctor/admin workflows, production builds and Flutter regressions. Migration 007 and real doctor staff assignments still need application/provisioning on the hosted project; live provider and mobile booking acceptance are not claimed complete.

## Direct availability and booking integration (2026-10-16)

Implemented doctor-owned direct schedule editing, public non-identifying available slots and Flutter date/slot selection with authenticated booking/receipt and automatic invalidation. This supersedes mandatory approval for ordinary doctor availability edits; existing booking conflicts remain protected. Dashboard route/data preparation, scoped freshness policies, stable pagination and concurrent-only Auth lookup sharing improve navigation. See [delivery and performance evidence](availability-and-performance.md). Hosted migration 008 and live OTP/WebSocket acceptance remain required.

Full-day availability update: the doctor weekly editor now covers all 24 hours/day, split periods and end-of-day 24:00. Migration 009 extends the shared validator and existing-booking conflict checks to midnight boundaries. See the availability delivery report.

## Patient experience extension (October 16)

Implemented locally: patient cancellation/rescheduling with editable clinic notice policy, durable in-app booking notifications and scheduled reminders, notification read state, doctor/service/day waitlists with availability offers, doctor week copying/day-off/vacation controls, reception/doctor arrival queues, public nearest-time search by specialty and Flutter private live refresh. See [activation, behavior and delivery limits](patient-experience.md). Migration 010 follows 009. Hosted migration execution and external phone push/SMS/email remain pending; in-app records and the API background worker are implemented without an external delivery provider.

## Family profile and calendar export (2026-10-26)

Implemented locally: patient family members (no separate logins) with booking on their behalf, staff-visible attending name with account holder, and system-calendar export for receipts and upcoming appointments. See [delivery](family-and-calendar.md). Migration 011 follows 010; hosted execution and on-device calendar behavior remain unverified.

## Medical documents (2026-10-26)

Implemented locally: staff and the patient's own doctor upload reports, lab results and imaging (PDF/JPEG/PNG) from the dashboard into a private bucket. Patients open them in Flutter through short-lived signed links, including family members' documents, with in-app notification. See [delivery](medical-documents.md). Migration 012 follows 011. Hosted Storage and device viewing remain unverified. Gosuslugi (ESIA) sign-in is not implemented: it requires clinic registration with Mintsifry and certified cryptography.

## Availability board, outside-schedule booking and motion (2026-12-11)

Implemented locally: a dashboard board of every doctor's day (free, booked, breaks, blocks), administrator-only booking outside the schedule with overlap protection, and shared motion (entrances, press feedback, state cross-fades) in the app and dashboard, respecting reduced motion. See [board](admin-availability-board.md) and [design system](design-system.md). Migration 013 follows 012 and has not been applied to the hosted project.
