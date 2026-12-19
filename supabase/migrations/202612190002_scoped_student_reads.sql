-- T-009: paginated and role-scoped point and advisor roster read models.

create or replace function public.student_points_summary()
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_actor uuid := (select auth.uid());
  v_entry public.student_entry_type;
  v_cycle public.academic_cycles%rowtype;
  v_groups jsonb;
  v_history jsonb;
  v_total integer;
begin
  select s.entry_type into v_entry
  from public.students s join public.profiles p on p.id = s.user_id
  where s.user_id = v_actor and p.role = 'student' and p.status = 'active';
  if not found then
    raise exception 'ACTIVE_STUDENT_REQUIRED' using errcode = '42501';
  end if;

  select ac.* into v_cycle from public.academic_cycles ac where ac.is_active;
  if not found then
    return jsonb_build_object('cycle', null, 'total_points', 0, 'total_cap', 0,
      'groups', '[]'::jsonb, 'history', '[]'::jsonb);
  end if;

  select coalesce(jsonb_agg(jsonb_build_object(
    'group', grouped.activity_group::text,
    'points', grouped.points,
    'cap', case when v_entry = 'lateral' then v_cycle.lateral_group_cap else v_cycle.regular_group_cap end
  ) order by grouped.activity_group), '[]'::jsonb)
  into v_groups
  from (
    select all_groups.activity_group, coalesce(sum(pl.points), 0)::integer as points
    from unnest(enum_range(null::public.activity_group)) as all_groups(activity_group)
    left join public.point_ledger pl on pl.activity_group = all_groups.activity_group
      and pl.student_user_id = v_actor and pl.academic_cycle_id = v_cycle.id
    group by all_groups.activity_group
  ) grouped;

  select coalesce(sum(pl.points), 0)::integer into v_total
  from public.point_ledger pl
  where pl.student_user_id = v_actor and pl.academic_cycle_id = v_cycle.id;

  select coalesce(jsonb_agg(to_jsonb(h) order by h.created_at desc), '[]'::jsonb)
  into v_history
  from (
    select c.id, c.title, c.claimed_activity_type as activity_type,
      c.claimed_group::text as activity_group, c.activity_date,
      c.status::text as status, c.created_at,
      coalesce(sum(pl.points), 0)::integer as points_awarded,
      (select rd.reason from public.review_decisions rd
        where rd.certificate_id = c.id order by rd.created_at desc limit 1) as review_reason
    from public.certificates c
    left join public.point_ledger pl on pl.certificate_id = c.id and pl.entry_type = 'award'
    where c.student_user_id = v_actor and c.academic_cycle_id = v_cycle.id
    group by c.id order by c.created_at desc limit 100
  ) h;

  return jsonb_build_object(
    'cycle', jsonb_build_object('id', v_cycle.id, 'name', v_cycle.name,
      'starts_on', v_cycle.starts_on, 'ends_on', v_cycle.ends_on),
    'total_points', v_total,
    'total_cap', case when v_entry = 'lateral' then v_cycle.lateral_total_cap else v_cycle.regular_total_cap end,
    'groups', v_groups,
    'history', v_history
  );
end;
$$;

