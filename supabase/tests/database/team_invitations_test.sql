begin;
select plan(17);

insert into auth.users (
  id, instance_id, aud, role, email, encrypted_password,
  email_confirmed_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at
) values
  (
    '30000000-0000-4000-8000-000000000001', null, 'authenticated', 'authenticated',
    'team-owner@upi.edu', '', now(), '{"provider":"email","providers":["email"]}',
    '{}', now(), now()
  ),
  (
    '30000000-0000-4000-8000-000000000002', null, 'authenticated', 'authenticated',
    'team-recipient@upi.edu', '', now(), '{"provider":"email","providers":["email"]}',
    '{}', now(), now()
  ),
  (
    '30000000-0000-4000-8000-000000000003', null, 'authenticated', 'authenticated',
    'team-other@upi.edu', '', now(), '{"provider":"email","providers":["email"]}',
    '{}', now(), now()
  ),
  (
    '30000000-0000-4000-8000-000000000004', null, 'authenticated', 'authenticated',
    'team-second@upi.edu', '', now(), '{"provider":"email","providers":["email"]}',
    '{}', now(), now()
  );

insert into public.student_profiles (
  user_id, full_name, nim, program_study_id, skill_ids, interest_ids
) values
  (
    '30000000-0000-4000-8000-000000000001', 'Team Owner', '2301001',
    'bisnis-digital', array['analisis-bisnis'], array['business-case']
  ),
  (
    '30000000-0000-4000-8000-000000000002', 'Team Recipient', '2301002',
    'bisnis-digital', array['riset'], array['business-case']
  ),
  (
    '30000000-0000-4000-8000-000000000003', 'Team Other', '2301003',
    'bisnis-digital', array['pitching'], array['business-case']
  ),
  (
    '30000000-0000-4000-8000-000000000004', 'Team Second', '2301004',
    'bisnis-digital', array['riset'], array['business-case']
  );

insert into public.student_directory (
  user_id, full_name, program_study_id, skill_ids, active, activity_types,
  start_date, end_date, hours_per_week, work_modes
) values
  (
    '30000000-0000-4000-8000-000000000002', 'Team Recipient',
    'bisnis-digital', array['riset'], true, array['scientific'],
    current_date, current_date + 30, 5, array['Hybrid']
  ),
  (
    '30000000-0000-4000-8000-000000000004', 'Team Second',
    'bisnis-digital', array['riset'], true, array['scientific'],
    current_date, current_date + 30, 5, array['Hybrid']
  );

insert into public.team_needs (
  id, user_id, competition_id, competition_category, name, creator_role,
  additional_members, needed_skills, member_skills
) values (
  '30000000-0000-4000-8000-000000000010',
  '30000000-0000-4000-8000-000000000001',
  'Business', 'Business case', 'Tim Nusantara', 'Riset & analisis',
  1, array['Riset'], '{}'::jsonb
);

set local role authenticated;
select set_config('request.jwt.claim.sub', '30000000-0000-4000-8000-000000000001', true);
select set_config(
  'request.jwt.claims',
  '{"sub":"30000000-0000-4000-8000-000000000001","role":"authenticated","email":"team-owner@upi.edu","email_confirmed_at":"2026-11-17T00:00:00Z"}',
  true
);

select throws_ok(
  $$select public.send_team_invitation(
    '30000000-0000-4000-8000-000000000010',
    '30000000-0000-4000-8000-000000000001'
  )$$,
  '22023', null,
  'owner cannot invite their own account'
);
select lives_ok(
  $$select public.send_team_invitation(
    '30000000-0000-4000-8000-000000000010',
    '30000000-0000-4000-8000-000000000002'
  )$$,
  'owner can send an invitation to an eligible student'
);
select is(
  (select count(*)::integer from public.team_invitations),
  1,
  'sender can read the invitation they created'
);
select throws_ok(
  $$select public.send_team_invitation(
    '30000000-0000-4000-8000-000000000010',
    '30000000-0000-4000-8000-000000000002'
  )$$,
  '23505', null,
  'duplicate invitation is rejected'
);

select set_config('request.jwt.claim.sub', '30000000-0000-4000-8000-000000000003', true);
select set_config(
  'request.jwt.claims',
  '{"sub":"30000000-0000-4000-8000-000000000003","role":"authenticated","email":"team-other@upi.edu","email_confirmed_at":"2026-11-17T00:00:00Z"}',
  true
);
select is(
  (select count(*)::integer from public.team_invitations),
  0,
  'unrelated student cannot read the invitation'
);
select throws_ok(
  $$select public.decide_team_invitation(
    (select id from public.team_invitations where recipient_user_id =
      '30000000-0000-4000-8000-000000000002'),
    'accepted'
  )$$,
  '42501', null,
  'unrelated student cannot decide the invitation'
);

select set_config('request.jwt.claim.sub', '30000000-0000-4000-8000-000000000002', true);
select set_config(
  'request.jwt.claims',
  '{"sub":"30000000-0000-4000-8000-000000000002","role":"authenticated","email":"team-recipient@upi.edu","email_confirmed_at":"2026-11-17T00:00:00Z"}',
  true
);
select is(
  (select count(*)::integer from public.team_invitations),
  1,
  'recipient can read their invitation'
);
select lives_ok(
  $$select public.decide_team_invitation(
    (select id from public.team_invitations limit 1),
    'accepted'
  )$$,
  'recipient can accept the invitation'
);
select is(
  (select status::text from public.team_invitations limit 1),
  'accepted',
  'acceptance updates invitation status'
);
select is(
  (select count(*)::integer from public.team_members),
  1,
  'acceptance atomically creates one membership'
);
select lives_ok(
  $$select public.decide_team_invitation(
    (select id from public.team_invitations limit 1),
    'accepted'
  )$$,
  'repeated acceptance is idempotent'
);
select is(
  (select count(*)::integer from public.team_members),
  1,
  'repeated acceptance does not duplicate membership'
);
select throws_ok(
  $$insert into public.team_members (
    team_need_id, user_id, invitation_id, full_name, program_study_id
  ) values (
    '30000000-0000-4000-8000-000000000010',
    '30000000-0000-4000-8000-000000000003',
    (select id from public.team_invitations limit 1),
    'Illegal Member', 'bisnis-digital'
  )$$,
  '42501', null,
  'authenticated clients cannot insert memberships directly'
);

select set_config('request.jwt.claim.sub', '30000000-0000-4000-8000-000000000001', true);
select set_config(
  'request.jwt.claims',
  '{"sub":"30000000-0000-4000-8000-000000000001","role":"authenticated","email":"team-owner@upi.edu","email_confirmed_at":"2026-11-17T00:00:00Z"}',
  true
);
select is(
  (select count(*)::integer from public.team_members),
  1,
  'team owner can read accepted members'
);
select throws_ok(
  $$select public.send_team_invitation(
    '30000000-0000-4000-8000-000000000010',
    '30000000-0000-4000-8000-000000000004'
  )$$,
  'P0001', null,
  'full team rejects another invitation'
);

select set_config('request.jwt.claim.sub', '30000000-0000-4000-8000-000000000003', true);
select set_config(
  'request.jwt.claims',
  '{"sub":"30000000-0000-4000-8000-000000000003","role":"authenticated","email":"team-other@upi.edu","email_confirmed_at":"2026-11-17T00:00:00Z"}',
  true
);
select is(
  (select count(*)::integer from public.team_members),
  0,
  'unrelated student cannot read team membership'
);
select throws_ok(
  $$update public.team_invitations set status = 'rejected'$$,
  '42501', null,
  'authenticated clients cannot update invitations directly'
);

select * from finish();
rollback;
