create or replace function public.admin_dashboard_summary()
returns jsonb language plpgsql security definer set search_path = '' as $$
declare v_rows jsonb;
begin
  if not exists(select 1 from public.profiles p join public.admin_memberships am on am.user_id=p.id
    where p.id=auth.uid() and p.role='admin' and p.status='active') then
    raise exception 'ACTIVE_ADMIN_REQUIRED' using errcode='42501'; end if;
  select coalesce(jsonb_agg(to_jsonb(x) order by x.department_name),'[]'::jsonb) into v_rows from (
    select d.id as department_id,d.name as department_name,
      (select count(*) from public.students s where s.department_id=d.id) as enrolled,
      (select coalesce(sum(pl.points),0) from public.point_ledger pl join public.students s on s.user_id=pl.student_user_id
        where s.department_id=d.id and pl.academic_cycle_id=s.academic_cycle_id) as awarded_points,
      (select count(*) from public.certificates c join public.students s on s.user_id=c.student_user_id
        where s.department_id=d.id and c.academic_cycle_id=s.academic_cycle_id) as submissions,
      (select count(*) from public.certificates c join public.students s on s.user_id=c.student_user_id
        where s.department_id=d.id and c.academic_cycle_id=s.academic_cycle_id and c.status in ('submitted','flagged')) as awaiting_review
    from public.departments d where private.can_view_department(d.id)) x;
  return jsonb_build_object('departments',v_rows);
end; $$;

create or replace function public.admin_student_directory(p_search text default null,p_limit integer default 50,p_offset integer default 0)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare v_rows jsonb; v_total integer; v_limit integer:=greatest(1,least(coalesce(p_limit,50),100));
  v_offset integer:=greatest(coalesce(p_offset,0),0); v_query text:=lower(trim(coalesce(p_search,'')));
begin
  if not exists(select 1 from public.profiles p join public.admin_memberships am on am.user_id=p.id
    where p.id=auth.uid() and p.role='admin' and p.status='active') then raise exception 'ACTIVE_ADMIN_REQUIRED' using errcode='42501'; end if;
  select count(*)::integer into v_total from public.profiles p join public.students s on s.user_id=p.id
    where private.can_view_department(s.department_id) and (v_query='' or lower(p.display_name) like '%'||v_query||'%'
      or lower(coalesce(p.email,'')) like '%'||v_query||'%' or lower(s.roll_number) like '%'||v_query||'%');
  select coalesce(jsonb_agg(to_jsonb(x) order by x.display_name),'[]'::jsonb) into v_rows from (
    select p.id as student_user_id,p.display_name,p.email,p.status::text as status,s.roll_number,s.entry_type::text as entry_type,
      s.batch_start_year,s.batch_end_year,d.name as department,coalesce(sum(pl.points),0)::integer as points,
      case when s.entry_type='lateral' then ac.lateral_total_cap else ac.regular_total_cap end as total_cap,
      ac.name as academic_cycle_name
    from public.profiles p join public.students s on s.user_id=p.id join public.departments d on d.id=s.department_id
    left join public.academic_cycles ac on ac.id=s.academic_cycle_id and ac.is_active
    left join public.point_ledger pl on pl.student_user_id=p.id and pl.academic_cycle_id=ac.id
    where private.can_view_department(s.department_id) and (v_query='' or lower(p.display_name) like '%'||v_query||'%'
      or lower(coalesce(p.email,'')) like '%'||v_query||'%' or lower(s.roll_number) like '%'||v_query||'%')
    group by p.id,p.display_name,p.email,p.status,s.roll_number,s.entry_type,s.batch_start_year,s.batch_end_year,d.name,
      ac.id,ac.name,ac.regular_total_cap,ac.lateral_total_cap order by p.display_name limit v_limit offset v_offset) x;
  return jsonb_build_object('total_count',v_total,'limit',v_limit,'offset',v_offset,'rows',v_rows);
end; $$;

create or replace function public.admin_roster_directory(p_search text default null,p_limit integer default 100,p_offset integer default 0)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare v_rows jsonb; v_total integer; v_limit integer:=greatest(1,least(coalesce(p_limit,100),200));
  v_offset integer:=greatest(coalesce(p_offset,0),0); v_query text:=lower(trim(coalesce(p_search,'')));
begin
  if not exists(select 1 from public.profiles p join public.admin_memberships am on am.user_id=p.id
    where p.id=auth.uid() and p.role='admin' and p.status='active') then raise exception 'ACTIVE_ADMIN_REQUIRED' using errcode='42501'; end if;
  select count(*)::integer into v_total from public.profiles p left join public.students s on s.user_id=p.id
    left join public.advisors a on a.user_id=p.id left join public.admin_memberships ta on ta.user_id=p.id
    where p.status='active' and p.role in ('student','advisor','admin') and (v_query='' or lower(p.display_name) like '%'||v_query||'%'
      or lower(coalesce(p.email,'')) like '%'||v_query||'%' or lower(coalesce(s.roll_number,a.employee_code,'')) like '%'||v_query||'%')
      and ((p.role='student' and private.can_view_department(s.department_id)) or (p.role='advisor' and private.can_view_department(a.department_id))
      or (p.role='admin' and private.can_view_department(ta.department_id)));
  select coalesce(jsonb_agg(to_jsonb(r) order by r.display_name),'[]'::jsonb) into v_rows from (
    select p.id as user_id,p.display_name,p.email,p.role::text as account_role,p.status::text as status,
      coalesce(sd.name,ad.name,td.name) as department,coalesce(s.roll_number,a.employee_code) as institutional_id,
      s.batch_start_year,s.batch_end_year,s.entry_type::text as entry_type,ta.role::text as admin_role,
      coalesce((select sum(pl.points)::integer from public.point_ledger pl where pl.student_user_id=p.id
        and pl.academic_cycle_id=s.academic_cycle_id),0) as points,
      case when s.entry_type='lateral' then ac.lateral_total_cap else ac.regular_total_cap end as total_cap,
      ac.name as academic_cycle_name
    from public.profiles p left join public.students s on s.user_id=p.id
    left join public.academic_cycles ac on ac.id=s.academic_cycle_id and ac.is_active
    left join public.departments sd on sd.id=s.department_id left join public.advisors a on a.user_id=p.id
    left join public.departments ad on ad.id=a.department_id left join public.admin_memberships ta on ta.user_id=p.id
    left join public.departments td on td.id=ta.department_id
    where p.status='active' and p.role in ('student','advisor','admin') and (v_query='' or lower(p.display_name) like '%'||v_query||'%'
      or lower(coalesce(p.email,'')) like '%'||v_query||'%' or lower(coalesce(s.roll_number,a.employee_code,'')) like '%'||v_query||'%')
      and ((p.role='student' and private.can_view_department(s.department_id)) or (p.role='advisor' and private.can_view_department(a.department_id))
      or (p.role='admin' and private.can_view_department(ta.department_id))) order by p.display_name limit v_limit offset v_offset) r;
  return jsonb_build_object('total_count',v_total,'limit',v_limit,'offset',v_offset,'rows',v_rows);
end; $$;

revoke all on function public.admin_dashboard_summary() from public,anon;
revoke all on function public.admin_student_directory(text,integer,integer) from public,anon;
revoke all on function public.admin_roster_directory(text,integer,integer) from public,anon;
grant execute on function public.admin_dashboard_summary() to authenticated;
grant execute on function public.admin_student_directory(text,integer,integer) to authenticated;
grant execute on function public.admin_roster_directory(text,integer,integer) to authenticated;
