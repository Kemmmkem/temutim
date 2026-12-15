-- Additional allowlisted indicators for the unified stakeholder dashboard.
-- No lecturer names, NIP values, or account identifiers leave the database.

create trigger lecturer_profiles_touch_admin_metrics
  after insert or update or delete on public.lecturer_profiles
  for each row execute function public.touch_admin_metrics_event();

create trigger app_user_roles_touch_admin_metrics
  after insert or update or delete on public.app_user_roles
  for each row execute function public.touch_admin_metrics_event();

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
      'activityCount', (select count(*)::integer from public.lecturer_activities),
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
        (select coalesce(sum(student_count), 0)::integer from public.lecturer_activities),
      'filledPositions', (select count(*)::integer from public.activity_memberships),
      'uniqueStudents', (select count(distinct student_user_id)::integer from public.activity_memberships)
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
