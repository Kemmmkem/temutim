-- Real student-to-student team invitations and accepted memberships.

do $$
begin
  if not exists (select 1 from pg_type where typname = 'team_invitation_status') then
    create type public.team_invitation_status as enum ('pending', 'accepted', 'rejected');
  end if;
end
$$;

create table if not exists public.team_invitations (
  id uuid primary key default gen_random_uuid(),
  team_need_id uuid not null references public.team_needs(id) on delete cascade,
  sender_user_id uuid not null references auth.users(id) on delete cascade,
  recipient_user_id uuid not null references auth.users(id) on delete cascade,
  sender_name text not null check (length(btrim(sender_name)) between 1 and 100),
  recipient_name text not null check (length(btrim(recipient_name)) between 1 and 100),
  recipient_program_study_id text not null,
  team_name text not null check (length(btrim(team_name)) between 1 and 60),
  competition_name text not null,
  needed_role text not null,
  needed_skills text[] not null default '{}',
  status public.team_invitation_status not null default 'pending',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  decided_at timestamptz,
  constraint team_invitations_not_self check (sender_user_id <> recipient_user_id),
  unique (team_need_id, recipient_user_id)
);

create table if not exists public.team_members (
  team_need_id uuid not null references public.team_needs(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  invitation_id uuid not null unique references public.team_invitations(id) on delete restrict,
  full_name text not null check (length(btrim(full_name)) between 1 and 100),
  program_study_id text not null,
  joined_at timestamptz not null default now(),
  primary key (team_need_id, user_id)
);

create index if not exists team_invitations_recipient_status_idx
  on public.team_invitations(recipient_user_id, status, created_at desc);
create index if not exists team_invitations_sender_status_idx
  on public.team_invitations(sender_user_id, status, created_at desc);
create index if not exists team_members_user_idx
  on public.team_members(user_id, joined_at desc);

alter table public.team_invitations enable row level security;
alter table public.team_members enable row level security;
revoke all on table public.team_invitations from anon, authenticated;
revoke all on table public.team_members from anon, authenticated;
grant select on table public.team_invitations to authenticated;
grant select on table public.team_members to authenticated;

drop policy if exists team_invitations_read_participants on public.team_invitations;
create policy team_invitations_read_participants
  on public.team_invitations for select to authenticated
  using (
    sender_user_id = (select auth.uid())
    or recipient_user_id = (select auth.uid())
  );

create or replace function public.can_read_team_membership(p_team_need_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.team_needs n
    where n.id = p_team_need_id and n.user_id = (select auth.uid())
  ) or exists (
    select 1 from public.team_members m
    where m.team_need_id = p_team_need_id and m.user_id = (select auth.uid())
  )
$$;
revoke all on function public.can_read_team_membership(uuid) from public, anon;
grant execute on function public.can_read_team_membership(uuid) to authenticated;

drop policy if exists team_members_read_participants on public.team_members;
create policy team_members_read_participants
  on public.team_members for select to authenticated
  using ((select public.can_read_team_membership(team_need_id)));

create or replace function public.send_team_invitation(
  p_team_need_id uuid,
  p_recipient_user_id uuid
)
returns public.team_invitations
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_actor uuid := (select auth.uid());
  v_need public.team_needs;
  v_sender public.student_profiles;
  v_recipient public.student_directory;
  v_result public.team_invitations;
  v_members integer;
begin
  if v_actor is null
     or not public.current_user_email_verified_upi()
     or public.current_app_role() <> 'student' then
    raise exception 'verified student account required' using errcode = '42501';
  end if;
  if p_recipient_user_id is null or p_recipient_user_id = v_actor then
    raise exception 'cannot invite yourself' using errcode = '22023';
  end if;

  select * into v_need from public.team_needs
  where id = p_team_need_id and user_id = v_actor
  for update;
  if not found then
    raise exception 'team need not found or not owned' using errcode = '42501';
  end if;

  select * into v_sender from public.student_profiles where user_id = v_actor;
  if not found then
    raise exception 'sender student profile required' using errcode = 'P0002';
  end if;
  select * into v_recipient from public.student_directory
  where user_id = p_recipient_user_id and active = true;
  if not found then
    raise exception 'recipient profile is not available' using errcode = 'P0002';
  end if;

  select count(*)::integer into v_members
  from public.team_members where team_need_id = v_need.id;
  if v_members >= v_need.additional_members then
    raise exception 'team is full' using errcode = 'P0001';
  end if;
  if exists (
    select 1 from public.team_members
    where team_need_id = v_need.id and user_id = p_recipient_user_id
  ) then
    raise exception 'candidate is already a member' using errcode = '23505';
  end if;

  insert into public.team_invitations (
    team_need_id, sender_user_id, recipient_user_id,
    sender_name, recipient_name, recipient_program_study_id,
    team_name, competition_name, needed_role, needed_skills
  ) values (
    v_need.id, v_actor, p_recipient_user_id,
    v_sender.full_name, v_recipient.full_name, v_recipient.program_study_id,
    v_need.name,
    coalesce(nullif(v_need.competition_category, ''), v_need.competition_id),
    v_need.creator_role, v_need.needed_skills
  )
  returning * into v_result;
  return v_result;
exception
  when unique_violation then
    raise exception 'invitation already exists' using errcode = '23505';
end
$$;

create or replace function public.decide_team_invitation(
  p_invitation_id uuid,
  p_decision text
)
returns public.team_invitations
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_actor uuid := (select auth.uid());
  v_invitation public.team_invitations;
  v_need public.team_needs;
  v_profile public.student_profiles;
  v_members integer;
begin
  if v_actor is null
     or not public.current_user_email_verified_upi()
     or public.current_app_role() <> 'student' then
    raise exception 'verified student account required' using errcode = '42501';
  end if;
  if p_decision not in ('accepted', 'rejected') then
    raise exception 'invalid decision' using errcode = '22023';
  end if;

  select * into v_invitation from public.team_invitations
  where id = p_invitation_id for update;
  if not found or v_invitation.recipient_user_id <> v_actor then
    raise exception 'invitation not found for recipient' using errcode = '42501';
  end if;
  if v_invitation.status <> 'pending' then
    return v_invitation;
  end if;

  if p_decision = 'accepted' then
    select * into v_need from public.team_needs
    where id = v_invitation.team_need_id for update;
    if not found then
      raise exception 'team no longer exists' using errcode = 'P0002';
    end if;
    select count(*)::integer into v_members
    from public.team_members where team_need_id = v_need.id;
    if v_members >= v_need.additional_members then
      raise exception 'team is full' using errcode = 'P0001';
    end if;
    select * into v_profile from public.student_profiles where user_id = v_actor;
    if not found then
      raise exception 'student profile required' using errcode = 'P0002';
    end if;
    insert into public.team_members(
      team_need_id, user_id, invitation_id, full_name, program_study_id
    ) values (
      v_need.id, v_actor, v_invitation.id,
      v_profile.full_name, v_profile.program_study_id
    ) on conflict (team_need_id, user_id) do nothing;
  end if;

  update public.team_invitations set
    status = p_decision::public.team_invitation_status,
    decided_at = now(), updated_at = now()
  where id = v_invitation.id
  returning * into v_invitation;
  return v_invitation;
end
$$;

revoke all on function public.send_team_invitation(uuid, uuid) from public, anon;
revoke all on function public.decide_team_invitation(uuid, text) from public, anon;
grant execute on function public.send_team_invitation(uuid, uuid) to authenticated;
grant execute on function public.decide_team_invitation(uuid, text) to authenticated;

do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public'
      and tablename = 'team_invitations'
  ) then
    alter publication supabase_realtime add table public.team_invitations;
  end if;
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public'
      and tablename = 'team_members'
  ) then
    alter publication supabase_realtime add table public.team_members;
  end if;
end
$$;
