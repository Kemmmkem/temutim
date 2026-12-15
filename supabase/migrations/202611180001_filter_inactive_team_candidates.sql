-- Keep recommendation eligibility consistent with send_team_invitation.
-- Previously find_team_candidates returned every verified student profile,
-- while send_team_invitation only accepted active student_directory rows.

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
    join public.student_directory as directory
      on directory.user_id = profiles.user_id
     and directory.active = true
    where profiles.user_id <> (select auth.uid())
      and users.email_confirmed_at is not null
      and lower(users.email) ~ '^[^[:space:]@]+@upi[.]edu$'
      and roles.role = 'student'
    order by lower(profiles.full_name), profiles.user_id;
end;
$$;

revoke all on function public.find_team_candidates(text) from public, anon;
grant execute on function public.find_team_candidates(text) to authenticated;
