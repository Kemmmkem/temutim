create table public.lecturer_profiles (
  user_id uuid primary key references auth.users (id) on delete cascade,
  full_name text not null check (length(btrim(full_name)) between 1 and 100),
  nip text not null unique check (nip ~ '^[0-9]{18}$'),
  created_at timestamptz not null default now()
);
alter table public.lecturer_profiles enable row level security;
revoke all on public.lecturer_profiles from anon, authenticated;
grant select on public.lecturer_profiles to authenticated;
create policy lecturer_profiles_read_self_or_admin
  on public.lecturer_profiles for select to authenticated
  using (user_id = (select auth.uid()) or (select public.current_app_role()) = 'admin');

create or replace function public.enroll_lecturer(p_full_name text, p_nip text)
returns public.lecturer_profiles language plpgsql security definer set search_path = '' as $$
declare
  v_user uuid := (select auth.uid());
  v_result public.lecturer_profiles;
begin
  if v_user is null or not (select public.current_user_email_verified_upi()) then
    raise exception 'verified campus account required' using errcode = '42501';
  end if;
  if length(btrim(p_full_name)) not between 1 and 100 or p_nip !~ '^[0-9]{18}$' then
    raise exception 'invalid lecturer identity' using errcode = '22023';
  end if;
  if exists (select 1 from public.student_profiles where user_id = v_user) then
    raise exception 'account already has a student profile' using errcode = '23514';
  end if;
  insert into public.app_user_roles(user_id, role) values (v_user, 'lecturer')
    on conflict(user_id) do update set role = 'lecturer'
    where public.app_user_roles.role in ('student', 'lecturer');
  if (select public.current_app_role()) <> 'lecturer' then
    raise exception 'lecturer enrollment not allowed' using errcode = '42501';
  end if;
  insert into public.lecturer_profiles(user_id, full_name, nip)
  values (v_user, btrim(p_full_name), p_nip)
  on conflict(user_id) do update set full_name = excluded.full_name
    where public.lecturer_profiles.nip = excluded.nip
  returning * into v_result;
  if v_result.user_id is null then
    raise exception 'lecturer identity conflict' using errcode = '23505';
  end if;
  return v_result;
end;
$$;
revoke all on function public.enroll_lecturer(text, text) from public, anon;
grant execute on function public.enroll_lecturer(text, text) to authenticated;

create table public.lecturer_activities (
  id text primary key check (id ~ '^[A-Za-z0-9_-]{1,100}$'),
  lecturer_user_id uuid not null references public.lecturer_profiles(user_id) on delete cascade,
  schema_version smallint not null check (schema_version in (1, 2, 3)),
  type text not null check (type in ('scientific', 'community')),
  title text not null check (length(btrim(title)) between 1 and 120),
  description text not null check (length(btrim(description)) between 1 and 2000),
  student_count integer not null check (student_count between 1 and 100),
  role_ids text[], roles jsonb,
  start_date date not null,
  end_date date not null check (end_date >= start_date),
  hours_per_week integer not null check (hours_per_week between 1 and 168),
  work_mode text not null check (work_mode in ('Daring', 'Luring', 'Hybrid')),
  revision integer not null default 1 check (revision > 0),
  created_at timestamptz not null default now(), updated_at timestamptz not null default now(),
  check ((schema_version = 1 and role_ids is not null and roles is null)
    or (schema_version in (2, 3) and roles is not null and jsonb_typeof(roles) = 'array'))
);
create index lecturer_activities_owner_updated_idx
  on public.lecturer_activities(lecturer_user_id, updated_at desc);
alter table public.lecturer_activities enable row level security;
revoke all on public.lecturer_activities from anon, authenticated;
grant select on public.lecturer_activities to authenticated;
create policy lecturer_activities_read_owner_or_admin
  on public.lecturer_activities for select to authenticated
  using (lecturer_user_id = (select auth.uid()) or (select public.current_app_role()) = 'admin');

create table public.faculty_invitations (
  id text primary key,
  lecturer_user_id uuid not null references public.lecturer_profiles(user_id) on delete cascade,
  student_user_id uuid not null references auth.users(id) on delete cascade,
  lecturer_name text not null check (length(btrim(lecturer_name)) between 1 and 100),
  student_name text not null check (length(btrim(student_name)) between 1 and 100),
  activity_id text not null references public.lecturer_activities(id) on delete cascade,
  activity_revision integer not null check (activity_revision > 0),
  role_index integer not null check (role_index between 0 and 4),
  message text not null check (length(btrim(message)) between 1 and 1000),
  activity_snapshot jsonb not null,
  status text not null default 'pending' check (status in ('pending', 'accepted', 'rejected')),
  created_at timestamptz not null default now(), updated_at timestamptz not null default now(),
  unique (lecturer_user_id, activity_id, student_user_id)
);
create index faculty_invitations_lecturer_created_idx
  on public.faculty_invitations(lecturer_user_id, created_at desc);
