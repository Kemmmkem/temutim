# TemuTim Full Supabase Migration Design

Date: 2026-10-23
Status: Design approved in conversation; awaiting written-spec review

## Goal

Replace the app's Firebase runtime backend with Supabase for a zero-billing development setup. Firebase dummy accounts and application data are not migrated. The Supabase project starts with an empty dataset, and test users register again. Keep the existing Firebase project untouched until the Supabase app passes end-to-end checks and cutover is explicitly approved.

## Current Firebase dependencies found in the Flutter source

- Firebase Authentication for student, lecturer, and admin sign-in, account restoration, password recovery, and email verification.
- Cloud Firestore for student profiles, student directory/readiness, team needs, lecturer enrollments and activities, activity rosters and members, invitations, competitions, admin audit history, and realtime admin summaries.
- Firebase Storage for profile portfolio and certificate attachments. Competition poster storage must be verified during implementation audit.
- Firebase Cloud Functions for the optional six-digit email verification flow and proposed server-side admin metric aggregation. The admin aggregation Functions were not deployed because the project is on Firebase Spark.

## Proposed target architecture

1. **Supabase Auth** owns student and lecturer accounts. Email confirmation and password reset use Supabase Auth flows. Admin users are provisioned out-of-band by a trusted project owner; the client never grants its own role.
2. **Postgres** stores normalized application entities: profiles, student readiness, team needs, lecturer accounts, lecturer activities, activity roster/member records, invitations, competitions, and immutable competition audit entries. Existing entity IDs and relationships are retained where practical; because the Firebase user records are not imported, new Supabase user IDs become the primary identity and no legacy user mapping is required for dummy records.
3. **Row Level Security** is enabled on every exposed table. Students can read/update only their own profile and needs, lecturers only their own account and activities plus allowed invitation workflows, students can read published eligible competitions, and admins have explicit management/report access. Role metadata is managed only through trusted server/dashboard operations; no service-role secret is shipped in the Flutter app.
4. **Postgres triggers/functions** maintain a bounded `admin_dashboard_metrics` summary from relevant table changes. The summary contains counts and allowlisted categories only. Admin clients subscribe to that summary through Supabase Realtime. Trigger processing should be transactionally consistent with the source write.
5. **Supabase Storage** uses private buckets for portfolios, certificates, and any competition posters. Object paths are scoped to the authenticated owner; RLS policies govern upload/read/delete. The app uses authenticated access or short-lived signed URLs rather than public file URLs.
6. **Email verification:** use the native Supabase Auth confirmation flow first; do not reimplement OTP until required. Supabase's built-in SMTP is restricted to organization members and currently limited to two emails per hour, so real delivery to campus users requires a separately selected SMTP provider and verified sender configuration. This is a launch dependency, not part of database migration.

## Data reset and cutover

- Do not delete Firebase Auth users, Firestore documents, or Storage objects during implementation. Their contents are dummy, but keep them available as a rollback reference until the new app has passed tests.
- Create a separate Supabase development project and start it empty.
- After successful Supabase end-to-end testing, ask for explicit final cutover approval before removing or disabling Firebase resources. No production or external service is created/configured as part of code implementation without that approval.

## Flutter implementation scope

- Replace Firebase initialization and Firebase dependencies with `supabase_flutter` configuration.
- Replace account services, email code service, Firestore repositories, Firebase Storage access, and Firebase-specific error handling.
- Preserve existing screens and product behavior while adapting data models and query semantics to Postgres.
- Replace custom-claim checks with protected Supabase role metadata plus matching RLS checks.
- Add SQL migrations, constraints, indexes, RLS policies, trigger functions, and seed instructions for the initial admin.
- Add local development instructions and tests for authorization, realtime metric changes, profile/file ownership, invitations, and competition state transitions.

## Non-goals

- Importing any Firebase dummy users, Firestore records, or Storage files.
- Enabling Firebase Blaze, deploying Firebase Functions, or deleting Firebase resources.
- Purchasing or configuring an SMTP provider.
- Public launch, app-store release, or changing the visual design.

## Acceptance criteria

- Flutter app can register, verify email, sign in, recover password, and sign out through Supabase Auth.
- Admin access cannot be self-assigned from the client; unauthorized student/lecturer tokens cannot access admin tables or metrics.
- Core profile, collaboration, lecturer, invitation, and competition flows work with Postgres data and existing screen behavior.
- Certificate/portfolio uploads remain private and users cannot read another user's files.
- Admin dashboard metrics update through Realtime after source-table changes and do not expose names, NIMs, email addresses, or file metadata.
- Automated tests cover the role/RLS boundaries and key transactional paths; Flutter analyzer and tests pass.
- Firebase project remains unchanged until explicit cutover approval.

## Risks and decisions to resolve during implementation planning

- SMTP provider and sender domain are required before campus-wide email confirmation can work; free provider limits and deliverability must be checked against intended test volume.
- Firestore transactions and listeners have different semantics from Postgres transactions and Supabase Realtime; repository behavior needs targeted tests.
- Student/lecturer role assignment and lecturer enrollment currently combine Auth claims and Firestore records; target source of truth must be carefully defined in SQL and RLS.
- Database backups are limited on Supabase Free; development data must be exportable and treated as disposable.
- Competition poster storage location and all exact table fields must be verified from the full source before schema migrations are written.
