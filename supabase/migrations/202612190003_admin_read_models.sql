-- T-011: narrow admin read APIs with role/department checks and bounded pages.

create or replace function public.admin_dashboard_summary()
returns jsonb language plpgsql security definer set search_path = '' as $$
declare v_rows jsonb;
begin
  if not exists (select 1 from public.profiles p join public.admin_memberships am on am.user_id = p.id
      where p.id = auth.uid() and p.role = 'admin' and p.status = 'active') then
    raise exception 'ACTIVE_ADMIN_REQUIRED' using errcode = '42501';
  end if;
  select coalesce(jsonb_agg(to_jsonb(x) order by x.department_name), '[]'::jsonb) into v_rows
  from (
    select d.id as department_id, d.name as department_name,
      (select count(*) from public.students s where s.department_id = d.id) as enrolled,
      (select coalesce(sum(pl.points), 0) from public.point_ledger pl join public.students s on s.user_id = pl.student_user_id
        where s.department_id = d.id and pl.academic_cycle_id = ac.id) as awarded_points,
      (select count(*) from public.certificates c join public.students s on s.user_id = c.student_user_id
        where s.department_id = d.id and c.academic_cycle_id = ac.id) as submissions,
      (select count(*) from public.certificates c join public.students s on s.user_id = c.student_user_id
        where s.department_id = d.id and c.academic_cycle_id = ac.id
          and c.status in ('submitted', 'flagged')) as awaiting_review
    from public.departments d left join public.academic_cycles ac on ac.is_active
    where private.can_view_department(d.id)
  ) x;
  return jsonb_build_object('departments', v_rows);
end;
$$;

create or replace function public.admin_student_directory(
  p_search text default null, p_limit integer default 50, p_offset integer default 0
)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  v_rows jsonb;
  v_total integer;
  v_limit integer := greatest(1, least(coalesce(p_limit, 50), 100));
  v_offset integer := greatest(coalesce(p_offset, 0), 0);
  v_query text := lower(trim(coalesce(p_search, '')));
begin
  if not exists (select 1 from public.profiles p join public.admin_memberships am on am.user_id = p.id
      where p.id = auth.uid() and p.role = 'admin' and p.status = 'active') then
    raise exception 'ACTIVE_ADMIN_REQUIRED' using errcode = '42501';
  end if;
  select count(*)::integer into v_total
  from public.profiles p join public.students s on s.user_id = p.id
  where private.can_view_department(s.department_id) and (v_query = ''
    or lower(p.display_name) like '%' || v_query || '%'
    or lower(coalesce(p.email, '')) like '%' || v_query || '%'
    or lower(s.roll_number) like '%' || v_query || '%');
  select coalesce(jsonb_agg(to_jsonb(x) order by x.display_name), '[]'::jsonb) into v_rows
  from (
    select p.id as student_user_id, p.display_name, p.email, p.status::text as status,
      s.roll_number, s.entry_type::text as entry_type, s.batch_start_year, s.batch_end_year,
      d.name as department, coalesce(sum(pl.points), 0)::integer as points,
      case when s.entry_type = 'lateral' then ac.lateral_total_cap else ac.regular_total_cap end as total_cap
    from public.profiles p join public.students s on s.user_id = p.id
    join public.departments d on d.id = s.department_id
    left join public.academic_cycles ac on ac.is_active
    left join public.point_ledger pl on pl.student_user_id = p.id and pl.academic_cycle_id = ac.id
    where private.can_view_department(s.department_id) and (v_query = ''
      or lower(p.display_name) like '%' || v_query || '%'
      or lower(coalesce(p.email, '')) like '%' || v_query || '%'
      or lower(s.roll_number) like '%' || v_query || '%')
    group by p.id, p.display_name, p.email, p.status, s.roll_number, s.entry_type,
      s.batch_start_year, s.batch_end_year, d.name, ac.regular_total_cap, ac.lateral_total_cap
    order by p.display_name limit v_limit offset v_offset
  ) x;
  return jsonb_build_object('total_count', v_total, 'limit', v_limit,
    'offset', v_offset, 'rows', v_rows);
end;
$$;

create or replace function public.admin_submission_queue(
  p_status text default null, p_limit integer default 50, p_offset integer default 0
)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  v_rows jsonb;
  v_total integer;
  v_limit integer := greatest(1, least(coalesce(p_limit, 50), 100));
  v_offset integer := greatest(coalesce(p_offset, 0), 0);
  v_status text := nullif(trim(coalesce(p_status, '')), '');