create index faculty_invitations_student_created_idx
  on public.faculty_invitations(student_user_id, created_at desc);
alter table public.faculty_invitations enable row level security;
revoke all on public.faculty_invitations from anon, authenticated;
grant select on public.faculty_invitations to authenticated;
create policy faculty_invitations_read_participants
  on public.faculty_invitations for select to authenticated
  using (lecturer_user_id = (select auth.uid()) or student_user_id = (select auth.uid()));

drop policy lecturer_activities_read_owner_or_admin on public.lecturer_activities;
create policy lecturer_activities_read_participants
  on public.lecturer_activities for select to authenticated
  using (
    lecturer_user_id = (select auth.uid())
    or (select public.current_app_role()) = 'admin'
    or exists (select 1 from public.faculty_invitations i
      where i.activity_id = id and i.student_user_id = (select auth.uid()))
  );

create or replace function public.send_faculty_invitation(
  p_activity_id text, p_expected_revision integer, p_student_user_id uuid,
  p_role_index integer, p_message text, p_invitation_id text
) returns public.faculty_invitations
language plpgsql security definer set search_path = '' as $$
declare
  v_user uuid := (select auth.uid());
  v_activity public.lecturer_activities;
  v_student public.student_directory;
  v_existing public.faculty_invitations;
  v_role jsonb;
  v_lecturer_name text;
  v_role_count integer;
  v_result public.faculty_invitations;
  v_snapshot jsonb;
begin
  if v_user is null or not (select public.current_user_email_verified_upi())
    or (select public.current_app_role()) <> 'lecturer' then
    raise exception 'verified lecturer account required' using errcode = '42501';
  end if;
  if p_student_user_id = v_user or length(btrim(p_message)) not between 1 and 1000
     or p_role_index not between 0 and 4 then
    raise exception 'invalid invitation' using errcode = '22023';
  end if;
  select * into v_activity from public.lecturer_activities
    where id = p_activity_id and lecturer_user_id = v_user for update;
  if not found or v_activity.revision <> p_expected_revision then
    raise exception 'activity revision conflict or unavailable' using errcode = '40001';
  end if;
  select * into v_student from public.student_directory where user_id = p_student_user_id;
  if not found or not v_student.active or not (v_activity.type = any(v_student.activity_types))
    or v_student.hours_per_week < v_activity.hours_per_week
    or not (v_activity.work_mode = any(v_student.work_modes))
    or v_student.start_date > v_activity.start_date or v_student.end_date < v_activity.end_date then
    raise exception 'student readiness no longer matches' using errcode = '23514';
  end if;
  if v_activity.schema_version = 1 then
    v_role_count := cardinality(v_activity.role_ids);
    v_role := case v_activity.type
      when 'scientific' then case p_role_index
        when 0 then jsonb_build_object('title','Riset literatur','quantity',1,'skillIds',jsonb_build_array('kajian-literatur','metodologi-penelitian'))
        when 1 then jsonb_build_object('title','Penulisan','quantity',1,'skillIds',jsonb_build_array('penulisan','sitasi'))
        when 2 then jsonb_build_object('title','Analisis data','quantity',1,'skillIds',jsonb_build_array('analisis-data','statistika'))
        else null end
      when 'community' then case p_role_index
        when 0 then jsonb_build_object('title','Media edukasi','quantity',1,'skillIds',jsonb_build_array('desain-grafis','penyusunan-materi'))
        when 1 then jsonb_build_object('title','Dokumentasi','quantity',1,'skillIds',jsonb_build_array('fotografi','editing-video'))
        when 2 then jsonb_build_object('title','Pendampingan','quantity',1,'skillIds',jsonb_build_array('komunikasi','pendampingan'))
        else null end
      else null end;
  else
    v_role_count := jsonb_array_length(v_activity.roles);
    v_role := v_activity.roles->p_role_index;
  end if;
  if p_role_index >= coalesce(v_role_count, 0) or v_role is null or not exists (
    select 1 from jsonb_array_elements_text(v_role->'skillIds') as s(skill)
    where s.skill = any(v_student.skill_ids)
  ) then
    raise exception 'student readiness no longer matches role' using errcode = '23514';
  end if;
  select * into v_existing from public.faculty_invitations
    where lecturer_user_id=v_user and activity_id=p_activity_id and student_user_id=p_student_user_id;
  if found then
    if v_existing.id <> p_invitation_id or v_existing.message <> btrim(p_message)
       or v_existing.role_index <> p_role_index or v_existing.activity_revision <> p_expected_revision then
      raise exception 'invitation already exists with different content' using errcode = '23505';
    end if;
    return v_existing;
  end if;
  select full_name into v_lecturer_name from public.lecturer_profiles where user_id = v_user;
  v_snapshot := jsonb_build_object(
    'schemaVersion', v_activity.schema_version, 'type', v_activity.type,
    'title', v_activity.title, 'description', v_activity.description,
    'studentCount', v_activity.student_count, 'roleIds', to_jsonb(v_activity.role_ids),
    'roles', v_activity.roles, 'startDate', v_activity.start_date,
    'endDate', v_activity.end_date, 'hoursPerWeek', v_activity.hours_per_week,
    'workMode', v_activity.work_mode, 'revision', v_activity.revision,
    'createdAt', v_activity.created_at, 'updatedAt', v_activity.updated_at
  );
  insert into public.faculty_invitations (
    id, lecturer_user_id, student_user_id, lecturer_name, student_name,
    activity_id, activity_revision, role_index, message, activity_snapshot
  ) values (
    p_invitation_id, v_user, p_student_user_id, v_lecturer_name, v_student.full_name,
    p_activity_id, v_activity.revision, p_role_index, btrim(p_message), v_snapshot
  ) returning * into v_result;
  return v_result;
