# Admin mode backend

This directory contains Admin competition management, realtime campus aggregates, Firestore rules/index candidates, and server-only claim/backfill utilities.

## Collections

- `competitions/{competitionId}` stores schema version 1 competition records. Only verified Admin claims can create or change them. Verified campus users can read records only while `status == published`, the deadline is still open, and `targetAudience` contains `student`.
- `adminAuditLogs/{competitionId}_{revision}` stores one immutable entry per competition revision. A competition write and its matching audit entry must be committed in the same transaction.
- Cloud Functions maintain `adminDashboardMetrics/current` from student profiles, active readiness entries, team needs, Lecturer activities, rosters/members, invitations, and competition records. The document contains bounded counters and allowlisted category totals only; it has no names, NIMs, email addresses, file metadata, or storage paths.
- Admin reads that one summary document through a realtime Firestore listener. Internal source contributions, deduplication records, and hashed student membership references are server-only. Admin clients do not read raw student or collaboration records to build these totals.
- Cloud Functions run in `asia-southeast2`. New writes are reflected after the Firestore trigger processes them; this is near-real-time, not a synchronous transaction with the student save. `updatedAt` is shown in the UI so a delayed or cached summary is distinguishable from a fresh one.

The Flutter client uses server timestamps for `createdAt`, `updatedAt`, `publishedAt`, and `occurredAt`. A revision precondition prevents silently overwriting another Admin's edit.

## Provision an Admin

Run this only from a trusted workstation or CI identity that has Firebase Admin privileges. Application Default Credentials must point to the explicitly selected Firebase project. Never copy a service-account key into this repository or the Flutter app.

```powershell
npm install
firebase use <confirmed-project-id>
$env:GOOGLE_CLOUD_PROJECT = '<confirmed-project-id>'
npm run set-admin -- admin@upi.edu
```

The script requires a verified `@upi.edu` Firebase Authentication user, preserves unrelated claims, sets `role: admin`, and revokes existing refresh tokens. The user must sign in again.

## Rules deployment warning

`firestore.rules` remains the isolated Admin-only candidate. `firestore.merged.rules` is the candidate used by `firebase.json`; it retains the complete current Student/Lecturer/invitation rules and adds competition/audit permissions plus Admin-only `get` access to `adminDashboardMetrics/current`. Internal metric collections deny all client access. Do not deploy a feature-folder ruleset over production without confirming it is the current complete rules source.

## Initial aggregate backfill

The backfill uses the same normalizer and transactional source ledger as live triggers. Running it more than once does not double-count unchanged documents; it can also catch up existing records after the function is deployed. The dry run prints only allowlisted metric totals and counts.

From this directory, in a trusted environment with Application Default Credentials for the intended project:

```powershell
cd functions
npm install
$env:GOOGLE_CLOUD_PROJECT = '<confirmed-project-id>'
npm run backfill:admin-metrics -- --dry-run --project-id $env:GOOGLE_CLOUD_PROJECT
npm run backfill:admin-metrics -- --apply --project-id $env:GOOGLE_CLOUD_PROJECT
```

Review the project ID and dry-run totals before `--apply`. The Admin SDK identity needs read access to the source collections and read/write access to the three internal collections plus `adminDashboardMetrics`. Do not run the apply command against production until the target project and totals are deliberately confirmed. For a full rebuild after correcting the schema, stop metric triggers, back up the summary/internal collections, clear only those metric collections with an authorized operator, redeploy the corrected functions, then run the backfill. Never clear source application collections.

No production deployment or backfill is performed by this implementation. Deploying Cloud Functions requires an eligible Firebase billing plan. `firebase.json` points at merged rules/index files so the candidate can be reviewed and emulated, but it is not deployed automatically.

## Scheduled lifecycle

The `functions/` package contains two idempotent scheduled functions. One publishes due `scheduled` records every 15 minutes and one marks published records `ended` after their registration deadline. Both re-read each document in a Firestore transaction, increment its revision, and write a system audit entry. Scheduled Functions require an eligible Firebase billing plan and explicit deployment authorization.
