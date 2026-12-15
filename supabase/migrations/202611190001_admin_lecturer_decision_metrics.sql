-- Anonymous lecturer indicators used by the campus decision dashboard.
-- No lecturer or student identity leaves the database.

create or replace function public.admin_lecturer_decision_metrics()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if (select auth.uid()) is null
     or not (select public.current_user_email_verified_upi())
     or (select public.current_app_role()) <> 'admin' then
    raise exception 'verified admin account required' using errcode = '42501';
  end if;

  return jsonb_build_object(
    'activeCount', (
      select count(distinct lecturer_user_id)::integer
      from public.lecturer_activities
    ),
    'activitiesByMonth', coalesce((
      select jsonb_object_agg(to_char(month_start, 'YYYY-MM'), activity_count)
      from (
        select
          month_start,
          count(activity.id)::integer as activity_count
        from generate_series(
          date_trunc('month', current_date) - interval '5 months',
          date_trunc('month', current_date),
          interval '1 month'
        ) as months(month_start)
        left join public.lecturer_activities as activity
          on activity.created_at >= month_start
         and activity.created_at < month_start + interval '1 month'
        group by month_start
        order by month_start
      ) as monthly_activity
    ), '{}'::jsonb),
    'uniqueStudents', (
      select count(distinct student_user_id)::integer
      from public.activity_memberships
    ),
    'requestedPositions', (
      select coalesce(sum(student_count), 0)::integer
      from public.lecturer_activities
    ),
    'filledPositions', (
      select count(*)::integer
      from public.activity_memberships
    )
  );
end;
$$;

revoke all on function public.admin_lecturer_decision_metrics()
  from public, anon;
grant execute on function public.admin_lecturer_decision_metrics()
  to authenticated;
