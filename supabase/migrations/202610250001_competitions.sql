-- Supabase-backed competitions with server-side revision checks and immutable admin audit.
create table public.competitions (
  id text primary key check (length(btrim(id)) between 1 and 120),
  schema_version smallint not null default 1 check (schema_version = 1),
  title text not null check (length(btrim(title)) between 1 and 120),
  organizer text not null check (length(btrim(organizer)) between 1 and 120),
  category text not null check (length(btrim(category)) between 1 and 100),
  level text not null check (length(btrim(level)) between 1 and 100),
  description text not null check (length(btrim(description)) between 1 and 4000),
  registration_url text not null check (registration_url ~* '^https?://[^[:space:]]+$'),
  poster_url text,
  registration_deadline timestamptz not null,
  event_start timestamptz,
  event_end timestamptz,
  publication_at timestamptz,
  status text not null check (status in ('draft', 'scheduled', 'published', 'ended', 'archived')),
  target_audience text[] not null default array['student']::text[]
    check (cardinality(target_audience) > 0 and target_audience <@ array['student','lecturer']::text[]),
  creator_uid uuid not null references auth.users(id),
  last_editor_uid uuid not null references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  published_at timestamptz,
  revision integer not null default 1 check (revision > 0),
  check (event_end is null or event_start is null or event_end >= event_start),
  check (status <> 'scheduled' or publication_at is not null)
);

create index competitions_admin_updated_idx
  on public.competitions(updated_at desc);
create index competitions_student_deadline_idx
  on public.competitions(registration_deadline)
  where status = 'published' and 'student' = any(target_audience);

alter table public.competitions enable row level security;
revoke all on table public.competitions from anon, authenticated;
grant select, insert, update on table public.competitions to authenticated;

create policy competitions_visible_to_verified_campus
  on public.competitions for select to authenticated
  using (
    status = 'published'
    and registration_deadline > now()
    and 'student' = any(target_audience)
    and (select public.current_user_email_verified_upi())
    and (select public.current_app_role()) in ('student', 'lecturer', 'admin')
  );

create policy competitions_admin_manage
  on public.competitions for all to authenticated
  using (
    (select public.current_user_email_verified_upi())
    and (select public.current_app_role()) = 'admin'
  )
  with check (
    (select public.current_user_email_verified_upi())
    and (select public.current_app_role()) = 'admin'
  );

create table public.admin_audit_logs (
  id bigint generated always as identity primary key,
  actor_uid uuid not null references auth.users(id),
  object_type text not null check (object_type = 'competition'),
  object_id text not null,
  action text not null check (action in ('create','edit','schedule','publish','unpublish','end','archive','status-change')),
  revision integer not null check (revision > 0),
  occurred_at timestamptz not null default now(),
  unique (object_id, revision)
);
alter table public.admin_audit_logs enable row level security;
revoke all on table public.admin_audit_logs from anon, authenticated;
grant select on table public.admin_audit_logs to authenticated;
create policy admin_audit_logs_admin_read
  on public.admin_audit_logs for select to authenticated
  using (
    (select public.current_user_email_verified_upi())
    and (select public.current_app_role()) = 'admin'
  );

