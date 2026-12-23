-- Allow each student cohort to use its own active academic cycle and rules.
alter table public.academic_cycles
  add column if not exists batch_start_year smallint,
  add column if not exists batch_end_year smallint;

update public.academic_cycles
set batch_start_year = extract(year from starts_on)::smallint,
    batch_end_year = extract(year from ends_on)::smallint
where batch_start_year is null or batch_end_year is null;

alter table public.academic_cycles
  alter column batch_start_year set not null,
  alter column batch_end_year set not null,
  add constraint academic_cycle_batch_range check (batch_end_year >= batch_start_year);

drop index if exists public.academic_cycles_one_active_idx;
create unique index academic_cycles_one_active_per_batch_idx
  on public.academic_cycles(batch_start_year, batch_end_year) where is_active;

alter table public.students
  add column if not exists academic_cycle_id uuid references public.academic_cycles(id) on delete restrict;

update public.students s
set academic_cycle_id = ac.id
from public.academic_cycles ac
where ac.is_active
  and s.batch_start_year = ac.batch_start_year
  and s.batch_end_year = ac.batch_end_year
  and s.academic_cycle_id is null;

create index if not exists students_academic_cycle_idx on public.students(academic_cycle_id);

create or replace function public.submit_certificate(
  p_object_path text, p_title text, p_activity_type text,
  p_activity_group public.activity_group, p_activity_date date
)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  v_actor uuid := (select auth.uid());
  v_cycle uuid;
  v_object storage.objects%rowtype;
  v_existing public.certificates%rowtype;
  v_created public.certificates%rowtype;
  v_size bigint;
  v_mime text;
begin
  if v_actor is null then raise exception 'AUTHENTICATION_REQUIRED' using errcode = '42501'; end if;
  if nullif(trim(coalesce(p_title, '')), '') is null or nullif(trim(coalesce(p_activity_type, '')), '') is null
     or p_activity_date is null or p_activity_group is null then
    raise exception 'CERTIFICATE_FIELDS_REQUIRED' using errcode = '22023';
  end if;
  if p_object_path is null or p_object_path !~ ('^' || v_actor::text || '/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\.(pdf|jpg|jpeg|png)$') then
    raise exception 'INVALID_CERTIFICATE_OBJECT_PATH' using errcode = '22023';
  end if;
  select s.academic_cycle_id into v_cycle from public.students s join public.profiles p on p.id=s.user_id
  where s.user_id=v_actor and p.role='student' and p.status='active';
  if not found then raise exception 'ACTIVE_STUDENT_REQUIRED' using errcode = '42501'; end if;
  if v_cycle is null then raise exception 'NO_RULE_CYCLE_FOR_STUDENT_COHORT' using errcode = '22023'; end if;
  select c.* into v_existing from public.certificates c where c.object_path=p_object_path for update;
  if found then
    if v_existing.student_user_id=v_actor and v_existing.title=trim(p_title)
       and v_existing.claimed_activity_type=trim(p_activity_type) and v_existing.claimed_group=p_activity_group
       and v_existing.activity_date=p_activity_date then
      return jsonb_build_object('id',v_existing.id,'status',v_existing.status,'created_at',v_existing.created_at,'idempotent_retry',true);
    end if;
    raise exception 'IDEMPOTENCY_KEY_REUSED' using errcode = '23505';
  end if;
  select so.* into v_object from storage.objects so where so.bucket_id='certificates' and so.name=p_object_path;
  if not found or v_object.owner_id is distinct from v_actor::text then raise exception 'OWNED_CERTIFICATE_FILE_REQUIRED' using errcode = '42501'; end if;
  v_mime:=lower(coalesce(v_object.metadata->>'mimetype',''));
  if coalesce(v_object.metadata->>'size','') !~ '^[0-9]+$' then raise exception 'CERTIFICATE_FILE_METADATA_INVALID' using errcode = '22023'; end if;
  v_size:=(v_object.metadata->>'size')::bigint;
  if v_size<1 or v_size>15728640 or v_mime not in ('application/pdf','image/jpeg','image/png') then
    raise exception 'CERTIFICATE_FILE_TYPE_OR_SIZE_NOT_ALLOWED' using errcode = '22023';
  end if;
  if not exists(select 1 from public.academic_cycles ac where ac.id=v_cycle and ac.is_active and p_activity_date between ac.starts_on and ac.ends_on) then
    raise exception 'NO_ACTIVE_CYCLE_FOR_ACTIVITY_DATE' using errcode = '22023';
  end if;
  insert into public.certificates(student_user_id,academic_cycle_id,title,claimed_activity_type,claimed_group,activity_date,object_path,status)
  values(v_actor,v_cycle,trim(p_title),trim(p_activity_type),p_activity_group,p_activity_date,p_object_path,'submitted') returning * into v_created;
  return jsonb_build_object('id',v_created.id,'status',v_created.status,'created_at',v_created.created_at,'idempotent_retry',false);