end;
$$;
revoke all on function public.send_faculty_invitation(text, integer, uuid, integer, text, text) from public, anon;
grant execute on function public.send_faculty_invitation(text, integer, uuid, integer, text, text) to authenticated;

create or replace function public.decide_faculty_invitation(p_invitation_id text, p_decision text)
returns public.faculty_invitations
language plpgsql security definer set search_path = '' as $$
declare
  v_user uuid := (select auth.uid());
  v_invitation public.faculty_invitations;
  v_activity public.lecturer_activities;
  v_capacity integer;
  v_position integer;
  v_result public.faculty_invitations;
begin
  if v_user is null or not (select public.current_user_email_verified_upi())
    or (select public.current_app_role()) <> 'student' then
    raise exception 'verified student account required' using errcode = '42501';
  end if;
  if p_decision not in ('accepted', 'rejected') then
    raise exception 'invalid decision' using errcode = '22023';
  end if;
  select * into v_invitation from public.faculty_invitations
    where id = p_invitation_id and student_user_id = v_user for update;
  if not found then raise exception 'invitation not found' using errcode = 'P0002'; end if;
  if v_invitation.status = p_decision then return v_invitation; end if;
  if v_invitation.status <> 'pending' then raise exception 'invitation already decided' using errcode = '23514'; end if;
  if p_decision = 'accepted' then
    select * into v_activity from public.lecturer_activities where id = v_invitation.activity_id for update;
    if not found or v_activity.revision <> v_invitation.activity_revision
      or v_activity.start_date < current_date then
      raise exception 'activity changed or already started' using errcode = '23514';
    end if;
    perform pg_advisory_xact_lock(hashtextextended(v_activity.id || ':' || v_invitation.role_index::text, 0));
    v_capacity := case when v_activity.schema_version = 1 then 1
      else (v_activity.roles->v_invitation.role_index->>'quantity')::integer end;
    select p into v_position from generate_series(0, v_capacity - 1) as p
      where not exists (select 1 from public.activity_memberships m
        where m.activity_id=v_activity.id and m.role_index=v_invitation.role_index and m.position=p)
      order by p limit 1;
    if v_position is null then raise exception 'role capacity is full' using errcode = '23514'; end if;
    insert into public.activity_memberships (
      activity_id, student_user_id, invitation_id, student_name, role_index, position
    ) values (v_activity.id, v_user, v_invitation.id, v_invitation.student_name,
      v_invitation.role_index, v_position);
  end if;
  update public.faculty_invitations set status=p_decision, updated_at=now()
    where id=p_invitation_id returning * into v_result;
  return v_result;
end;
$$;
revoke all on function public.decide_faculty_invitation(text, text) from public, anon;
grant execute on function public.decide_faculty_invitation(text, text) to authenticated;