create or replace function public.save_competition(
  p_value jsonb,
  p_expected_revision integer
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_actor uuid := auth.uid();
  v_id text := p_value ->> 'id';
  v_status text := p_value ->> 'status';
  v_old public.competitions%rowtype;
  v_new public.competitions%rowtype;
  v_old_revision integer := 0;
  v_action text;
begin
  if v_actor is null
     or not public.current_user_email_verified_upi()
     or public.current_app_role() <> 'admin' then
    raise exception 'admin access required' using errcode = '42501';
  end if;
  if jsonb_typeof(p_value) <> 'object'
     or v_id is null
     or jsonb_typeof(p_value -> 'targetAudience') <> 'array' then
    raise exception 'invalid competition payload' using errcode = '22023';
  end if;
  if v_status not in ('draft','scheduled','published','ended','archived') then
    raise exception 'invalid competition status' using errcode = '23514';
  end if;

  select * into v_old
  from public.competitions
  where id = v_id
  for update;

  if found then
    v_old_revision := v_old.revision;
  end if;
  if p_expected_revision is distinct from v_old_revision then
    raise exception 'revision conflict' using errcode = '40001';
  end if;

  if found and not (
    (v_old.status = 'draft' and v_status in ('draft','scheduled','published','archived'))
    or (v_old.status = 'scheduled' and v_status in ('draft','scheduled','published','archived'))
    or (v_old.status = 'published' and v_status in ('draft','published','ended','archived'))
    or (v_old.status = 'ended' and v_status in ('ended','archived'))
    or (v_old.status = 'archived' and v_status = 'archived')
  ) then
    raise exception 'invalid status transition' using errcode = '23514';
  end if;

  if v_status in ('scheduled','published') then
    if nullif(btrim(p_value ->> 'title'), '') is null
       or nullif(btrim(p_value ->> 'organizer'), '') is null
       or nullif(btrim(p_value ->> 'category'), '') is null
       or nullif(btrim(p_value ->> 'level'), '') is null
       or nullif(btrim(p_value ->> 'description'), '') is null
       or nullif(p_value ->> 'registrationUrl', '') is null
       or (p_value ->> 'registrationDeadline')::timestamptz <= now() then
      raise exception 'competition publication validation failed' using errcode = '23514';
    end if;
  end if;
  if v_status = 'scheduled'
     and (p_value ->> 'publicationAt')::timestamptz <= now() then
    raise exception 'scheduled publication must be in the future' using errcode = '23514';
  end if;

  if v_old.id is null then
    insert into public.competitions (
      id, schema_version, title, organizer, category, level, description,
      registration_url, poster_url, registration_deadline, event_start, event_end,
      publication_at, status, target_audience, creator_uid, last_editor_uid,
      revision, published_at
    ) values (
      v_id, 1, btrim(p_value ->> 'title'), btrim(p_value ->> 'organizer'),
      btrim(p_value ->> 'category'), btrim(p_value ->> 'level'),
      btrim(p_value ->> 'description'), btrim(p_value ->> 'registrationUrl'),
      nullif(p_value ->> 'posterUrl', ''),
      (p_value ->> 'registrationDeadline')::timestamptz,
      nullif(p_value ->> 'eventStart', '')::timestamptz,
      nullif(p_value ->> 'eventEnd', '')::timestamptz,
      nullif(p_value ->> 'publicationAt', '')::timestamptz,
      v_status,
      array(select jsonb_array_elements_text(p_value -> 'targetAudience')),
      v_actor, v_actor, 1,
      case when v_status = 'published' then now() else null end
    )
    returning * into v_new;
    v_action := 'create';
  else
    update public.competitions
    set title = btrim(p_value ->> 'title'),
        organizer = btrim(p_value ->> 'organizer'),
        category = btrim(p_value ->> 'category'),
        level = btrim(p_value ->> 'level'),
        description = btrim(p_value ->> 'description'),
        registration_url = btrim(p_value ->> 'registrationUrl'),
        poster_url = nullif(p_value ->> 'posterUrl', ''),
        registration_deadline = (p_value ->> 'registrationDeadline')::timestamptz,
        event_start = nullif(p_value ->> 'eventStart', '')::timestamptz,
        event_end = nullif(p_value ->> 'eventEnd', '')::timestamptz,
        publication_at = nullif(p_value ->> 'publicationAt', '')::timestamptz,
        status = v_status,
        target_audience = array(select jsonb_array_elements_text(p_value -> 'targetAudience')),
        last_editor_uid = v_actor,
        updated_at = now(),
        revision = v_old_revision + 1,
        published_at = coalesce(v_old.published_at, case when v_status = 'published' then now() end)
    where id = v_id
    returning * into v_new;
    v_action := case
      when v_old.status = v_status then 'edit'
      when v_status = 'scheduled' then 'schedule'
      when v_status = 'published' then 'publish'
      when v_old.status = 'published' and v_status = 'draft' then 'unpublish'
      when v_status = 'ended' then 'end'
      when v_status = 'archived' then 'archive'
      else 'status-change'
    end;
  end if;

  insert into public.admin_audit_logs(actor_uid, object_type, object_id, action, revision)
  values (v_actor, 'competition', v_id, v_action, v_new.revision);

  return to_jsonb(v_new);
end;
$$;

revoke all on function public.save_competition(jsonb, integer) from public, anon;
grant execute on function public.save_competition(jsonb, integer) to authenticated;

do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime')
     and not exists (
       select 1 from pg_publication_tables
       where pubname = 'supabase_realtime'
         and schemaname = 'public'
         and tablename = 'competitions'
     ) then
    alter publication supabase_realtime add table public.competitions;
  end if;
end;
$$;

