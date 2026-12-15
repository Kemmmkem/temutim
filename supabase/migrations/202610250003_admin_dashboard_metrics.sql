-- Admin dashboard aggregates stay server-side; the client only receives
-- campus-wide counts and category distributions, never private profile rows.
create table public.admin_metrics_events (
  id text primary key check (id = 'current'),
  updated_at timestamptz not null default now()
);

alter table public.admin_metrics_events enable row level security;
revoke all on table public.admin_metrics_events from public, anon, authenticated;
grant select on table public.admin_metrics_events to authenticated;
create policy admin_metrics_events_read_admin
  on public.admin_metrics_events for select to authenticated
  using (
    (select public.current_user_email_verified_upi())
    and (select public.current_app_role()) = 'admin'
  );

insert into public.admin_metrics_events (id) values ('current');

create or replace function public.touch_admin_metrics_event()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.admin_metrics_events (id, updated_at)
  values ('current', clock_timestamp())
  on conflict (id) do update set updated_at = excluded.updated_at;
  if tg_op = 'DELETE' then
    return old;
  end if;
  return new;
end;
$$;
revoke all on function public.touch_admin_metrics_event() from public, anon, authenticated;

create trigger student_profiles_touch_admin_metrics
  after insert or update or delete on public.student_profiles
  for each row execute function public.touch_admin_metrics_event();
create trigger student_readiness_touch_admin_metrics
  after insert or update or delete on public.student_readiness
  for each row execute function public.touch_admin_metrics_event();
create trigger team_needs_touch_admin_metrics
  after insert or update or delete on public.team_needs
  for each row execute function public.touch_admin_metrics_event();
create trigger lecturer_activities_touch_admin_metrics
  after insert or update or delete on public.lecturer_activities
  for each row execute function public.touch_admin_metrics_event();
create trigger activity_memberships_touch_admin_metrics
  after insert or update or delete on public.activity_memberships
  for each row execute function public.touch_admin_metrics_event();
create trigger faculty_invitations_touch_admin_metrics
  after insert or update or delete on public.faculty_invitations
  for each row execute function public.touch_admin_metrics_event();
create trigger competitions_touch_admin_metrics
  after insert or update or delete on public.competitions
  for each row execute function public.touch_admin_metrics_event();

do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime')
     and not exists (
       select 1 from pg_publication_tables
       where pubname = 'supabase_realtime'
         and schemaname = 'public' and tablename = 'admin_metrics_events'
     ) then
    alter publication supabase_realtime add table public.admin_metrics_events;
  end if;
end;
$$;

create or replace function public.admin_dashboard_metrics()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_metrics jsonb;
begin
  if (select auth.uid()) is null
     or not (select public.current_user_email_verified_upi())
     or (select public.current_app_role()) <> 'admin' then
    raise exception 'verified admin account required' using errcode = '42501';
  end if;

  select jsonb_build_object(
    'profiles', jsonb_build_object(
      'total', (select count(*)::integer from public.student_profiles),
      'complete', (select count(*)::integer from public.student_profiles),
      'byProgram', coalesce((
        select jsonb_object_agg(program_study_id, n)
        from (select program_study_id, count(*)::integer as n
          from public.student_profiles group by program_study_id) as programs
      ), '{}'::jsonb),
      'bySkill', coalesce((
        select jsonb_object_agg(skill, n)
        from (select skill, count(*)::integer as n
          from public.student_profiles cross join lateral unnest(skill_ids) as skills(skill)
          group by skill) as skills
      ), '{}'::jsonb),
      'byInterest', coalesce((
        select jsonb_object_agg(interest, n)
        from (select interest, count(*)::integer as n
          from public.student_profiles cross join lateral unnest(interest_ids) as interests(interest)
          group by interest) as interests
      ), '{}'::jsonb)
    ),
    'readiness', jsonb_build_object(
      'active', (select count(*)::integer from public.student_readiness where active),
      'byActivityType', coalesce((
        select jsonb_object_agg(activity_type, n)
        from (select activity_type, count(*)::integer as n
          from public.student_readiness cross join lateral unnest(activity_types) as types(activity_type)
          where active group by activity_type) as types
      ), '{}'::jsonb)
    ),
    'collaboration', jsonb_build_object(
      'teamNeeds', (select count(*)::integer from public.team_needs),
      'lecturerActivities', (select count(*)::integer from public.lecturer_activities),
      'requestedPositions',
        (select coalesce(sum(additional_members), 0)::integer from public.team_needs)
        + (select coalesce(sum(student_count), 0)::integer from public.lecturer_activities),
      'filledPositions', (select count(*)::integer from public.activity_memberships),
      'uniqueStudents', (select count(distinct student_user_id)::integer from public.activity_memberships)
    ),
    'invitations', coalesce((
      select jsonb_object_agg(status, n)
      from (select status, count(*)::integer as n
        from public.faculty_invitations group by status) as statuses
    ), '{}'::jsonb),
    'competitions', jsonb_build_object(
      'total', (select count(*)::integer from public.competitions),
      'byStatus', coalesce((
        select jsonb_object_agg(status, n)
        from (select status, count(*)::integer as n
          from public.competitions group by status) as statuses
      ), '{}'::jsonb),
      'byCategory', coalesce((
        select jsonb_object_agg(category, n)
        from (select category, count(*)::integer as n
          from public.competitions group by category) as categories
      ), '{}'::jsonb)
    )
  ) into v_metrics;

  return jsonb_build_object(
    'schema_version', 1,
    'updated_at', now(),
    'metrics', v_metrics
  );
end;
$$;
revoke all on function public.admin_dashboard_metrics() from public, anon;
grant execute on function public.admin_dashboard_metrics() to authenticated;