create table public.activity_memberships (
  activity_id text not null references public.lecturer_activities(id) on delete cascade,
  student_user_id uuid not null references auth.users(id) on delete cascade,
  invitation_id text not null unique references public.faculty_invitations(id) on delete cascade,
  student_name text not null check (length(btrim(student_name)) between 1 and 100),
  role_index integer not null check (role_index between 0 and 4),
  position integer not null check (position between 0 and 99),
  joined_at timestamptz not null default now(),
  primary key (activity_id, student_user_id), unique (activity_id, role_index, position)
);
alter table public.activity_memberships enable row level security;
revoke all on public.activity_memberships from anon, authenticated;
grant select on public.activity_memberships to authenticated;
create policy activity_memberships_read_participants
  on public.activity_memberships for select to authenticated
  using (
    student_user_id = (select auth.uid()) or (select public.current_app_role()) = 'admin'
    or exists (select 1 from public.lecturer_activities a
      where a.id = activity_id and a.lecturer_user_id = (select auth.uid()))
  );

create or replace function public.save_lecturer_activity(p_activity jsonb, p_expected_revision integer)
returns public.lecturer_activities
language plpgsql security definer set search_path = '' as $$
declare
  v_user uuid := (select auth.uid());
  v_old public.lecturer_activities;
  v_result public.lecturer_activities;
  v_id text := p_activity->>'id';
  v_schema smallint := (p_activity->>'schemaVersion')::smallint;
begin
  if v_user is null or not (select public.current_user_email_verified_upi())
     or (select public.current_app_role()) not in ('lecturer', 'admin') then
    raise exception 'verified lecturer account required' using errcode = '42501';
  end if;
  select * into v_old from public.lecturer_activities where id = v_id for update;
  if found then
    if v_old.lecturer_user_id <> v_user and (select public.current_app_role()) <> 'admin' then
      raise exception 'activity owner mismatch' using errcode = '42501';
    end if;
    if v_old.revision <> p_expected_revision then
      raise exception 'activity revision conflict' using errcode = '40001';
    end if;
    if exists (select 1 from public.activity_memberships m where m.activity_id = v_id)
       and (v_old.type <> p_activity->>'type' or v_old.student_count <> (p_activity->>'studentCount')::integer
         or v_old.start_date <> (p_activity->>'startDate')::date
         or v_old.end_date <> (p_activity->>'endDate')::date
         or v_old.roles is distinct from p_activity->'roles'
         or v_old.role_ids is distinct from array(select jsonb_array_elements_text(coalesce(p_activity->'roleIds','[]'::jsonb)))) then
      raise exception 'activity already has members' using errcode = '23514';
    end if;
    update public.lecturer_activities set
      schema_version = v_schema, type = p_activity->>'type', title = btrim(p_activity->>'title'),
      description = btrim(p_activity->>'description'), student_count = (p_activity->>'studentCount')::integer,
      role_ids = case when v_schema = 1 then array(select jsonb_array_elements_text(p_activity->'roleIds')) else null end,
      roles = case when v_schema = 1 then null else p_activity->'roles' end,
      start_date = (p_activity->>'startDate')::date, end_date = (p_activity->>'endDate')::date,
      hours_per_week = (p_activity->>'hoursPerWeek')::integer, work_mode = p_activity->>'workMode',
      revision = revision + 1, updated_at = now()
    where id = v_id returning * into v_result;
  else
    if p_expected_revision <> 0 then
      raise exception 'activity revision conflict' using errcode = '40001';
    end if;
    insert into public.lecturer_activities (
      id, lecturer_user_id, schema_version, type, title, description, student_count,
      role_ids, roles, start_date, end_date, hours_per_week, work_mode
    ) values (
      v_id, v_user, v_schema, p_activity->>'type', btrim(p_activity->>'title'),
      btrim(p_activity->>'description'), (p_activity->>'studentCount')::integer,
      case when v_schema = 1 then array(select jsonb_array_elements_text(p_activity->'roleIds')) else null end,
      case when v_schema = 1 then null else p_activity->'roles' end,
      (p_activity->>'startDate')::date, (p_activity->>'endDate')::date,
      (p_activity->>'hoursPerWeek')::integer, p_activity->>'workMode'
    ) returning * into v_result;
  end if;
  return v_result;
end;
$$;
revoke all on function public.save_lecturer_activity(jsonb, integer) from public, anon;
grant execute on function public.save_lecturer_activity(jsonb, integer) to authenticated;

do $$
begin
  if not exists (select 1 from pg_publication_tables where pubname='supabase_realtime'
      and schemaname='public' and tablename='lecturer_activities') then
    alter publication supabase_realtime add table public.lecturer_activities;
  end if;
  if not exists (select 1 from pg_publication_tables where pubname='supabase_realtime'
      and schemaname='public' and tablename='faculty_invitations') then
    alter publication supabase_realtime add table public.faculty_invitations;
  end if;
  if not exists (select 1 from pg_publication_tables where pubname='supabase_realtime'
      and schemaname='public' and tablename='activity_memberships') then
    alter publication supabase_realtime add table public.activity_memberships;
  end if;
end;
$$;
