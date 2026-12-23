-- Admin-managed student/Faculty Advisor links. Certificate queues and private
-- file access already follow the current assignment; this migration adds a
-- direct admin workflow to create or change that assignment.

create or replace function public.student_assigned_advisor()
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_actor uuid := (select auth.uid());
  v_department_id uuid;
  v_advisor jsonb;
begin
  select s.department_id into v_department_id
  from public.students s
  join public.profiles p on p.id = s.user_id
  where s.user_id = v_actor and p.role = 'student' and p.status = 'active';
  if not found then
    raise exception 'ACTIVE_STUDENT_REQUIRED' using errcode = '42501';
  end if;

  select jsonb_build_object(
    'user_id', advisor_profile.id,
    'display_name', advisor_profile.display_name,
    'email', advisor_profile.email,
    'department', department.name
  ) into v_advisor
  from public.student_advisor_assignments assignment
  join public.advisors advisor on advisor.user_id = assignment.advisor_user_id
  join public.profiles advisor_profile on advisor_profile.id = advisor.user_id
    and advisor_profile.role = 'advisor' and advisor_profile.status = 'active'
  join public.departments department on department.id = advisor.department_id
  where assignment.student_user_id = v_actor
    and assignment.valid_from <= current_date
    and (assignment.valid_until is null or assignment.valid_until >= current_date)
    and advisor.department_id = v_department_id
  order by assignment.valid_from desc, assignment.created_at desc
  limit 1;

  if v_advisor is null then
    return jsonb_build_object('assigned', false);
  end if;
  return jsonb_build_object('assigned', true, 'advisor', v_advisor);
end;
$$;

revoke all on function public.student_assigned_advisor() from public, anon;
grant execute on function public.student_assigned_advisor() to authenticated;

