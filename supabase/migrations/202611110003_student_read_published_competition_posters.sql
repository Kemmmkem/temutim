-- Let verified students read poster files only while their competition is
-- published for students. Poster objects remain in a private bucket.
drop policy if exists student_published_competition_posters_select
  on storage.objects;
create policy student_published_competition_posters_select
  on storage.objects for select to authenticated
  using (
    bucket_id = 'competition-posters'
    and (select public.current_user_email_verified_upi())
    and (select public.current_app_role()) = 'student'
    and exists (
      select 1
      from public.competitions c
      where c.poster_url = storage.objects.name
        and c.status = 'published'
        and 'student' = any(c.target_audience)
        and c.registration_deadline > now()
    )
  );
