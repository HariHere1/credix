-- Keep older installed clients cohort-safe: infer the cohort from cycle years.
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
begin
  return public.admin_set_cohort_academic_cycle(
    p_cycle_id,p_name,p_starts_on,p_ends_on,
    extract(year from p_starts_on)::smallint,extract(year from p_ends_on)::smallint,p_is_active,
    p_regular_total_cap,p_regular_group_cap,p_lateral_total_cap,p_lateral_group_cap);
end; $$;

revoke all on function public.admin_set_academic_cycle(uuid,text,date,date,boolean,integer,integer,integer,integer) from public,anon;
grant execute on function public.admin_set_academic_cycle(uuid,text,date,date,boolean,integer,integer,integer,integer) to authenticated;
