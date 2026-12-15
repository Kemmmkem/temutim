begin;
select plan(6);

insert into auth.users (
  id, instance_id, aud, role, email, encrypted_password,
  email_confirmed_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at
) values
  (
    '41000000-0000-4000-8000-000000000001', null, 'authenticated', 'authenticated',
    'metrics-admin@upi.edu', '', now(), '{"provider":"email","providers":["email"]}',
    '{}', now(), now()
  ),
  (
    '41000000-0000-4000-8000-000000000002', null, 'authenticated', 'authenticated',
    'metrics-owner@upi.edu', '', now(), '{"provider":"email","providers":["email"]}',
    '{}', now(), now()
  ),
  (
    '41000000-0000-4000-8000-000000000003', null, 'authenticated', 'authenticated',
    'metrics-recipient@upi.edu', '', now(), '{"provider":"email","providers":["email"]}',
    '{}', now(), now()
  );

update public.app_user_roles
set role = 'admin'
where user_id = '41000000-0000-4000-8000-000000000001';

insert into public.student_profiles (
  user_id, full_name, nim, program_study_id, skill_ids, interest_ids
) values
  (
    '41000000-0000-4000-8000-000000000002', 'Metrics Owner', '2410001',
    'bisnis-digital', array['analisis-bisnis'], array['business-case']
  ),
  (
    '41000000-0000-4000-8000-000000000003', 'Metrics Recipient', '2410002',
    'bisnis-digital', array['riset'], array['business-case']
  );

insert into public.team_needs (
  id, user_id, competition_id, competition_category, name, creator_role,
  additional_members, needed_skills, member_skills
) values
  (
    '41000000-0000-4000-8000-000000000010',
    '41000000-0000-4000-8000-000000000002',
    'Business-1', 'Business case', 'Tim Pending', 'Riset',
    1, array['Riset'], '{}'::jsonb
  ),
  (
    '41000000-0000-4000-8000-000000000011',
    '41000000-0000-4000-8000-000000000002',
    'Business-2', 'Business case', 'Tim Accepted', 'Riset',
    1, array['Riset'], '{}'::jsonb
  ),
  (
    '41000000-0000-4000-8000-000000000012',
    '41000000-0000-4000-8000-000000000002',
    'Business-3', 'Business case', 'Tim Rejected', 'Riset',
    1, array['Riset'], '{}'::jsonb
  );

insert into public.team_invitations (
  id, team_need_id, sender_user_id, recipient_user_id, sender_name,
  recipient_name, recipient_program_study_id, team_name, competition_name,
  needed_role, needed_skills, status, decided_at
) values
  (
    '41000000-0000-4000-8000-000000000020',
    '41000000-0000-4000-8000-000000000010',
    '41000000-0000-4000-8000-000000000002',
    '41000000-0000-4000-8000-000000000003',
    'Metrics Owner', 'Metrics Recipient', 'bisnis-digital', 'Tim Pending',
    'Business-1', 'Riset', array['Riset'], 'pending', null
  ),
  (
    '41000000-0000-4000-8000-000000000021',
    '41000000-0000-4000-8000-000000000011',
    '41000000-0000-4000-8000-000000000002',
    '41000000-0000-4000-8000-000000000003',
    'Metrics Owner', 'Metrics Recipient', 'bisnis-digital', 'Tim Accepted',
    'Business-2', 'Riset', array['Riset'], 'accepted', now()
  ),
  (
    '41000000-0000-4000-8000-000000000022',
    '41000000-0000-4000-8000-000000000012',
    '41000000-0000-4000-8000-000000000002',
    '41000000-0000-4000-8000-000000000003',
    'Metrics Owner', 'Metrics Recipient', 'bisnis-digital', 'Tim Rejected',
    'Business-3', 'Riset', array['Riset'], 'rejected', now()
  );

insert into public.team_members (
  team_need_id, user_id, invitation_id, full_name, program_study_id
) values (
  '41000000-0000-4000-8000-000000000011',
  '41000000-0000-4000-8000-000000000003',
  '41000000-0000-4000-8000-000000000021',
  'Metrics Recipient', 'bisnis-digital'
);

set local role authenticated;
select set_config('request.jwt.claim.sub', '41000000-0000-4000-8000-000000000001', true);
select set_config(
  'request.jwt.claims',
  '{"sub":"41000000-0000-4000-8000-000000000001","role":"authenticated","email":"metrics-admin@upi.edu","email_confirmed_at":"2026-11-18T00:00:00Z"}',
  true
);

select is(
  (public.admin_dashboard_metrics() #>> '{metrics,invitations,pending}')::integer,
  1,
  'student team invitations contribute to pending metrics'
);
select is(
  (public.admin_dashboard_metrics() #>> '{metrics,invitations,accepted}')::integer,
  1,
  'student team invitations contribute to accepted metrics'
);
select is(
  (public.admin_dashboard_metrics() #>> '{metrics,invitations,rejected}')::integer,
  1,
  'student team invitations contribute to rejected metrics'
);
select is(
  (public.admin_stakeholder_metrics() #>> '{collaboration,uniqueStudents}')::integer,
  1,
  'accepted team members contribute to unique involved students'
);
select has_trigger(
  'public', 'team_invitations', 'team_invitations_touch_admin_metrics',
  'team invitation decisions refresh admin metrics'
);
select has_trigger(
  'public', 'team_members', 'team_members_touch_admin_metrics',
  'accepted memberships refresh admin metrics'
);

select * from finish();
rollback;
