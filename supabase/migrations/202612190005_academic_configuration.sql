-- Admin-managed academic cycles and activity rules. Auditors can read the
-- configuration but all writes are manager-only and audited.

create or replace function public.admin_academic_cycles()
returns jsonb language plpgsql security definer set search_path = '' as $$
declare v_rows jsonb;
begin
  if not exists (select 1 from public.profiles p join public.admin_memberships am on am.user_id = p.id
      where p.id = auth.uid() and p.role = 'admin' and p.status = 'active') then
    raise exception 'ACTIVE_ADMIN_REQUIRED' using errcode = '42501';
  end if;
  select coalesce(jsonb_agg(to_jsonb(ac) order by ac.starts_on desc), '[]'::jsonb)
  into v_rows from public.academic_cycles ac;
  return jsonb_build_object('rows', v_rows);
end;
$$;

create or replace function public.admin_set_academic_cycle(
  p_cycle_id uuid,
  p_name text,
  p_starts_on date,
  p_ends_on date,
  p_is_active boolean,
  p_regular_total_cap integer default 120,
  p_regular_group_cap integer default 40,
  p_lateral_total_cap integer default 90,
  p_lateral_group_cap integer default 30
)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  v_actor uuid := (select auth.uid());
  v_cycle public.academic_cycles%rowtype;
  v_old jsonb := '{}'::jsonb;
begin
  if not exists (select 1 from public.profiles p join public.admin_memberships am on am.user_id = p.id
      where p.id = v_actor and p.role = 'admin' and p.status = 'active'
        and am.role in ('super_admin', 'department_admin')) then
    raise exception 'ACADEMIC_CONFIGURATION_FORBIDDEN' using errcode = '42501';
  end if;
  if nullif(trim(coalesce(p_name, '')), '') is null or p_starts_on is null or p_ends_on is null
     or p_ends_on < p_starts_on or p_regular_total_cap <= 0 or p_regular_group_cap <= 0
     or p_lateral_total_cap <= 0 or p_lateral_group_cap <= 0
     or p_regular_total_cap > p_regular_group_cap * 3
     or p_lateral_total_cap > p_lateral_group_cap * 3 then
    raise exception 'INVALID_ACADEMIC_CYCLE' using errcode = '22023';
  end if;

  if p_cycle_id is not null then
    select ac.* into v_cycle from public.academic_cycles ac where ac.id = p_cycle_id for update;
    if not found then raise exception 'ACADEMIC_CYCLE_NOT_FOUND' using errcode = 'P0002'; end if;
    v_old := jsonb_build_object('name', v_cycle.name, 'starts_on', v_cycle.starts_on,
      'ends_on', v_cycle.ends_on, 'is_active', v_cycle.is_active,
      'regular_total_cap', v_cycle.regular_total_cap, 'regular_group_cap', v_cycle.regular_group_cap,
      'lateral_total_cap', v_cycle.lateral_total_cap, 'lateral_group_cap', v_cycle.lateral_group_cap);
  end if;
  if p_is_active then update public.academic_cycles set is_active = false where is_active; end if;

  if p_cycle_id is null then
    insert into public.academic_cycles(name, starts_on, ends_on, is_active,
      regular_total_cap, regular_group_cap, lateral_total_cap, lateral_group_cap)
    values (trim(p_name), p_starts_on, p_ends_on, p_is_active,
      p_regular_total_cap, p_regular_group_cap, p_lateral_total_cap, p_lateral_group_cap)
    returning * into v_cycle;
  else
    update public.academic_cycles set name = trim(p_name), starts_on = p_starts_on,
      ends_on = p_ends_on, is_active = p_is_active,
      regular_total_cap = p_regular_total_cap, regular_group_cap = p_regular_group_cap,
      lateral_total_cap = p_lateral_total_cap, lateral_group_cap = p_lateral_group_cap
    where id = p_cycle_id returning * into v_cycle;
  end if;

  insert into public.audit_events(actor_user_id, action, target_table, target_id, reason, old_values, new_values)
  values (v_actor, 'academic_cycle.saved', 'academic_cycles', v_cycle.id,
    'Academic cycle configuration updated by an authorized administrator.', v_old,
    jsonb_build_object('name', v_cycle.name, 'starts_on', v_cycle.starts_on,
      'ends_on', v_cycle.ends_on, 'is_active', v_cycle.is_active,
      'regular_total_cap', v_cycle.regular_total_cap, 'regular_group_cap', v_cycle.regular_group_cap,
      'lateral_total_cap', v_cycle.lateral_total_cap, 'lateral_group_cap', v_cycle.lateral_group_cap));
  return to_jsonb(v_cycle);
