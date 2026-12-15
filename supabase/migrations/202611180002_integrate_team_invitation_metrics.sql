-- Include student-to-student invitations and accepted team memberships in the
-- admin aggregate. Only campus-wide counts leave the database.

drop trigger if exists team_invitations_touch_admin_metrics
  on public.team_invitations;
create trigger team_invitations_touch_admin_metrics
  after insert or update or delete on public.team_invitations
  for each row execute function public.touch_admin_metrics_event();

drop trigger if exists team_members_touch_admin_metrics
  on public.team_members;
create trigger team_members_touch_admin_metrics
  after insert or update or delete on public.team_members
  for each row execute function public.touch_admin_metrics_event();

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
      'complete', (select count(*)::integer from public.student_profiles
        where cardinality(skill_ids) > 0 and cardinality(interest_ids) > 0),
      'byProgram', coalesce((
        select jsonb_object_agg(program_study_id, n)
        from (select program_study_id, count(*)::integer as n
          from public.student_profiles group by program_study_id) as programs
      ), '{}'::jsonb),
      'bySkill', coalesce((
        select jsonb_object_agg(skill, n)
        from (select skill, count(*)::integer as n
          from public.student_profiles
          cross join lateral unnest(skill_ids) as skills(skill)
          group by skill) as skills
      ), '{}'::jsonb),
      'byInterest', coalesce((
        select jsonb_object_agg(interest, n)
        from (select interest, count(*)::integer as n
          from public.student_profiles
          cross join lateral unnest(interest_ids) as interests(interest)
          group by interest) as interests
      ), '{}'::jsonb)
    ),
    'readiness', jsonb_build_object(
      'active', (select count(*)::integer
        from public.student_readiness where active),
      'byActivityType', coalesce((
        select jsonb_object_agg(activity_type, n)
        from (select activity_type, count(*)::integer as n
          from public.student_readiness
          cross join lateral unnest(activity_types) as types(activity_type)
          where active group by activity_type) as types
      ), '{}'::jsonb)
    ),
    'collaboration', jsonb_build_object(
      'teamNeeds', (select count(*)::integer from public.team_needs),
      'lecturerActivities',
        (select count(*)::integer from public.lecturer_activities),
      'requestedPositions',
        (select coalesce(sum(additional_members), 0)::integer
          from public.team_needs)
        + (select coalesce(sum(student_count), 0)::integer
          from public.lecturer_activities),
      'filledPositions',
        (select count(*)::integer from public.activity_memberships)
        + (select count(*)::integer from public.team_members),
      'uniqueStudents', (
        select count(distinct student_user_id)::integer
        from (
          select student_user_id
          from public.activity_memberships
          union all
          select user_id as student_user_id
          from public.team_members
        ) as involved_students
      )
    ),
    'invitations', coalesce((
      select jsonb_object_agg(status, n)
      from (
        select status, count(*)::integer as n
        from (
          select status::text from public.faculty_invitations
          union all
          select status::text from public.team_invitations
        ) as all_invitations
        group by status
      ) as statuses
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
    'schema_version', 2,
    'updated_at', now(),
    'metrics', v_metrics
  );
end;
$$;

revoke all on function public.admin_dashboard_metrics() from public, anon;
grant execute on function public.admin_dashboard_metrics() to authenticated;

create or replace function public.admin_stakeholder_metrics()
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
    'lecturers', jsonb_build_object(
      'total', (select count(*)::integer from public.lecturer_profiles),
      'activityCount',
        (select count(*)::integer from public.lecturer_activities),
      'activitiesByType', coalesce((
        select jsonb_object_agg(activity_type, n)
        from (
          select type as activity_type, count(*)::integer as n
          from public.lecturer_activities
          group by type
        ) as activity_types
      ), '{}'::jsonb)
    ),
    'collaboration', jsonb_build_object(
      'lecturerRequestedPositions',
        (select coalesce(sum(student_count), 0)::integer
          from public.lecturer_activities),
      'filledPositions',
        (select count(*)::integer from public.activity_memberships),
      'uniqueStudents', (
        select count(distinct student_user_id)::integer
        from (
          select student_user_id
          from public.activity_memberships
          union all
          select user_id as student_user_id
          from public.team_members
        ) as involved_students
      )
    ),
    'readinessBySkill', coalesce((
      select jsonb_object_agg(skill_id, n)
      from (
        select skill_id, count(distinct user_id)::integer as n
        from public.student_readiness
        cross join lateral unnest(skill_ids) as skills(skill_id)
        where active
        group by skill_id
      ) as ready_skills
    ), '{}'::jsonb),
    'teamSkillDemand', coalesce((
      select jsonb_object_agg(skill_id, n)
      from (
        select mapping.skill_id, count(*)::integer as n
        from public.team_needs as needs
        cross join lateral unnest(needs.needed_skills) as need(label)
        join (values
          ('Riset', 'riset'),
          ('Analisis bisnis', 'analisis-bisnis'),
          ('Pitching', 'pitching'),
          ('Desain', 'desain'),
          ('Desain UI/UX', 'desain-ui-ux'),
          ('Desain grafis', 'desain-grafis'),
          ('Pemrograman', 'pemrograman'),
          ('Frontend', 'frontend'),
          ('Backend', 'backend'),
          ('Pengembangan mobile', 'pengembangan-mobile'),
          ('Analisis data', 'analisis-data'),
          ('Visualisasi data', 'visualisasi-data'),
          ('Statistika', 'statistika'),
          ('Penulisan', 'penulisan'),
          ('Kajian literatur', 'kajian-literatur'),
          ('Metodologi penelitian', 'metodologi-penelitian'),
          ('Presentasi', 'public-speaking'),
          ('Public speaking', 'public-speaking'),
          ('Prototyping', 'prototyping'),
          ('Manajemen proyek', 'manajemen-proyek'),
          ('Keuangan', 'keuangan'),
          ('Pemasaran', 'pemasaran'),
          ('Copywriting', 'copywriting'),
          ('Editing video', 'editing-video'),
          ('Dokumentasi', 'dokumentasi'),
          ('Bahasa Inggris', 'bahasa-inggris')
        ) as mapping(label, skill_id) on mapping.label = need.label
        group by mapping.skill_id
      ) as demanded_skills
    ), '{}'::jsonb)
  ) into v_metrics;

  return v_metrics;
end;
$$;

revoke all on function public.admin_stakeholder_metrics() from public, anon;
grant execute on function public.admin_stakeholder_metrics() to authenticated;

update public.admin_metrics_events
set updated_at = clock_timestamp()
where id = 'current';