end; $$;

revoke all on function public.submit_certificate(text,text,text,public.activity_group,date) from public, anon;
grant execute on function public.submit_certificate(text,text,text,public.activity_group,date) to authenticated;

-- Preserve cohort assignment when an administrator edits a cycle. Activating a
-- cycle only replaces the active cycle for the same cohort.
create or replace function public.admin_set_cohort_academic_cycle(
  p_cycle_id uuid, p_name text, p_starts_on date, p_ends_on date,
  p_batch_start_year smallint, p_batch_end_year smallint, p_is_active boolean,
  p_regular_total_cap integer default 120, p_regular_group_cap integer default 40,
  p_lateral_total_cap integer default 90, p_lateral_group_cap integer default 30
)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare v_actor uuid := (select auth.uid()); v_cycle public.academic_cycles%rowtype; v_old jsonb := '{}'::jsonb;
begin
  if not exists(select 1 from public.profiles p join public.admin_memberships am on am.user_id=p.id
    where p.id=v_actor and p.role='admin' and p.status='active' and am.role in ('super_admin','department_admin')) then
    raise exception 'ACADEMIC_CONFIGURATION_FORBIDDEN' using errcode='42501'; end if;
  if nullif(trim(coalesce(p_name,'')),'') is null or p_starts_on is null or p_ends_on<p_starts_on
    or p_batch_start_year is null or p_batch_end_year<p_batch_start_year
    or p_regular_total_cap<=0 or p_regular_group_cap<=0 or p_lateral_total_cap<=0 or p_lateral_group_cap<=0
    or p_regular_total_cap>p_regular_group_cap*3 or p_lateral_total_cap>p_lateral_group_cap*3 then
    raise exception 'INVALID_ACADEMIC_CYCLE' using errcode='22023'; end if;
  if p_cycle_id is null then
    insert into public.academic_cycles(name,starts_on,ends_on,batch_start_year,batch_end_year,is_active,
      regular_total_cap,regular_group_cap,lateral_total_cap,lateral_group_cap)
    values(trim(p_name),p_starts_on,p_ends_on,p_batch_start_year,p_batch_end_year,p_is_active,
      p_regular_total_cap,p_regular_group_cap,p_lateral_total_cap,p_lateral_group_cap) returning * into v_cycle;
  else
    select * into v_cycle from public.academic_cycles where id=p_cycle_id for update;
    if not found then raise exception 'ACADEMIC_CYCLE_NOT_FOUND' using errcode='P0002'; end if;
    v_old:=to_jsonb(v_cycle);
    update public.academic_cycles set name=trim(p_name),starts_on=p_starts_on,ends_on=p_ends_on,
      batch_start_year=p_batch_start_year,batch_end_year=p_batch_end_year,is_active=p_is_active,
      regular_total_cap=p_regular_total_cap,regular_group_cap=p_regular_group_cap,
      lateral_total_cap=p_lateral_total_cap,lateral_group_cap=p_lateral_group_cap
    where id=p_cycle_id returning * into v_cycle;
  end if;
  update public.students set academic_cycle_id=v_cycle.id
    where batch_start_year=v_cycle.batch_start_year and batch_end_year=v_cycle.batch_end_year;
  insert into public.audit_events(actor_user_id,action,target_table,target_id,reason,old_values,new_values)
    values(v_actor,'academic_cycle.saved','academic_cycles',v_cycle.id,
      'Cohort-specific academic cycle configuration updated.',v_old,to_jsonb(v_cycle));
  return to_jsonb(v_cycle);
end; $$;

revoke all on function public.admin_set_cohort_academic_cycle(uuid,text,date,date,smallint,smallint,boolean,integer,integer,integer,integer) from public, anon;
grant execute on function public.admin_set_cohort_academic_cycle(uuid,text,date,date,smallint,smallint,boolean,integer,integer,integer,integer) to authenticated;
