-- Application roles are server-managed. Signup metadata is intentionally ignored.
create table public.app_user_roles (
  user_id uuid primary key references auth.users (id) on delete cascade,
  role text not null default 'student'
    check (role in ('student', 'lecturer', 'admin')),
  created_at timestamptz not null default now()
);

alter table public.app_user_roles enable row level security;

revoke all on table public.app_user_roles from anon, authenticated;
grant select on table public.app_user_roles to authenticated;

create or replace function public.current_app_role()
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select r.role
  from public.app_user_roles as r
  where r.user_id = (select auth.uid())
$$;

revoke all on function public.current_app_role() from public, anon;
grant execute on function public.current_app_role() to authenticated;

create policy app_user_roles_select_self_or_admin
  on public.app_user_roles
  for select
  to authenticated
  using (
    user_id = (select auth.uid())
    or (select public.current_app_role()) = 'admin'
  );

create or replace function public.provision_student_role_on_signup()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.app_user_roles (user_id, role)
  values (new.id, 'student')
  on conflict (user_id) do nothing;
  return new;
end;
$$;

revoke all on function public.provision_student_role_on_signup() from public, anon, authenticated;

create trigger on_auth_user_created_assign_student_role
  after insert on auth.users
  for each row execute function public.provision_student_role_on_signup();
