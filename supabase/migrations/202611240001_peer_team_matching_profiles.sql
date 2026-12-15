-- Peer team matching is based on the student's saved profile.
-- Lecturer readiness remains a separate, opt-in directory for lecturer activities.

create or replace function public.find_team_candidates(p_competition_id text)
returns table (
  user_id uuid,
  full_name text,
  program_study_id text,
  skill_ids text[],
  interest_ids text[],
  experience text
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if (select auth.uid()) is null
     or not (select public.current_user_email_verified_upi())
     or (select public.current_app_role()) <> 'student' then
    raise exception 'Verified student account required' using errcode = '42501';
  end if;

  if not exists (
    select 1
    from public.team_needs as needs
    where needs.user_id = (select auth.uid())
      and needs.competition_id = p_competition_id
  ) then
    raise exception 'Saved team need required' using errcode = '42501';
  end if;

  return query
    select
      profiles.user_id,
      profiles.full_name,
      profiles.program_study_id,
      profiles.skill_ids,
      profiles.interest_ids,
      profiles.experience
    from public.student_profiles as profiles
    join auth.users as users on users.id = profiles.user_id
    join public.app_user_roles as roles on roles.user_id = profiles.user_id
    where profiles.user_id <> (select auth.uid())
      and users.email_confirmed_at is not null
      and lower(users.email) ~ '^[^[:space:]@]+@upi[.]edu$'
      and roles.role = 'student'
    order by lower(profiles.full_name), profiles.user_id;
end;
$$;

revoke all on function public.find_team_candidates(text) from public, anon;
grant execute on function public.find_team_candidates(text) to authenticated;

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
  v_recipient public.student_profiles;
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

  select * into v_recipient from public.student_profiles
  where user_id = p_recipient_user_id;
  if not found or not exists (
    select 1
    from auth.users as users
    join public.app_user_roles as roles on roles.user_id = users.id
    where users.id = p_recipient_user_id
      and users.email_confirmed_at is not null
      and lower(users.email) ~ '^[^[:space:]@]+@upi[.]edu$'
      and roles.role = 'student'
  ) then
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

revoke all on function public.send_team_invitation(uuid, uuid) from public, anon;
grant execute on function public.send_team_invitation(uuid, uuid) to authenticated;
