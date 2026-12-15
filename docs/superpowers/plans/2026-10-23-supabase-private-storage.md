# Supabase Private Storage Implementation Plan

> For agentic workers: REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox syntax for tracking.

**Goal:** Replace Firebase Storage for certificates, portfolios, and competition posters with private Supabase Storage.

**Architecture:** Private buckets/object policies limit owner access and authorized Admin poster use. Database rows keep object paths; clients use authenticated access or short-lived signed URLs.

**Tech Stack:** Flutter/Dart, supabase_flutter Storage, Postgres migrations, Storage RLS, Flutter tests.

**Spec:** docs/superpowers/specs/2026-10-23-supabase-full-migration-design.md

## Global Constraints
- Do not import Firebase dummy files.
- Buckets are private; student documents never use public URLs.
- Paths are scoped to Supabase Auth UUID and checked by RLS.
- Upload failure cannot leave a profile referencing a missing object.
- Never use service-role key in client.

## Review Focus
- Cross-user list/read/replace/delete; test all denied.
- Oversize/unsupported upload; test validation message.
- Upload failure; test profile unchanged.
- Replace attachment; test cleanup order.
- Expired signed URL; test refresh/error behavior.

### Task 1: Buckets and policies
**Files:** Create supabase/migrations/202610230005_private_storage.sql and supabase/tests/database/storage_policies_test.sql; modify docs/SUPABASE.md.
**Interfaces:** Private portfolios, certificates and competition-posters buckets with owner-prefix policies.

- [x] Draft pgTAP coverage for private buckets, size/type limits, owner upload/read, cross-user and anonymous denial, student poster denial, and admin poster upload/delete.
- [ ] Run supabase test db and confirm failure before policy implementation (CLI is unavailable in this environment).
- [x] Add private bucket definitions and owner/admin Storage RLS policies.
- [ ] Run database policy tests and confirm pass (pending local Supabase CLI/Docker).

### Task 2: Upload/preview adapter
**Files:** Modify lib/services/profile_repository.dart, portfolio_reader.dart, lib/widgets/portfolio_preview.dart, lib/admin/competition_editor_page.dart, lib/services/competition_repository.dart. Test portfolio_lifecycle_test.dart, portfolio_preview_test.dart, competition_detail_test.dart; create supabase_storage_repository_test.dart.

- [ ] Test upload/failure, replace cleanup, private preview, poster upload, and authorization.
- [ ] Replace Firebase paths with Supabase Storage; persist safe path/name/size/MIME only.
- [ ] Run named tests and flutter analyze; confirm pass.

**Execution order:** Requires Auth plus Student Data and Competitions schemas.

