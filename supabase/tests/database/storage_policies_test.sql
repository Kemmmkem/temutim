begin;
select plan(10);

insert into auth.users (
  id, instance_id, aud, role, email, encrypted_password,
  email_confirmed_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at
) values
  (
    '50000000-0000-4000-8000-000000000001', null, 'authenticated', 'authenticated',
    'storage-student@upi.edu', '', now(), '{"provider":"email","providers":["email"]}',
    '{}', now(), now()
  ),
  (
    '50000000-0000-4000-8000-000000000002', null, 'authenticated', 'authenticated',
    'storage-other@upi.edu', '', now(), '{"provider":"email","providers":["email"]}',
    '{}', now(), now()
  ),
  (
    '50000000-0000-4000-8000-000000000003', null, 'authenticated', 'authenticated',
    'storage-admin@upi.edu', '', now(), '{"provider":"email","providers":["email"]}',
    '{}', now(), now()
  );
update public.app_user_roles set role = 'admin'
where user_id = '50000000-0000-4000-8000-000000000003';

select is(
  (select count(*)::integer from storage.buckets
   where id in ('portfolios', 'certificates', 'competition-posters') and not public),
  3,
  'all attachment buckets are private'
);
select is(
  (select count(*)::integer from storage.buckets
   where id in ('portfolios', 'certificates') and file_size_limit = 10485760),
  2,
  'student attachment buckets enforce a ten megabyte limit'
);
select is(
  (select count(*)::integer from storage.buckets
   where id in ('portfolios', 'certificates')
     and allowed_mime_types = array['application/pdf', 'image/jpeg', 'image/png']),
  2,
  'student attachment buckets allow only PDF, JPG, and PNG'
);

set local role authenticated;
select set_config('request.jwt.claim.sub', '50000000-0000-4000-8000-000000000001', true);
select set_config('request.jwt.claims', '{"sub":"50000000-0000-4000-8000-000000000001","role":"authenticated","email":"storage-student@upi.edu","email_confirmed_at":"2026-10-23T00:00:00Z"}', true);
insert into storage.objects (bucket_id, name, owner_id)
values ('portfolios', '50000000-0000-4000-8000-000000000001/portfolio.pdf', '50000000-0000-4000-8000-000000000001');
select is(
  (select count(*)::integer from storage.objects
   where bucket_id = 'portfolios' and name = '50000000-0000-4000-8000-000000000001/portfolio.pdf'),
  1,
  'verified student can upload an attachment under their own folder'
);

select set_config('request.jwt.claim.sub', '50000000-0000-4000-8000-000000000002', true);
select set_config('request.jwt.claims', '{"sub":"50000000-0000-4000-8000-000000000002","role":"authenticated","email":"storage-other@upi.edu","email_confirmed_at":"2026-10-23T00:00:00Z"}', true);
select is(
  (select count(*)::integer from storage.objects
   where bucket_id = 'portfolios' and name = '50000000-0000-4000-8000-000000000001/portfolio.pdf'),
  0,
  'another student cannot read the attachment'
);
select throws_ok(
  $$insert into storage.objects (bucket_id, name, owner_id)
    values ('certificates', '50000000-0000-4000-8000-000000000001/certificate.pdf', '50000000-0000-4000-8000-000000000001')$$,
  '42501', null,
  'another student cannot upload into the owner's folder'
);
select throws_ok(
  $$insert into storage.objects (bucket_id, name, owner_id)
    values ('competition-posters', '50000000-0000-4000-8000-000000000002/poster.png', '50000000-0000-4000-8000-000000000002')$$,
  '42501', null,
  'student cannot upload an admin competition poster'
);

select set_config('request.jwt.claim.sub', '50000000-0000-4000-8000-000000000003', true);
select set_config('request.jwt.claims', '{"sub":"50000000-0000-4000-8000-000000000003","role":"authenticated","email":"storage-admin@upi.edu","email_confirmed_at":"2026-10-23T00:00:00Z"}', true);
insert into storage.objects (bucket_id, name, owner_id)
values ('competition-posters', '50000000-0000-4000-8000-000000000003/poster.png', '50000000-0000-4000-8000-000000000003');
select is(
  (select count(*)::integer from storage.objects
   where bucket_id = 'competition-posters' and name = '50000000-0000-4000-8000-000000000003/poster.png'),
  1,
  'verified admin can upload a competition poster'
);
delete from storage.objects
where bucket_id = 'competition-posters'
  and name = '50000000-0000-4000-8000-000000000003/poster.png';
select is(
  (select count(*)::integer from storage.objects
   where bucket_id = 'competition-posters' and name = '50000000-0000-4000-8000-000000000003/poster.png'),
  0,
  'admin can remove their poster object'
);

set local role anon;
select is(
  (select count(*)::integer from storage.objects where bucket_id in ('portfolios', 'certificates')),
  0,
  'anonymous sessions cannot read student attachments'
);

select * from finish();
rollback;
