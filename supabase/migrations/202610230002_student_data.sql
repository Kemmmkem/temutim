-- Private student data, safe matching projection, and owned team needs.
create or replace function public.current_user_email_verified_upi()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from auth.users as u
    where u.id = (select auth.uid())
      and u.email_confirmed_at is not null
      and lower(u.email) ~ '^[^[:space:]@]+@upi[.]edu$'
  )
$$;

revoke all on function public.current_user_email_verified_upi() from public, anon;
grant execute on function public.current_user_email_verified_upi() to authenticated;

create or replace function public.text_array_has_unique_values(p_values text[])
returns boolean
language sql
immutable
set search_path = ''
as $$
  select cardinality(p_values) = count(distinct value)::integer
  from unnest(p_values) as valueset(value)
$$;

revoke all on function public.text_array_has_unique_values(text[]) from public, anon, authenticated;
grant execute on function public.text_array_has_unique_values(text[]) to authenticated;

create table public.student_profiles (
  user_id uuid primary key references auth.users (id) on delete cascade,
  schema_version smallint not null default 1 check (schema_version = 1),
  full_name text not null check (length(btrim(full_name)) between 1 and 100),
  nim text not null unique check (nim ~ '^[0-9]{5,20}$'),
  program_study_id text not null check (program_study_id in (
    'bisnis-digital', 'kewirausahaan', 'desain-produk-industri', 'pgsd', 'pgpaud'
  )),
  skill_ids text[] not null check (
    cardinality(skill_ids) between 1 and 6
    and public.text_array_has_unique_values(skill_ids)
    and skill_ids <@ array[
      'pitching','analisis-bisnis','pemasaran','negosiasi','keuangan','manajemen-proyek',
      'desain','desain-ui-ux','desain-grafis','branding','copywriting','prototyping',
      'editing-video','pemrograman','frontend','backend','pengembangan-mobile','basis-data',
      'ai-ml','riset','kajian-literatur','pengumpulan-data','analisis-data','statistika','penulisan'
    ]::text[]
  ),
  interest_ids text[] not null check (
    cardinality(interest_ids) between 1 and 4
    and public.text_array_has_unique_values(interest_ids)
    and interest_ids <@ array[
      'business-case','karya-ilmiah','hackathon','desain-ui-ux','pkm','data-science',
      'business-plan','esai','debat','inovasi-teknologi'
    ]::text[]
  ),
  experience text not null default '' check (length(experience) <= 2000),
  certificate jsonb,
  portfolio jsonb,
  revision integer not null default 1 check (revision > 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (certificate is null or length(btrim(experience)) > 0)
);

alter table public.student_profiles enable row level security;
revoke all on table public.student_profiles from anon, authenticated;
grant select, insert, update on table public.student_profiles to authenticated;

create policy student_profiles_select_own
  on public.student_profiles for select to authenticated
  using (user_id = (select auth.uid()));
create policy student_profiles_insert_own_verified_student
  on public.student_profiles for insert to authenticated
  with check (
    user_id = (select auth.uid())
    and (select public.current_user_email_verified_upi())
    and (select public.current_app_role()) = 'student'
  );
create policy student_profiles_update_own_verified_student
  on public.student_profiles for update to authenticated
  using (user_id = (select auth.uid()))
  with check (
    user_id = (select auth.uid())
    and (select public.current_user_email_verified_upi())
    and (select public.current_app_role()) = 'student'
  );

create table public.student_readiness (
  user_id uuid primary key references auth.users (id) on delete cascade,
  full_name text not null check (length(btrim(full_name)) between 1 and 100),
  program_study_id text not null check (program_study_id in (
    'bisnis-digital', 'kewirausahaan', 'desain-produk-industri', 'pgsd', 'pgpaud'
  )),
  skill_ids text[] not null check (
    cardinality(skill_ids) between 1 and 6
    and public.text_array_has_unique_values(skill_ids)
    and skill_ids <@ array[
      'pitching','analisis-bisnis','pemasaran','negosiasi','keuangan','manajemen-proyek',
      'desain','branding','basis-data','ai-ml','riset','kajian-literatur',
      'metodologi-penelitian','pengumpulan-data','survei','wawancara','analisis-data',
      'statistika','visualisasi-data','penulisan','sitasi','bahasa-inggris',
      'penulisan-laporan','editing','komunikasi','public-speaking','fasilitasi',
      'pendampingan','penyusunan-materi','desain-grafis','desain-ui-ux','copywriting',
      'fotografi','editing-video','dokumentasi','koordinasi','logistik','pemrograman',
      'frontend','backend','pengembangan-mobile','prototyping'
    ]::text[]
  ),
  experience text not null default '' check (length(experience) <= 2000),
  active boolean not null default false,
  activity_types text[] not null check (
    cardinality(activity_types) between 1 and 2
    and activity_types <@ array['scientific','community']::text[]
  ),
  start_date date not null,
  end_date date not null check (end_date >= start_date),
  hours_per_week integer not null check (hours_per_week between 1 and 168),
  work_modes text[] not null check (
    cardinality(work_modes) between 1 and 3
    and work_modes <@ array['Daring','Luring','Hybrid']::text[]
  ),
  updated_at timestamptz not null default now()
);

alter table public.student_readiness enable row level security;
revoke all on table public.student_readiness from anon, authenticated;
grant select, insert, update, delete on table public.student_readiness to authenticated;
create policy student_readiness_select_own
  on public.student_readiness for select to authenticated
  using (user_id = (select auth.uid()));
create policy student_readiness_write_own_verified_student
  on public.student_readiness for all to authenticated
  using (user_id = (select auth.uid()))
  with check (
    user_id = (select auth.uid())
    and (select public.current_user_email_verified_upi())
    and (select public.current_app_role()) = 'student'
  );

-- A separate, allowlisted table supports Realtime without exposing experience,
-- NIM, email, or file metadata from the private readiness/profile tables.
create table public.student_directory (
  user_id uuid primary key references auth.users (id) on delete cascade,
  full_name text not null,
  program_study_id text not null,
  skill_ids text[] not null,
  active boolean not null,
  activity_types text[] not null,
  start_date date not null,
  end_date date not null,
  hours_per_week integer not null,
  work_modes text[] not null,
  updated_at timestamptz not null default now()
);

alter table public.student_directory enable row level security;
revoke all on table public.student_directory from anon, authenticated;
grant select on table public.student_directory to authenticated;
create policy student_directory_read_matching_students
  on public.student_directory for select to authenticated
  using (
    user_id = (select auth.uid())
    or (
      active
      and (select public.current_user_email_verified_upi())
      and (select public.current_app_role()) in ('student', 'lecturer', 'admin')
    )
  );

create or replace function public.sync_student_directory()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if tg_op = 'DELETE' then
    delete from public.student_directory where user_id = old.user_id;
    return old;
  end if;
  if not new.active then
    delete from public.student_directory where user_id = new.user_id;
    return new;
  end if;
  insert into public.student_directory (
    user_id, full_name, program_study_id, skill_ids, active, activity_types,
    start_date, end_date, hours_per_week, work_modes, updated_at
  ) values (
    new.user_id, new.full_name, new.program_study_id, new.skill_ids, new.active,
    new.activity_types, new.start_date, new.end_date, new.hours_per_week,
    new.work_modes, new.updated_at
  )
  on conflict (user_id) do update set
    full_name = excluded.full_name,
    program_study_id = excluded.program_study_id,
    skill_ids = excluded.skill_ids,
    active = excluded.active,
    activity_types = excluded.activity_types,
    start_date = excluded.start_date,
    end_date = excluded.end_date,
    hours_per_week = excluded.hours_per_week,
    work_modes = excluded.work_modes,
    updated_at = excluded.updated_at;
  return new;
end;
$$;

revoke all on function public.sync_student_directory() from public, anon, authenticated;
create trigger student_readiness_sync_directory
  after insert or update or delete on public.student_readiness
  for each row execute function public.sync_student_directory();

do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public' and tablename = 'student_directory'
  ) then
    alter publication supabase_realtime add table public.student_directory;
  end if;