end;
$$;

create or replace function public.admin_save_activity_rule(
  p_rule_id uuid,
  p_cycle_id uuid,
  p_code text,
  p_name text,
  p_activity_group public.activity_group,
  p_points integer,
  p_is_active boolean default true
)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  v_actor uuid := (select auth.uid());
  v_rule public.activity_rules%rowtype;
  v_cycle public.academic_cycles%rowtype;
  v_old jsonb := '{}'::jsonb;
begin
  if not exists (select 1 from public.profiles p join public.admin_memberships am on am.user_id = p.id
      where p.id = v_actor and p.role = 'admin' and p.status = 'active'
        and am.role in ('super_admin', 'department_admin')) then
    raise exception 'ACTIVITY_RULE_CONFIGURATION_FORBIDDEN' using errcode = '42501';
  end if;
  if nullif(trim(coalesce(p_code, '')), '') is null
     or nullif(trim(coalesce(p_name, '')), '') is null
     or p_activity_group is null or p_points <= 0 then
    raise exception 'INVALID_ACTIVITY_RULE' using errcode = '22023';
  end if;
  select ac.* into v_cycle from public.academic_cycles ac where ac.id = p_cycle_id for share;
  if not found then raise exception 'ACADEMIC_CYCLE_NOT_FOUND' using errcode = 'P0002'; end if;
  if p_points > v_cycle.regular_group_cap then
    raise exception 'RULE_POINTS_EXCEED_REGULAR_GROUP_CAP' using errcode = '22023';
  end if;
  if p_rule_id is not null then
    select ar.* into v_rule from public.activity_rules ar where ar.id = p_rule_id for update;
    if not found then raise exception 'ACTIVITY_RULE_NOT_FOUND' using errcode = 'P0002'; end if;
    v_old := jsonb_build_object('code', v_rule.code, 'name', v_rule.name,
      'group', v_rule.activity_group, 'points', v_rule.points, 'is_active', v_rule.is_active);
    update public.activity_rules set academic_cycle_id = p_cycle_id, code = trim(p_code),
      name = trim(p_name), activity_group = p_activity_group, points = p_points,
      is_active = p_is_active where id = p_rule_id returning * into v_rule;
  else
    insert into public.activity_rules(academic_cycle_id, code, name, activity_group, points, is_active)
    values (p_cycle_id, trim(p_code), trim(p_name), p_activity_group, p_points, p_is_active)
    returning * into v_rule;
  end if;
  insert into public.audit_events(actor_user_id, action, target_table, target_id, reason, old_values, new_values)
  values (v_actor, 'activity_rule.saved', 'activity_rules', v_rule.id,
    'Activity rule configuration updated by an authorized administrator.', v_old,
    jsonb_build_object('code', v_rule.code, 'name', v_rule.name,
      'group', v_rule.activity_group, 'points', v_rule.points, 'is_active', v_rule.is_active));
  return to_jsonb(v_rule);
end;
$$;

revoke all on function public.admin_academic_cycles() from public, anon;
revoke all on function public.admin_set_academic_cycle(uuid, text, date, date, boolean, integer, integer, integer, integer)
  from public, anon;
revoke all on function public.admin_save_activity_rule(uuid, uuid, text, text, public.activity_group, integer, boolean)
  from public, anon;
grant execute on function public.admin_academic_cycles() to authenticated;
grant execute on function public.admin_set_academic_cycle(uuid, text, date, date, boolean, integer, integer, integer, integer)
  to authenticated;
grant execute on function public.admin_save_activity_rule(uuid, uuid, text, text, public.activity_group, integer, boolean)
  to authenticated;
