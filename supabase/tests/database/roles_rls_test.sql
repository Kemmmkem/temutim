begin;
select plan(5);

insert into auth.users (
  id, instance_id, aud, role, email, encrypted_password,
  email_confirmed_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at
) values
  (
    '10000000-0000-4000-8000-000000000001', null, 'authenticated', 'authenticated',
    'role-test-student@upi.edu', '', now(), '{"provider":"email","providers":["email"]}',
    '{"role":"admin"}', now(), now()
  ),
  (
    '10000000-0000-4000-8000-000000000002', null, 'authenticated', 'authenticated',
    'role-test-other@upi.edu', '', now(), '{"provider":"email","providers":["email"]}',
    '{}', now(), now()
  );

select is(
  (select role from public.app_user_roles where user_id = '10000000-0000-4000-8000-000000000001'),
  'student',
  'new signup gets student role even when user metadata requests admin'
);
select is(
  (select role from public.app_user_roles where user_id = '10000000-0000-4000-8000-000000000002'),
  'student',
  'every new signup gets the least-privileged role'
);

set local role authenticated;
select set_config('request.jwt.claim.sub', '10000000-0000-4000-8000-000000000001', true);
select is(public.current_app_role(), 'student', 'authenticated role helper returns the caller role');
select is(
  (select count(*)::integer from public.app_user_roles where user_id = '10000000-0000-4000-8000-000000000002'),
  0,
  'student cannot read another user role'
);
select throws_ok(
  $$update public.app_user_roles set role = 'admin' where user_id = '10000000-0000-4000-8000-000000000001'$$,
  '42501',
  'permission denied for table app_user_roles',
  'student cannot promote their own role'
);

select * from finish();
rollback;
