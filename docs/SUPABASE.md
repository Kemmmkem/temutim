# Supabase setup

TemuTim uses Supabase Auth and Postgres for its application backend. Start with a **new, empty development project**. Firebase test accounts and records are not imported or deleted by this setup.

## Local database

Install the Supabase CLI and Docker Desktop, then from the repository root run:

```powershell
supabase start
supabase test db
```

`supabase test db` runs the pgTAP role and row-level security checks in `supabase/tests/database/`. The local configuration enables email confirmation. Real email delivery to campus users requires a separately configured SMTP sender; do not put SMTP credentials in this repository.

The private-storage migration creates `portfolios`, `certificates`, and `competition-posters` buckets. Student attachments are limited to PDF/JPG/PNG, 10 MB, and the signed-in student's own folder. Poster objects are admin-managed; student poster reads will be enabled only with the competition publication rules, so drafts stay private.

## Flutter connection

The Flutter app must receive the Supabase project URL and public publishable/anon key at build time. These values are public client configuration; **never put a service-role or secret key in the app**. Keep local values out of version control and configure the confirmation and recovery redirect URLs in Supabase Auth to match the app deep link.

For a local Android build, supply the values without saving them in source:

```powershell
flutter run --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co --dart-define=SUPABASE_PUBLISHABLE_KEY=YOUR_PUBLIC_KEY
```

The app callback is `temutim://auth-callback`. Add it to Supabase Auth's allowed redirect URLs. If either public setting is missing, startup shows a setup message and does not fall back to Firebase.

## Roles

Every Auth signup receives the `student` role. User metadata supplied during signup is ignored. Student clients can read only their own role. Clients cannot insert, update, or delete role rows. A trusted project owner provisions an Admin or lecturer through the Supabase SQL editor after verifying the identity:

```sql
insert into public.app_user_roles (user_id, role)
select id, 'admin'
from auth.users
where lower(email) = lower('admin@upi.edu')
on conflict (user_id) do update set role = excluded.role;
```

Use `lecturer` for an approved lecturer. Do not expose the Supabase service-role key in Flutter, build arguments, screenshots, or chat. Do not grant elevated roles based only on a client-provided email domain.

## Firebase cutover

Firebase remains untouched while Supabase implementation and end-to-end tests are in progress. Remote Firebase Auth users, Firestore documents, Storage objects, rules, and Functions are not changed by local migrations. Disabling or deleting Firebase requires a separate cutover approval after Supabase has passed testing.