create or replace function public.advisor_student_roster(
  p_limit integer default 50,
  p_offset integer default 0
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_actor uuid := (select auth.uid());
  v_rows jsonb;
  v_total integer;
  v_limit integer := greatest(1, least(coalesce(p_limit, 50), 100));
  v_offset integer := greatest(coalesce(p_offset, 0), 0);
begin
  if not exists (select 1 from public.profiles p where p.id = v_actor
      and p.role = 'advisor' and p.status = 'active') then
    raise exception 'ACTIVE_ADVISOR_REQUIRED' using errcode = '42501';
  end if;

  select count(*)::integer into v_total
  from public.student_advisor_assignments saa
  join public.students s on s.user_id = saa.student_user_id
  join public.profiles p on p.id = s.user_id and p.status = 'active'
  where saa.advisor_user_id = v_actor and saa.valid_from <= current_date
    and (saa.valid_until is null or saa.valid_until >= current_date);

  select coalesce(jsonb_agg(to_jsonb(r) order by r.display_name), '[]'::jsonb)
  into v_rows
  from (
    select p.id as student_user_id, p.display_name, s.roll_number,
      s.batch_start_year, s.batch_end_year, s.entry_type::text as entry_type,
      d.name as department, coalesce(sum(pl.points), 0)::integer as points,
      case when s.entry_type = 'lateral' then ac.lateral_total_cap else ac.regular_total_cap end as total_cap
    from public.student_advisor_assignments saa
    join public.students s on s.user_id = saa.student_user_id
    join public.profiles p on p.id = s.user_id and p.status = 'active'
    join public.departments d on d.id = s.department_id
    left join public.academic_cycles ac on ac.is_active
    left join public.point_ledger pl on pl.student_user_id = s.user_id and pl.academic_cycle_id = ac.id
    where saa.advisor_user_id = v_actor and saa.valid_from <= current_date
      and (saa.valid_until is null or saa.valid_until >= current_date)
    group by p.id, p.display_name, s.roll_number, s.batch_start_year,
      s.batch_end_year, s.entry_type, d.name, ac.regular_total_cap, ac.lateral_total_cap
    order by p.display_name limit v_limit offset v_offset
  ) r;

  return jsonb_build_object('total_count', v_total, 'limit', v_limit,
    'offset', v_offset, 'rows', v_rows);
end;
$$;

create or replace function public.advisor_student_detail(p_student_user_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare v_result jsonb;
begin
  if not private.is_current_advisor_for(p_student_user_id) then
    raise exception 'ADVISOR_NOT_ASSIGNED_TO_STUDENT' using errcode = '42501';
  end if;

  select jsonb_build_object(
    'student_user_id', p.id,
    'display_name', p.display_name,
    'roll_number', s.roll_number,
    'email', p.email,
    'entry_type', s.entry_type::text,
    'batch_start_year', s.batch_start_year,
    'batch_end_year', s.batch_end_year,
    'department', d.name,
    'points', coalesce((select sum(pl.points)::integer from public.point_ledger pl
      where pl.student_user_id = p.id and pl.academic_cycle_id = ac.id), 0),
    'total_cap', case when s.entry_type = 'lateral' then ac.lateral_total_cap else ac.regular_total_cap end,
    'groups', (select coalesce(jsonb_agg(jsonb_build_object('group', grouped.activity_group::text,
      'points', grouped.points, 'cap', case when s.entry_type = 'lateral'
        then ac.lateral_group_cap else ac.regular_group_cap end) order by grouped.activity_group), '[]'::jsonb)
      from (
        select all_groups.activity_group, coalesce(sum(pl.points), 0)::integer as points
        from unnest(enum_range(null::public.activity_group)) as all_groups(activity_group)
        left join public.point_ledger pl on pl.activity_group = all_groups.activity_group
          and pl.student_user_id = p.id and pl.academic_cycle_id = ac.id
        group by all_groups.activity_group
      ) grouped),
    'recent_submissions', (select coalesce(jsonb_agg(to_jsonb(recent) order by recent.created_at desc), '[]'::jsonb)
      from (select c.id, c.title, c.status::text as status, c.created_at,
        coalesce((select sum(l.points)::integer from public.point_ledger l
          where l.certificate_id = c.id and l.entry_type = 'award'), 0) as points_awarded
        from public.certificates c where c.student_user_id = p.id
        order by c.created_at desc limit 20) recent)
  ) into v_result
  from public.profiles p
  join public.students s on s.user_id = p.id
  join public.departments d on d.id = s.department_id
  left join public.academic_cycles ac on ac.is_active
  where p.id = p_student_user_id and p.status = 'active';

  return v_result;
end;
$$;

-- T-007: review queue contains only currently assigned students and claims that
-- are still waiting for a person. Certificates and files remain private.
create or replace function public.advisor_review_queue(p_limit integer default 100, p_offset integer default 0)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  v_actor uuid := (select auth.uid());
  v_rows jsonb;
  v_total integer;
  v_limit integer := greatest(1, least(coalesce(p_limit, 100), 200));
  v_offset integer := greatest(coalesce(p_offset, 0), 0);
begin
  if not exists (select 1 from public.profiles p where p.id = v_actor
      and p.role = 'advisor' and p.status = 'active') then
    raise exception 'ACTIVE_ADVISOR_REQUIRED' using errcode = '42501';
  end if;
  select count(*)::integer into v_total
  from public.certificates c
  join public.student_advisor_assignments saa on saa.student_user_id = c.student_user_id
  where saa.advisor_user_id = v_actor and saa.valid_from <= current_date
    and (saa.valid_until is null or saa.valid_until >= current_date)
    and c.status in ('submitted', 'flagged');
  select coalesce(jsonb_agg(to_jsonb(q) order by q.flagged desc, q.created_at asc), '[]'::jsonb)
  into v_rows from (
    select c.id, c.student_user_id, c.academic_cycle_id, p.display_name as student_name, s.roll_number,
      s.batch_start_year, s.batch_end_year, c.title,
      c.claimed_activity_type as activity_type, c.claimed_group::text as activity_group,
      c.activity_date, c.status::text as status, c.object_path,
      c.extracted_fields, c.extraction_confidence, c.flag_reasons,
      (c.status = 'flagged') as flagged, c.created_at,
      (select rd.reason from public.review_decisions rd where rd.certificate_id = c.id
        order by rd.created_at desc limit 1) as latest_review_reason
    from public.certificates c
    join public.student_advisor_assignments saa on saa.student_user_id = c.student_user_id
    join public.students s on s.user_id = c.student_user_id
    join public.profiles p on p.id = c.student_user_id and p.status = 'active'
    where saa.advisor_user_id = v_actor and saa.valid_from <= current_date
      and (saa.valid_until is null or saa.valid_until >= current_date)
      and c.status in ('submitted', 'flagged')
    order by (c.status = 'flagged') desc, c.created_at asc
    limit v_limit offset v_offset
  ) q;
  return jsonb_build_object('total_count', v_total, 'limit', v_limit,
    'offset', v_offset, 'rows', v_rows);
end;
$$;

revoke all on function public.student_points_summary() from public, anon;
revoke all on function public.advisor_student_roster(integer, integer) from public, anon;
revoke all on function public.advisor_student_detail(uuid) from public, anon;
revoke all on function public.advisor_review_queue(integer, integer) from public, anon;
grant execute on function public.student_points_summary() to authenticated;
grant execute on function public.advisor_student_roster(integer, integer) to authenticated;
grant execute on function public.advisor_student_detail(uuid) to authenticated;
grant execute on function public.advisor_review_queue(integer, integer) to authenticated;
