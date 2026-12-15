begin;
select plan(2);

insert into auth.users (
  id, instance_id, aud, role, email, encrypted_password,
  email_confirmed_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at
) values
  (
    '50000000-0000-4000-8000-000000000001', null, 'authenticated', 'authenticated',
    'candidate-owner@upi.edu', '', now(), '{"provider":"email","providers":["email"]}',
    '{}', now(), now()
  ),
  (
    '50000000-0000-4000-8000-000000000002', null, 'authenticated', 'authenticated',
    'candidate-active@upi.edu', '', now(), '{"provider":"email","providers":["email"]}',
    '{}', now(), now()
  ),
  (
    '50000000-0000-4000-8000-000000000003', null, 'authenticated', 'authenticated',
    'candidate-inactive@upi.edu', '', now(), '{"provider":"email","providers":["email"]}',
    '{}', now(), now()
  );

insert into public.student_profiles (
  user_id, full_name, nim, program_study_id, skill_ids, interest_ids
) values
  (
    '50000000-0000-4000-8000-000000000001', 'Candidate Owner', '2305001',
    'bisnis-digital', array['analisis-bisnis'], array['business-case']
  ),
  (
    '50000000-0000-4000-8000-000000000002', 'Candidate Active', '2305002',
    'bisnis-digital', array['riset'], array['business-case']
  ),
  (
    '50000000-0000-4000-8000-000000000003', 'Candidate Inactive', '2305003',
    'bisnis-digital', array['pitching'], array['business-case']
  );

insert into public.student_directory (
  user_id, full_name, program_study_id, skill_ids, active, activity_types,
  start_date, end_date, hours_per_week, work_modes
) values
  (
    '50000000-0000-4000-8000-000000000002', 'Candidate Active',
    'bisnis-digital', array['riset'], true, array['competition'],
    current_date, current_date + 30, 5, array['Hybrid']
  ),
  (
    '50000000-0000-4000-8000-000000000003', 'Candidate Inactive',
    'bisnis-digital', array['pitching'], false, array['competition'],
    current_date, current_date + 30, 5, array['Hybrid']
  );

insert into public.team_needs (
  user_id, competition_id, competition_category, name, creator_role,
  additional_members, needed_skills, member_skills
) values (
  '50000000-0000-4000-8000-000000000001',
  'Business', 'Business case', 'Candidate Test Team', 'Riset & analisis',
  1, array['Riset'], '{}'::jsonb
);

set local role authenticated;
select set_config('request.jwt.claim.sub', '50000000-0000-4000-8000-000000000001', true);
select set_config(
  'request.jwt.claims',
  '{"sub":"50000000-0000-4000-8000-000000000001","role":"authenticated","email":"candidate-owner@upi.edu","email_confirmed_at":"2026-11-18T00:00:00Z"}',
  true
);

select is(
  (
    select count(*)::integer
    from public.find_team_candidates('Business')
    where user_id = '50000000-0000-4000-8000-000000000002'
  ),
  1,
  'active student is recommended'
);

select is(
  (
    select count(*)::integer
    from public.find_team_candidates('Business')
    where user_id = '50000000-0000-4000-8000-000000000003'
  ),
  0,
  'inactive student is not recommended'
);

select * from finish();
rollback;
