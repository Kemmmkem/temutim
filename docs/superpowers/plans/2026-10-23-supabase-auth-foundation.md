# Supabase Auth and Foundation Implementation Plan

> For agentic workers: REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox syntax for tracking.

**Goal:** Replace Firebase account/session flows with Supabase Auth and establish protected student, lecturer, and Admin roles.

**Architecture:** Supabase Auth owns identities. A protected Postgres role table and RLS helper define roles; signup creates only students, while lecturer/Admin elevation requires trusted operator action.

**Tech Stack:** Flutter/Dart, supabase_flutter, Supabase Auth, Postgres, RLS, pgTAP, Flutter tests.

**Spec:** docs/superpowers/specs/2026-10-23-supabase-full-migration-design.md

## Global Constraints
- Empty Supabase dataset; do not import Firebase dummy accounts or data.
- Never ship a Supabase secret/service-role key in Flutter.
- Users cannot assign or change their own privileged role.
- No Firebase SDK remains in the final app.
- Campus-wide email confirmation requires separately configured SMTP.

## Review Focus
- Signup role escalation; test signup always gets student.
- Cross-user role reads/updates; test RLS with two identities.
- Unverified account reaches protected screens; test denial.
- Admin login with student identity; test rejection.
- Missing Supabase config; test recoverable startup error.

### Task 1: Role foundation
**Files:** Create supabase/config.toml, supabase/migrations/202610230001_auth_roles.sql, supabase/tests/database/roles_rls_test.sql, docs/SUPABASE.md.
**Interfaces:** app_user_roles(user_id uuid, role text), current_app_role() returns text, student-only signup trigger.

- [ ] Write pgTAP tests for default role, self-promotion denial, cross-user denial, and guarded role lookup.
- [ ] Run supabase test db and confirm failure before migration.
- [ ] Add role constraints, RLS, fixed-search-path security-definer helper, and signup trigger.
- [ ] Document trusted initial Admin/lecturer provisioning without exposing secrets.
- [ ] Run supabase test db and confirm pass.

### Task 2: Auth adapter and startup
**Files:** Modify pubspec.yaml, lib/screens/account_startup.dart, lib/services/account_service.dart, lib/screens/account_session.dart, lib/screens/account_entry.dart, lib/models/account_role.dart. Test account_service_test.dart, account_network_error_test.dart, role_access_test.dart; create supabase_account_service_test.dart.
**Interfaces:** SupabaseAccountService implements AccountService and AdminAccountService using Task 1 role contracts.

- [ ] Test signup, sign-in, restore, sign-out, lecturer/Admin gating, and network errors.
- [ ] Add supabase_flutter and public URL/publishable-key config; initialize Supabase before session restore.
- [ ] Replace FirebaseAccountService and route by confirmed Auth state plus protected role.
- [ ] Run named tests and flutter analyze; confirm pass.

### Task 3: Verification and recovery
**Files:** Modify lib/services/email_code_service.dart, account entry, verification screen, password recovery page; test email_code_service_test.dart and verification_preview_test.dart.

- [ ] Test confirmation-required signup, resend, invalid/expired confirmation, recovery, and errors.
- [ ] Replace Firebase callable OTP with Supabase Auth confirmation/recovery; adapt UI to session/deep link.
- [ ] Document SMTP dependency; keep credentials out of source.
- [ ] Run auth/verification tests and flutter analyze; confirm pass.

**Execution order:** Complete first; all domain plans depend on this foundation.

