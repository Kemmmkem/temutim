-- Allow team needs to reference competitions published from Supabase.
alter table public.team_needs
  drop constraint if exists team_needs_competition_id_check;

alter table public.team_needs
  add column if not exists competition_category text not null default '';

-- Store distinct skill requirements for each requested teammate.
alter table public.team_needs
  add column if not exists member_skills jsonb not null default '{}'::jsonb;

alter table public.team_needs
  add constraint team_needs_member_skills_object_check
  check (jsonb_typeof(member_skills) = 'object');

-- Broaden team role names while keeping bounded, non-empty values.
alter table public.team_needs
  drop constraint if exists team_needs_creator_role_check;

alter table public.team_needs
  add constraint team_needs_creator_role_check
  check (length(btrim(creator_role)) between 1 and 80);