begin
  if not exists (select 1 from public.profiles p join public.admin_memberships am on am.user_id = p.id
      where p.id = auth.uid() and p.role = 'admin' and p.status = 'active') then
    raise exception 'ACTIVE_ADMIN_REQUIRED' using errcode = '42501';
  end if;
  select count(*)::integer into v_total
  from public.certificates c join public.students s on s.user_id = c.student_user_id
  where private.can_view_department(s.department_id)
    and (v_status is null or c.status::text = v_status);
  select coalesce(jsonb_agg(to_jsonb(x) order by x.created_at desc), '[]'::jsonb) into v_rows
  from (
    select c.id, c.student_user_id, c.academic_cycle_id, c.title,
      c.claimed_activity_type as activity_type,
      c.claimed_group::text as activity_group, c.activity_date, c.status::text as status,
      c.created_at, c.object_path, c.extracted_fields, c.extraction_confidence, c.flag_reasons,
      p.display_name as student_name, p.email as student_email,
      s.roll_number, d.name as department,
      s.batch_start_year, s.batch_end_year,
      coalesce((select sum(pl.points) from public.point_ledger pl
        where pl.certificate_id = c.id and pl.entry_type = 'award'), 0)::integer as points_awarded,
      (select rd.reason from public.review_decisions rd where rd.certificate_id = c.id
        order by rd.created_at desc limit 1) as latest_review_reason
    from public.certificates c join public.students s on s.user_id = c.student_user_id
    join public.profiles p on p.id = s.user_id join public.departments d on d.id = s.department_id
    where private.can_view_department(s.department_id)
      and (v_status is null or c.status::text = v_status)
    order by c.created_at desc limit v_limit offset v_offset
  ) x;
  return jsonb_build_object('total_count', v_total, 'limit', v_limit,
    'offset', v_offset, 'rows', v_rows);
end;
$$;

create or replace function public.admin_audit_log(p_limit integer default 100, p_offset integer default 0)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  v_rows jsonb;
  v_limit integer := greatest(1, least(coalesce(p_limit, 100), 200));
  v_offset integer := greatest(coalesce(p_offset, 0), 0);
begin
  if not exists (select 1 from public.profiles p join public.admin_memberships am on am.user_id = p.id
      where p.id = auth.uid() and p.role = 'admin' and p.status = 'active') then
    raise exception 'ACTIVE_ADMIN_REQUIRED' using errcode = '42501';
  end if;
  select coalesce(jsonb_agg(to_jsonb(x) order by x.created_at desc), '[]'::jsonb) into v_rows
  from (
    select ae.id, ae.action, ae.target_table, ae.target_id, ae.reason,
      ae.old_values, ae.new_values, ae.created_at, actor.display_name as actor_name
    from public.audit_events ae left join public.profiles actor on actor.id = ae.actor_user_id
    where exists (
      select 1 from public.admin_memberships am join public.profiles p on p.id = am.user_id
      where p.id = auth.uid() and p.role = 'admin' and p.status = 'active'
        and (am.role = 'super_admin' or (am.role = 'auditor' and am.department_id is null))
    ) or (
      ae.target_table = 'profiles' and exists (select 1 from public.students s
        where s.user_id = ae.target_id and private.can_view_department(s.department_id))
    ) or (
      ae.target_table = 'certificates' and exists (select 1 from public.certificates c
        join public.students s on s.user_id = c.student_user_id
        where c.id = ae.target_id and private.can_view_department(s.department_id))
    ) or (
      ae.target_table = 'students' and exists (select 1 from public.students s
        where s.user_id = ae.target_id and private.can_view_department(s.department_id))
    ) or (
      ae.target_table in ('academic_cycles', 'activity_rules') and exists (
        select 1 from public.profiles p join public.admin_memberships am on am.user_id = p.id
        where p.id = auth.uid() and p.role = 'admin' and p.status = 'active'
      )
    )
    order by ae.created_at desc limit v_limit offset v_offset
  ) x;
  return jsonb_build_object('limit', v_limit, 'offset', v_offset, 'rows', v_rows);
end;
$$;

-- Admin clients use the scoped audit RPC, not the broader legacy table policy.
drop policy if exists "admins read audit events" on public.audit_events;
revoke select on public.audit_events from authenticated;

revoke all on function public.admin_dashboard_summary() from public, anon;
revoke all on function public.admin_student_directory(text, integer, integer) from public, anon;
revoke all on function public.admin_submission_queue(text, integer, integer) from public, anon;
revoke all on function public.admin_audit_log(integer, integer) from public, anon;
grant execute on function public.admin_dashboard_summary() to authenticated;
grant execute on function public.admin_student_directory(text, integer, integer) to authenticated;
grant execute on function public.admin_submission_queue(text, integer, integer) to authenticated;
grant execute on function public.admin_audit_log(integer, integer) to authenticated;