end;
$$;

create table public.team_needs (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  competition_id text not null check (competition_id in ('Business','Tech','Research')),
  name text not null check (length(btrim(name)) between 1 and 60),
  creator_role text not null check (length(btrim(creator_role)) between 1 and 80),
  additional_members integer not null check (additional_members between 1 and 4),
  needed_skills text[] not null check (
    cardinality(needed_skills) between 1 and 10
    and public.text_array_has_unique_values(needed_skills)
    and needed_skills <@ array[
      'Riset','Analisis bisnis','Pitching','Desain','Desain UI/UX','Desain grafis',
      'Pemrograman','Frontend','Backend','Pengembangan mobile','Analisis data',
      'Visualisasi data','Statistika','Penulisan','Kajian literatur','Metodologi penelitian',
      'Presentasi','Public speaking','Prototyping','Manajemen proyek','Keuangan','Pemasaran',
      'Copywriting','Editing video','Dokumentasi','Bahasa Inggris'
    ]::text[]
  ),
  revision integer not null default 1 check (revision > 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, competition_id)
);
create index team_needs_user_updated_idx on public.team_needs (user_id, updated_at desc);

alter table public.team_needs enable row level security;
revoke all on table public.team_needs from anon, authenticated;
grant select, insert, update, delete on table public.team_needs to authenticated;
create policy team_needs_owner_access
  on public.team_needs for all to authenticated
  using (user_id = (select auth.uid()))
  with check (
    user_id = (select auth.uid())
    and (select public.current_user_email_verified_upi())
    and (select public.current_app_role()) = 'student'
  );

