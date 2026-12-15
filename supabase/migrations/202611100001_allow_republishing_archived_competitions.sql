-- Allow an Admin to restore an archived competition directly to published.
-- The database audit log records the transition as a publish action.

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
    or (v_old.status = 'archived' and v_status in ('published','archived'))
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
        published_at = case
          when v_status = 'published' and v_old.status <> 'published' then now()
          else v_old.published_at
        end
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
