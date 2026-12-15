# Real Team Invitations Implementation Plan

> **Goal:** Replace student invitation previews with a secure Supabase-backed flow in which invitations appear in the recipient's Inbox and accepting one creates real team membership.

**Architecture:** Supabase owns invitations and accepted memberships. Flutter communicates through two guarded RPC operations and subscribes to invitation/member rows for live UI updates. Existing preview classes remain available only for isolated previews/tests, while authenticated app flows use the real repository.

**Tech stack:** Flutter/Dart, Supabase Postgres, Row Level Security, Postgres RPC, Supabase Realtime.

---

## Task 1: Add the invitation and membership database schema

**Files:**
- Create: `supabase/migrations/202611130001_real_team_invitations.sql`

**Work:**

1. Create the `team_invitation_status` enum with `pending`, `accepted`, and `rejected`.
2. Create `team_invitations` with references to `team_needs`, sender, recipient, safe display snapshots, decision timestamps, and a unique `(team_need_id, recipient_user_id)` constraint.
3. Create `team_members` with a composite primary key `(team_need_id, user_id)`, safe student snapshots, invitation reference, and `joined_at`.
4. Add indexes for recipient/status, sender/status, and team membership lookups.
5. Enable RLS and grant authenticated users read access only to invitations involving them and memberships belonging to teams they own or have joined.
6. Deny direct client writes by omitting insert/update/delete policies; writes occur only through RPC.
7. Add both tables to the Supabase realtime publication when they are not already registered.

## Task 2: Implement secure invitation RPC operations

**Files:**
- Modify: `supabase/migrations/202611130001_real_team_invitations.sql`

**Work:**

1. Add `send_team_invitation(p_team_need_id uuid, p_recipient_user_id uuid)` as a `security definer` function with a fixed search path.
2. Validate the authenticated sender, verified student account, ownership of the team need, recipient student profile, non-self invitation, available team capacity, nonmembership, and nonduplicate invitation.
3. Build all display snapshots server-side from trusted profile/team data; never accept sender identity or names from Flutter.
4. Add `decide_team_invitation(p_invitation_id uuid, p_decision text)` as a `security definer` function.
5. Lock the invitation and team need rows before deciding. On acceptance, recheck capacity, insert one membership idempotently, and update invitation status in the same transaction. On rejection, only update the decision fields.
6. Revoke public/anonymous execution and grant execution only to authenticated users.
7. Return the resulting invitation row from both RPCs so Flutter can update immediately.

## Task 3: Add domain models and repository contracts

**Files:**
- Create: `lib/models/team_invitation.dart`
- Create: `lib/models/team_member.dart`
- Create: `lib/services/team_invitation_store.dart`

**Work:**

1. Define typed statuses and immutable models for invitations and members.
2. Parse database rows defensively, including nullable decision timestamps and Postgres list values.
3. Expose repository operations for `send`, `decide`, `watchIncoming`, `watchSent`, and `watchMembers`.
4. Define user-facing failure types for missing migration, duplicate invitation, full team, unauthorized access, and connectivity failures.

## Task 4: Implement the Supabase repository

**Files:**
- Create: `lib/services/supabase_team_invitation_store.dart`

**Work:**

1. Require an authenticated UID before every operation.
2. Send invitations through `send_team_invitation` using the selected `team_need_id` and candidate UID.
3. Accept/reject through `decide_team_invitation`.
4. Query incoming and sent invitation rows by the active UID and order newest first.
5. Subscribe to realtime changes, then requery the filtered list so policy-safe data remains the source of truth.
6. Query/stream team members for owned or joined teams.
7. Translate Supabase/Postgres errors into specific Indonesian messages rather than a generic failure.

## Task 5: Connect candidate recommendation flow to real sending

**Files:**
- Modify: `lib/screens/candidate_recommendations_page.dart`
- Modify: `lib/screens/candidate_detail_page.dart`
- Modify: `lib/services/team_repository.dart`

**Work:**

1. Pass the persisted `TeamNeed.id` through the recommendation and candidate-detail routes; do not infer the team from competition text.
2. Replace the authenticated path's `InvitationPreviewSession.send` call with `SupabaseTeamInvitationStore.send`.
3. Keep preview injection only as an explicit test/preview dependency, not as the default for logged-in users.
4. Disable the invite button while sending and show the resulting pending/duplicate/full-team status clearly.
5. Remove the session-local invitation from `TeamWorkspace` as the production source of truth.

## Task 6: Replace the student Inbox preview with live invitations

**Files:**
- Modify: `lib/screens/invitations_page.dart`

**Work:**

1. Load incoming invitations for the active student in the **Masuk** tab and sent invitations in **Terkirim**.
2. Render safe snapshots: sender/recipient, team, competition, needed role/skills, sent time, and status.
3. Show **Terima** and **Tolak** only for pending incoming invitations.
4. Call the repository decision operation, prevent double submission, and update through the realtime stream/result.
5. Add clear loading, empty, retry, schema-missing, duplicate, and team-full states.
6. Preserve the existing faculty-invitation branch and its `FacultyInvitationList` behavior.

## Task 7: Display accepted membership in Tim Saya

**Files:**
- Modify: `lib/screens/my_teams_page.dart`
- Modify: `lib/services/team_repository.dart`

**Work:**

1. Load owned teams plus teams the active student joined through `team_members`.
2. For owned teams, load accepted members and show their safe profile snapshots.
3. For joined teams, display owner/team details without granting edit rights.
4. Derive filled/remaining slots from accepted membership rather than sent invitations.
5. Refresh the view when realtime membership changes arrive.

## Task 8: Add regression coverage

**Files:**
- Create: `test/team_invitation_model_test.dart`
- Create: `test/team_invitation_store_test.dart`
- Modify: `test/invitations_test.dart`
- Modify: `test/invitations_preview_test.dart`
- Create: `supabase/tests/team_invitations.sql`

**Work:**

1. Cover model parsing and status transitions.
2. Cover Inbox loading, sent status, accept/reject actions, double-tap protection, and errors with an in-memory store.
3. Keep preview-only tests explicit so they cannot mask the production path.
4. Add SQL assertions for sender/recipient visibility, duplicate prevention, self-invite rejection, capacity checks, atomic acceptance, and unauthorized reads/updates.
5. Do not execute the automated test commands without the user's explicit permission; prepare them for review first.

## Task 9: Verify the two-account MVP flow

**Files:**
- Review: `supabase/migrations/202611130001_real_team_invitations.sql`
- Review: affected Flutter files above

**Work:**

1. Run formatting and static analysis after implementation.
2. Ask for explicit permission before running automated Flutter/SQL tests.
3. Apply the migration to the Supabase project.
4. With Aji, send an invitation to Fikhry from candidate detail.
5. With Fikhry, confirm the invitation appears in Inbox and accept it.
6. Return to Aji and confirm **Terkirim** shows `Diterima` and **Tim Saya** lists Fikhry.
7. Confirm duplicate sending, repeat acceptance, and full-team acceptance are blocked with useful messages.