create or replace function public.admin_student_advisor_options(p_student_user_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_department_id uuid;
  v_student_name text;
  v_current jsonb;
  v_advisors jsonb;
begin
  select s.department_id, p.display_name into v_department_id, v_student_name
  from public.students s
  join public.profiles p on p.id = s.user_id
  where s.user_id = p_student_user_id and p.role = 'student' and p.status = 'active';
  if not found then
    raise exception 'ACTIVE_STUDENT_REQUIRED' using errcode = 'P0002';
  end if;
  if not private.can_manage_department(v_department_id) then
    raise exception 'ADVISOR_ASSIGNMENT_FORBIDDEN' using errcode = '42501';
  end if;

  select jsonb_build_object(
    'user_id', advisor_profile.id,
    'display_name', advisor_profile.display_name,
    'email', advisor_profile.email,
    'active', advisor_profile.status = 'active'
  ) into v_current
  from public.student_advisor_assignments assignment
  join public.advisors advisor on advisor.user_id = assignment.advisor_user_id
    and advisor.department_id = v_department_id
  join public.profiles advisor_profile on advisor_profile.id = assignment.advisor_user_id
    and advisor_profile.role = 'advisor'
  where assignment.student_user_id = p_student_user_id
    and assignment.valid_from <= current_date
    and (assignment.valid_until is null or assignment.valid_until >= current_date)
  order by assignment.valid_from desc, assignment.created_at desc
  limit 1;

  select coalesce(jsonb_agg(jsonb_build_object(
    'user_id', advisor_profile.id,
    'display_name', advisor_profile.display_name,
    'email', advisor_profile.email
  ) order by advisor_profile.display_name), '[]'::jsonb)
  into v_advisors
  from public.advisors advisor
  join public.profiles advisor_profile on advisor_profile.id = advisor.user_id
    and advisor_profile.role = 'advisor' and advisor_profile.status = 'active'
  where advisor.department_id = v_department_id;

  return jsonb_build_object(
    'student_user_id', p_student_user_id,
    'student_name', v_student_name,
    'current_advisor', v_current,
    'advisors', v_advisors
  );
end;
$$;

create or replace function public.admin_set_student_advisor(
  p_student_user_id uuid,
  p_advisor_user_id uuid
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_actor uuid := (select auth.uid());
  v_department_id uuid;
  v_student_name text;
  v_advisor_name text;
  v_current_id uuid;
  v_current_advisor_id uuid;
  v_current_valid_from date;
  v_assignment_id uuid;
begin
  -- Serialize assignment changes for one student before checking their current
  -- assignment so concurrent admin actions cannot create conflicting links.
  select s.department_id, p.display_name into v_department_id, v_student_name
  from public.students s
  join public.profiles p on p.id = s.user_id
  where s.user_id = p_student_user_id and p.role = 'student' and p.status = 'active'
  for update of s;
  if not found then
    raise exception 'ACTIVE_STUDENT_REQUIRED' using errcode = 'P0002';
  end if;
  if not private.can_manage_department(v_department_id) then
    raise exception 'ADVISOR_ASSIGNMENT_FORBIDDEN' using errcode = '42501';
  end if;

  if p_advisor_user_id is not null then
    select advisor_profile.display_name into v_advisor_name
    from public.advisors advisor
    join public.profiles advisor_profile on advisor_profile.id = advisor.user_id
      and advisor_profile.role = 'advisor' and advisor_profile.status = 'active'
    where advisor.user_id = p_advisor_user_id
      and advisor.department_id = v_department_id;
    if not found then
      raise exception 'ACTIVE_ADVISOR_NOT_IN_STUDENT_DEPARTMENT' using errcode = '22023';
    end if;
  end if;

  select assignment.id, assignment.advisor_user_id, assignment.valid_from
    into v_current_id, v_current_advisor_id, v_current_valid_from
  from public.student_advisor_assignments assignment
  where assignment.student_user_id = p_student_user_id
    and assignment.valid_from <= current_date
    and (assignment.valid_until is null or assignment.valid_until >= current_date)
  order by assignment.valid_from desc, assignment.created_at desc
  limit 1
  for update;

  if v_current_advisor_id is not distinct from p_advisor_user_id then
    return jsonb_build_object(
      'changed', false,
      'student_user_id', p_student_user_id,
      'advisor_user_id', p_advisor_user_id
    );
  end if;

  if v_current_id is not null then
    if v_current_valid_from < current_date then
      update public.student_advisor_assignments
      set valid_until = current_date - 1
      where id = v_current_id;
    else
      delete from public.student_advisor_assignments where id = v_current_id;
    end if;
  end if;

  if p_advisor_user_id is not null then
    insert into public.student_advisor_assignments (
      student_user_id, advisor_user_id, assigned_by
    ) values (p_student_user_id, p_advisor_user_id, v_actor)
    returning id into v_assignment_id;
  end if;

  insert into public.audit_events (
    actor_user_id, action, target_table, target_id, reason, old_values, new_values
  ) values (
    v_actor,
    case when p_advisor_user_id is null then 'student_advisor.unassigned'
      when v_current_id is null then 'student_advisor.assigned'
      else 'student_advisor.changed' end,
    'student_advisor_assignments', coalesce(v_assignment_id, v_current_id),
    'Faculty Advisor assignment updated by an authorized administrator.',
    jsonb_build_object('advisor_user_id', v_current_advisor_id),
    jsonb_build_object('advisor_user_id', p_advisor_user_id)
  );

  return jsonb_build_object(
    'changed', true,
    'student_user_id', p_student_user_id,
    'student_name', v_student_name,
    'advisor_user_id', p_advisor_user_id,
    'advisor_name', v_advisor_name
  );
end;
$$;

revoke all on function public.admin_student_advisor_options(uuid) from public, anon;
revoke all on function public.admin_set_student_advisor(uuid, uuid) from public, anon;
grant execute on function public.admin_student_advisor_options(uuid) to authenticated;
grant execute on function public.admin_set_student_advisor(uuid, uuid) to authenticated;

-- Include the current relationship in the admin directory so it is visible
-- without opening each student's assignment dialog.
create or replace function public.admin_roster_directory(
  p_search text default null,
  p_limit integer default 100,
  p_offset integer default 0
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_rows jsonb;
  v_total integer;
  v_limit integer := greatest(1, least(coalesce(p_limit, 100), 200));
  v_offset integer := greatest(coalesce(p_offset, 0), 0);
  v_query text := lower(trim(coalesce(p_search, '')));
begin
  if not exists (
    select 1 from public.profiles p
    join public.admin_memberships am on am.user_id = p.id
    where p.id = auth.uid() and p.role = 'admin' and p.status = 'active'
  ) then
    raise exception 'ACTIVE_ADMIN_REQUIRED' using errcode = '42501';
  end if;

  select count(*)::integer into v_total
  from public.profiles p
  left join public.students s on s.user_id = p.id
  left join public.advisors a on a.user_id = p.id
  left join public.admin_memberships target_admin on target_admin.user_id = p.id
  where p.status = 'active' and p.role in ('student', 'advisor', 'admin')
    and (v_query = '' or lower(p.display_name) like '%' || v_query || '%'
      or lower(coalesce(p.email, '')) like '%' || v_query || '%'
      or lower(coalesce(s.roll_number, a.employee_code, '')) like '%' || v_query || '%')
    and ((p.role = 'student' and private.can_view_department(s.department_id))
      or (p.role = 'advisor' and private.can_view_department(a.department_id))
      or (p.role = 'admin' and private.can_view_department(target_admin.department_id)));

  select coalesce(jsonb_agg(to_jsonb(r) order by r.display_name), '[]'::jsonb)
    into v_rows
  from (
    select p.id as user_id, p.display_name, p.email, p.role::text as account_role,
      p.status::text as status,
      coalesce(student_department.name, advisor_department.name, admin_department.name) as department,
      coalesce(s.roll_number, a.employee_code) as institutional_id,
      s.batch_start_year, s.batch_end_year, s.entry_type::text as entry_type,
      assignment.advisor_user_id as assigned_advisor_id,
      assigned_advisor.display_name as assigned_advisor_name,
      assigned_advisor.email as assigned_advisor_email,
      target_admin.role::text as admin_role,
      coalesce((select sum(pl.points)::integer from public.point_ledger pl
        join public.academic_cycles ac on ac.id = pl.academic_cycle_id and ac.is_active
        where pl.student_user_id = p.id), 0) as points,
      case when s.entry_type = 'lateral' then
        (select ac.lateral_total_cap from public.academic_cycles ac where ac.is_active limit 1)
        else (select ac.regular_total_cap from public.academic_cycles ac where ac.is_active limit 1)
      end as total_cap
    from public.profiles p
    left join public.students s on s.user_id = p.id
    left join public.departments student_department on student_department.id = s.department_id
    left join public.advisors a on a.user_id = p.id
    left join public.departments advisor_department on advisor_department.id = a.department_id
    left join public.admin_memberships target_admin on target_admin.user_id = p.id
    left join public.departments admin_department on admin_department.id = target_admin.department_id
    left join lateral (
      select current_assignment.advisor_user_id
      from public.student_advisor_assignments current_assignment
      where current_assignment.student_user_id = p.id
        and current_assignment.valid_from <= current_date
        and (current_assignment.valid_until is null
          or current_assignment.valid_until >= current_date)
      order by current_assignment.valid_from desc, current_assignment.created_at desc
      limit 1
    ) assignment on p.role = 'student'
    left join public.advisors assigned_advisor_record
      on assigned_advisor_record.user_id = assignment.advisor_user_id
      and assigned_advisor_record.department_id = s.department_id
    left join public.profiles assigned_advisor
      on assigned_advisor.id = assigned_advisor_record.user_id
      and assigned_advisor.role = 'advisor'
    where p.status = 'active' and p.role in ('student', 'advisor', 'admin')
      and (v_query = '' or lower(p.display_name) like '%' || v_query || '%'
        or lower(coalesce(p.email, '')) like '%' || v_query || '%'
        or lower(coalesce(s.roll_number, a.employee_code, '')) like '%' || v_query || '%')
      and ((p.role = 'student' and private.can_view_department(s.department_id))
        or (p.role = 'advisor' and private.can_view_department(a.department_id))
        or (p.role = 'admin' and private.can_view_department(target_admin.department_id)))
    order by p.display_name limit v_limit offset v_offset
  ) r;

  return jsonb_build_object(
    'total_count', v_total,
    'limit', v_limit,
    'offset', v_offset,
    'rows', v_rows
  );
end;
$$;

revoke all on function public.admin_roster_directory(text, integer, integer)
  from public, anon;
grant execute on function public.admin_roster_directory(text, integer, integer)
  to authenticated;
