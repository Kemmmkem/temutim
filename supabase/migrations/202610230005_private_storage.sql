-- Private student attachments and admin-managed competition posters.
-- Student-facing poster reads are added alongside the published competitions
-- schema, where publication status can be checked in the same query.
insert into storage.buckets (
  id, name, public, file_size_limit, allowed_mime_types
) values
  (
    'portfolios', 'portfolios', false, 10485760,
    array['application/pdf', 'image/jpeg', 'image/png']
  ),
  (
    'certificates', 'certificates', false, 10485760,
    array['application/pdf', 'image/jpeg', 'image/png']
  ),
  (
    'competition-posters', 'competition-posters', false, 10485760,
    array['image/jpeg', 'image/png', 'image/webp']
  )
on conflict (id) do update set
  name = excluded.name,
  public = excluded.public,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists student_portfolios_owner_select on storage.objects;
create policy student_portfolios_owner_select
  on storage.objects for select to authenticated
  using (
    bucket_id = 'portfolios'
    and owner_id = (select auth.uid())::text
    and (storage.foldername(name))[1] = (select auth.uid())::text
    and (select public.current_user_email_verified_upi())
    and (select public.current_app_role()) = 'student'
  );

drop policy if exists student_portfolios_owner_insert on storage.objects;
create policy student_portfolios_owner_insert
  on storage.objects for insert to authenticated
  with check (
    bucket_id = 'portfolios'
    and owner_id = (select auth.uid())::text
    and (storage.foldername(name))[1] = (select auth.uid())::text
    and (select public.current_user_email_verified_upi())
    and (select public.current_app_role()) = 'student'
  );

drop policy if exists student_portfolios_owner_update on storage.objects;
create policy student_portfolios_owner_update
  on storage.objects for update to authenticated
  using (
    bucket_id = 'portfolios'
    and owner_id = (select auth.uid())::text
    and (storage.foldername(name))[1] = (select auth.uid())::text
    and (select public.current_user_email_verified_upi())
    and (select public.current_app_role()) = 'student'
  )
  with check (
    bucket_id = 'portfolios'
    and owner_id = (select auth.uid())::text
    and (storage.foldername(name))[1] = (select auth.uid())::text
    and (select public.current_user_email_verified_upi())
    and (select public.current_app_role()) = 'student'
  );

drop policy if exists student_portfolios_owner_delete on storage.objects;
create policy student_portfolios_owner_delete
  on storage.objects for delete to authenticated
  using (
    bucket_id = 'portfolios'
    and owner_id = (select auth.uid())::text
    and (storage.foldername(name))[1] = (select auth.uid())::text
    and (select public.current_user_email_verified_upi())
    and (select public.current_app_role()) = 'student'
  );

drop policy if exists student_certificates_owner_select on storage.objects;
create policy student_certificates_owner_select
  on storage.objects for select to authenticated
  using (
    bucket_id = 'certificates'
    and owner_id = (select auth.uid())::text
    and (storage.foldername(name))[1] = (select auth.uid())::text
    and (select public.current_user_email_verified_upi())
    and (select public.current_app_role()) = 'student'
  );

drop policy if exists student_certificates_owner_insert on storage.objects;
create policy student_certificates_owner_insert
  on storage.objects for insert to authenticated
  with check (
    bucket_id = 'certificates'
    and owner_id = (select auth.uid())::text
    and (storage.foldername(name))[1] = (select auth.uid())::text
    and (select public.current_user_email_verified_upi())
    and (select public.current_app_role()) = 'student'
  );

drop policy if exists student_certificates_owner_update on storage.objects;
create policy student_certificates_owner_update
  on storage.objects for update to authenticated
  using (
    bucket_id = 'certificates'
    and owner_id = (select auth.uid())::text
    and (storage.foldername(name))[1] = (select auth.uid())::text
    and (select public.current_user_email_verified_upi())
    and (select public.current_app_role()) = 'student'
  )
  with check (
    bucket_id = 'certificates'
    and owner_id = (select auth.uid())::text
    and (storage.foldername(name))[1] = (select auth.uid())::text
    and (select public.current_user_email_verified_upi())
    and (select public.current_app_role()) = 'student'
  );

drop policy if exists student_certificates_owner_delete on storage.objects;
create policy student_certificates_owner_delete
  on storage.objects for delete to authenticated
  using (
    bucket_id = 'certificates'
    and owner_id = (select auth.uid())::text
    and (storage.foldername(name))[1] = (select auth.uid())::text
    and (select public.current_user_email_verified_upi())
    and (select public.current_app_role()) = 'student'
  );

drop policy if exists admin_competition_posters_select on storage.objects;
create policy admin_competition_posters_select
  on storage.objects for select to authenticated
  using (
    bucket_id = 'competition-posters'
    and owner_id = (select auth.uid())::text
    and (storage.foldername(name))[1] = (select auth.uid())::text
    and (select public.current_user_email_verified_upi())
    and (select public.current_app_role()) = 'admin'
  );

drop policy if exists admin_competition_posters_insert on storage.objects;
create policy admin_competition_posters_insert
  on storage.objects for insert to authenticated
  with check (
    bucket_id = 'competition-posters'
    and owner_id = (select auth.uid())::text
    and (storage.foldername(name))[1] = (select auth.uid())::text
    and (select public.current_user_email_verified_upi())
    and (select public.current_app_role()) = 'admin'
  );

drop policy if exists admin_competition_posters_update on storage.objects;
create policy admin_competition_posters_update
  on storage.objects for update to authenticated
  using (
    bucket_id = 'competition-posters'
    and owner_id = (select auth.uid())::text
    and (storage.foldername(name))[1] = (select auth.uid())::text
    and (select public.current_user_email_verified_upi())
    and (select public.current_app_role()) = 'admin'
  )
  with check (
    bucket_id = 'competition-posters'
    and owner_id = (select auth.uid())::text
    and (storage.foldername(name))[1] = (select auth.uid())::text
    and (select public.current_user_email_verified_upi())
    and (select public.current_app_role()) = 'admin'
  );

drop policy if exists admin_competition_posters_delete on storage.objects;
create policy admin_competition_posters_delete
  on storage.objects for delete to authenticated
  using (
    bucket_id = 'competition-posters'
    and owner_id = (select auth.uid())::text
    and (storage.foldername(name))[1] = (select auth.uid())::text
    and (select public.current_user_email_verified_upi())
    and (select public.current_app_role()) = 'admin'
  );
