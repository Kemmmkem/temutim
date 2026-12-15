begin;
select plan(9);

insert into auth.users (
  id, instance_id, aud, role, email, encrypted_password,
  email_confirmed_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at
) values
  (
    '20000000-0000-4000-8000-000000000001', null, 'authenticated', 'authenticated',
    'student-data-a@upi.edu', '', now(), '{"provider":"email","providers":["email"]}',
    '{}', now(), now()
  ),
  (
    '20000000-0000-4000-8000-000000000002', null, 'authenticated', 'authenticated',
    'student-data-b@upi.edu', '', now(), '{"provider":"email","providers":["email"]}',
    '{}', now(), now()
  ),
  (
    '20000000-0000-4000-8000-000000000003', null, 'authenticated', 'authenticated',
    'student-data-unverified@upi.edu', '', null, '{"provider":"email","providers":["email"]}',
    '{}', now(), now()
  );

set local role authenticated;
select set_config('request.jwt.claim.sub', '20000000-0000-4000-8000-000000000001', true);
select set_config('request.jwt.claims', '{"sub":"20000000-0000-4000-8000-000000000001","role":"authenticated","email":"student-data-a@upi.edu","email_confirmed_at":"2026-10-23T00:00:00Z"}', true);

insert into public.student_profiles (
  user_id, full_name, nim, program_study_id, skill_ids, interest_ids
) values (
  '20000000-0000-4000-8000-000000000001', 'Student A', '2300001', 'bisnis-digital',
  array['pitching'], array['business-case']
);
select is(
  (select count(*)::integer from public.student_profiles),
  1,
  'student can create their own verified profile'
);
select throws_ok(
  $$insert into public.student_profiles (user_id, full_name, nim, program_study_id, skill_ids, interest_ids)
    values ('20000000-0000-4000-8000-000000000002', 'Student B', '2300002', 'bisnis-digital', array['riset'], array['esai'])$$,
  '42501', null,
  'student cannot create another user profile'
);

insert into public.student_readiness (
  user_id, full_name, program_study_id, skill_ids, experience, active,
  activity_types, start_date, end_date, hours_per_week, work_modes
) values (
  '20000000-0000-4000-8000-000000000001', 'Student A', 'bisnis-digital', array['pitching'],
  'Pengalaman privat', true, array['scientific'], current_date, current_date + 30, 5, array['Hybrid']
);
select is(
  (select count(*)::integer from public.student_directory where user_id = '20000000-0000-4000-8000-000000000001'),
  1,
  'active readiness is visible through the safe directory projection'
);
select is(
  (select count(*)::integer from public.student_directory where user_id = '20000000-0000-4000-8000-000000000002'),
  0,
  'inactive and missing readiness is not visible'
);
delete from public.student_readiness where user_id = '20000000-0000-4000-8000-000000000001';
select is(
  (select count(*)::integer from public.student_directory where user_id = '20000000-0000-4000-8000-000000000001'),
  0,
  'deleting readiness removes the matching directory row'
);
select ok(
  not exists (
    select 1 from information_schema.columns
    where table_schema = 'public' and table_name = 'student_directory'
      and column_name in ('nim', 'email', 'certificate', 'portfolio', 'experience')
  ),
  'directory projection excludes identity and private profile fields'
);
select throws_ok(
  $$insert into public.student_profiles (user_id, full_name, nim, program_study_id, skill_ids, interest_ids)
    values ('20000000-0000-4000-8000-000000000003', 'Unverified', '2300003', 'bisnis-digital', array['riset'], array['esai'])$$,
  '42501', null,
  'unverified email cannot write a profile'
);

select set_config('request.jwt.claim.sub', '20000000-0000-4000-8000-000000000002', true);
select set_config('request.jwt.claims', '{"sub":"20000000-0000-4000-8000-000000000002","role":"authenticated","email":"student-data-b@upi.edu","email_confirmed_at":"2026-10-23T00:00:00Z"}', true);
select is(
  (select count(*)::integer from public.student_profiles where user_id = '20000000-0000-4000-8000-000000000001'),
  0,
  'student cannot read another user profile'
);
select is(
  (select count(*)::integer from public.team_needs where user_id = '20000000-0000-4000-8000-000000000001'),
  0,
  'student cannot read another user team needs'
);

select * from finish();
rollback;
