-- CREDIX backend foundation.
-- Roles and account activation are assigned by trusted provisioning only.

create schema if not exists private;
revoke all on schema private from public, anon, authenticated;
grant usage on schema private to authenticated;

create type public.account_role as enum (
  'pending',
  'student',
  'advisor',
  'admin'
);

create type public.account_status as enum (
  'pending',
  'active',
  'suspended'
);

create type public.admin_role as enum (
  'super_admin',
  'department_admin',
  'auditor'
);

create type public.student_entry_type as enum (
  'regular',
  'lateral'
);

create type public.activity_group as enum (
  'group_i',
  'group_ii',
  'group_iii'
);

create type public.certificate_status as enum (
  'submitted',
  'processing',
  'flagged',
  'auto_approved',
  'approved',
  'rejected',
  'needs_resubmission',
  'revoked'
);

create type public.review_action as enum (
  'approved',
  'corrected',
  'rejected',
  'reopened',
  'revoked'
);

create type public.point_entry_type as enum (
  'award',
  'adjustment',
  'reversal'
);

create table public.departments (
  id uuid primary key default gen_random_uuid(),
  code text not null unique check (length(trim(code)) > 0),
  name text not null check (length(trim(name)) > 0),
  created_at timestamptz not null default now()
);

create table public.profiles (
  id uuid primary key references auth.users (id) on delete restrict,
  email text,
  display_name text not null check (length(trim(display_name)) > 0),
  role public.account_role not null default 'pending',
  status public.account_status not null default 'pending',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.students (
  user_id uuid primary key references public.profiles (id) on delete restrict,
  roll_number text not null unique check (length(trim(roll_number)) > 0),
  department_id uuid not null references public.departments (id) on delete restrict,
  batch_start_year smallint not null check (batch_start_year between 2000 and 2200),
  batch_end_year smallint not null check (batch_end_year between batch_start_year and 2205),
  entry_type public.student_entry_type not null default 'regular',
  created_at timestamptz not null default now()
);

create table public.advisors (
  user_id uuid primary key references public.profiles (id) on delete restrict,
  department_id uuid not null references public.departments (id) on delete restrict,
  employee_code text unique,
  created_at timestamptz not null default now()
);

create table public.admin_memberships (
  user_id uuid primary key references public.profiles (id) on delete restrict,
  role public.admin_role not null,
  department_id uuid references public.departments (id) on delete restrict,
  created_at timestamptz not null default now(),
  constraint admin_department_scope check (
    (role = 'super_admin' and department_id is null)
    or (role = 'department_admin' and department_id is not null)
    or role = 'auditor'
  )
);

create table public.academic_cycles (
  id uuid primary key default gen_random_uuid(),
  name text not null unique check (length(trim(name)) > 0),
  starts_on date not null,
  ends_on date not null,
  regular_total_cap integer not null default 120 check (regular_total_cap > 0),
  regular_group_cap integer not null default 40 check (regular_group_cap > 0),
  lateral_total_cap integer not null default 90 check (lateral_total_cap > 0),
  lateral_group_cap integer not null default 30 check (lateral_group_cap > 0),
  is_active boolean not null default false,
  created_at timestamptz not null default now(),
  constraint academic_cycle_date_range check (ends_on >= starts_on),
  constraint academic_cycle_regular_cap check (
    regular_total_cap <= regular_group_cap * 3
  ),
  constraint academic_cycle_lateral_cap check (
    lateral_total_cap <= lateral_group_cap * 3
  )
);

create unique index academic_cycles_one_active_idx
  on public.academic_cycles (is_active)
  where is_active;

create table public.activity_rules (
  id uuid primary key default gen_random_uuid(),
  academic_cycle_id uuid not null references public.academic_cycles (id) on delete restrict,
  code text not null check (length(trim(code)) > 0),
  name text not null check (length(trim(name)) > 0),
  activity_group public.activity_group not null,
  points integer not null check (points > 0),
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  unique (academic_cycle_id, code)
);

create table public.student_advisor_assignments (
  id uuid primary key default gen_random_uuid(),
  student_user_id uuid not null references public.students (user_id) on delete restrict,
  advisor_user_id uuid not null references public.advisors (user_id) on delete restrict,
  assigned_by uuid references public.profiles (id) on delete set null,
  valid_from date not null default current_date,
  valid_until date,
  created_at timestamptz not null default now(),
  constraint assignment_date_range check (
    valid_until is null or valid_until >= valid_from
  )
);

create unique index student_advisor_one_current_idx
  on public.student_advisor_assignments (student_user_id)
  where valid_until is null;

create index student_advisor_advisor_current_idx
  on public.student_advisor_assignments (advisor_user_id, student_user_id)
  where valid_until is null;

create table public.certificates (
  id uuid primary key default gen_random_uuid(),
  student_user_id uuid not null references public.students (user_id) on delete restrict,
  academic_cycle_id uuid not null references public.academic_cycles (id) on delete restrict,
  title text not null check (length(trim(title)) > 0),
  claimed_activity_type text not null check (length(trim(claimed_activity_type)) > 0),
  claimed_group public.activity_group not null,
  activity_date date not null,
  object_path text not null unique check (length(trim(object_path)) > 0),
  approved_activity_rule_id uuid references public.activity_rules (id) on delete restrict,
  status public.certificate_status not null default 'submitted',
  extracted_fields jsonb,
  extraction_confidence numeric(5, 4)
    check (extraction_confidence between 0 and 1),
  flag_reasons text[] not null default '{}',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index certificates_student_cycle_created_idx
  on public.certificates (student_user_id, academic_cycle_id, created_at desc);

create index certificates_cycle_status_created_idx
  on public.certificates (academic_cycle_id, status, created_at desc);

create table public.review_decisions (
  id uuid primary key default gen_random_uuid(),
  certificate_id uuid not null references public.certificates (id) on delete restrict,
  reviewer_user_id uuid not null references public.profiles (id) on delete restrict,
  action public.review_action not null,
  reason text not null check (length(trim(reason)) > 0),
  old_values jsonb not null default '{}'::jsonb,
  new_values jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create index review_decisions_certificate_created_idx
  on public.review_decisions (certificate_id, created_at desc);

create table public.point_ledger (
  id uuid primary key default gen_random_uuid(),
  student_user_id uuid not null references public.students (user_id) on delete restrict,
  academic_cycle_id uuid not null references public.academic_cycles (id) on delete restrict,
  certificate_id uuid not null references public.certificates (id) on delete restrict,
  activity_group public.activity_group not null,
  entry_type public.point_entry_type not null,
  points integer not null check (points <> 0),
  reason text not null check (length(trim(reason)) > 0),
  created_by uuid references public.profiles (id) on delete set null,
  created_at timestamptz not null default now()
);

create unique index point_ledger_one_award_per_certificate_idx
  on public.point_ledger (certificate_id)
  where entry_type = 'award';

create index point_ledger_student_cycle_group_idx
  on public.point_ledger (student_user_id, academic_cycle_id, activity_group);

create table public.audit_events (
  id uuid primary key default gen_random_uuid(),
  actor_user_id uuid references public.profiles (id) on delete set null,
  action text not null check (length(trim(action)) > 0),
  target_table text not null check (length(trim(target_table)) > 0),
  target_id uuid,
  reason text not null check (length(trim(reason)) > 0),
  old_values jsonb not null default '{}'::jsonb,
  new_values jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create index audit_events_created_idx on public.audit_events (created_at desc);
create index audit_events_actor_created_idx
  on public.audit_events (actor_user_id, created_at desc);

-- Auth-created profiles remain pending and receive no application role.
-- Profile metadata is display-only; it never determines authorization.
create or replace function private.handle_new_auth_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, email, display_name)
  values (
    new.id,
    new.email,
    coalesce(
      nullif(trim(new.raw_user_meta_data ->> 'full_name'), ''),
      nullif(split_part(coalesce(new.email, ''), '@', 1), ''),
      'New user'
    )
  );
  return new;
end;
$$;

revoke all on function private.handle_new_auth_user() from public, anon, authenticated;

create or replace function private.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

revoke all on function private.set_updated_at() from public, anon, authenticated;

create trigger profiles_set_updated_at
  before update on public.profiles
  for each row execute function private.set_updated_at();

create trigger certificates_set_updated_at
  before update on public.certificates
  for each row execute function private.set_updated_at();

create trigger on_auth_user_created_profile
  after insert on auth.users
  for each row execute function private.handle_new_auth_user();

create or replace function private.can_view_department(p_department_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.profiles p
    join public.admin_memberships am on am.user_id = p.id
    where p.id = (select auth.uid())
      and p.role = 'admin'
      and p.status = 'active'
      and (
        am.role = 'super_admin'
        or am.department_id = p_department_id
        or (am.role = 'auditor' and am.department_id is null)
      )
  );
$$;

create or replace function private.can_manage_department(p_department_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.profiles p
    join public.admin_memberships am on am.user_id = p.id
    where p.id = (select auth.uid())
      and p.role = 'admin'
      and p.status = 'active'
      and (
        am.role = 'super_admin'
        or (am.role = 'department_admin' and am.department_id = p_department_id)
      )
  );
$$;

create or replace function private.is_current_advisor_for(p_student_user_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.profiles p
    join public.student_advisor_assignments saa
      on saa.advisor_user_id = p.id
    where p.id = (select auth.uid())
      and p.role = 'advisor'
      and p.status = 'active'
      and saa.student_user_id = p_student_user_id
      and saa.valid_from <= current_date
      and (saa.valid_until is null or saa.valid_until >= current_date)
  );
$$;

create or replace function private.can_access_student(p_student_user_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select
    (
      p_student_user_id = (select auth.uid())
      and exists (
        select 1
        from public.profiles p
        where p.id = (select auth.uid())
          and p.role = 'student'
          and p.status = 'active'
      )
    )
    or private.is_current_advisor_for(p_student_user_id)
    or exists (
      select 1
      from public.students s
      where s.user_id = p_student_user_id
        and private.can_view_department(s.department_id)
    );
$$;

create or replace function private.can_view_profile(p_profile_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select
    p_profile_id = (select auth.uid())
    or private.can_access_student(p_profile_id)
    or exists (
      select 1
      from public.student_advisor_assignments saa
      join public.profiles viewer on viewer.id = (select auth.uid())
      where saa.student_user_id = viewer.id
        and saa.advisor_user_id = p_profile_id
        and viewer.role = 'student'
        and viewer.status = 'active'
        and saa.valid_from <= current_date
        and (saa.valid_until is null or saa.valid_until >= current_date)
    )
    or exists (
      select 1 from public.advisors a
      where a.user_id = p_profile_id
        and private.can_view_department(a.department_id)
    )
    or exists (
      select 1 from public.admin_memberships am
      where am.user_id = p_profile_id
        and private.can_view_department(am.department_id)
    );
$$;

-- This function is intentionally kept in the unexposed private schema.
-- The public RPC below is an invoker-only wrapper; all writes and permission
-- checks happen here in one database transaction.
create or replace function private.review_certificate(
  p_certificate_id uuid,
  p_action public.review_action,
  p_reason text,
  p_activity_rule_id uuid default null,
  p_points integer default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_actor_id uuid := (select auth.uid());
  v_actor_role public.account_role;
  v_certificate public.certificates%rowtype;
  v_department_id uuid;
  v_entry_type public.student_entry_type;
  v_assignment_id uuid;
  v_rule_group public.activity_group;
  v_rule_points integer;
  v_awarded_points integer;
  v_group_cap integer;
  v_total_cap integer;
  v_group_total integer;
  v_student_total integer;
  v_new_status public.certificate_status;
begin
  if v_actor_id is null then
    raise exception 'AUTHENTICATION_REQUIRED' using errcode = '42501';
  end if;

  if p_action is null or p_action not in ('approved', 'corrected', 'rejected') then
    raise exception 'UNSUPPORTED_REVIEW_ACTION' using errcode = '22023';
  end if;

  if p_reason is null or length(trim(p_reason)) = 0 then
    raise exception 'REVIEW_REASON_REQUIRED' using errcode = '22023';
  end if;

  select p.role into v_actor_role
  from public.profiles p
  where p.id = v_actor_id and p.status = 'active';

  if not found then
    raise exception 'ACTIVE_ACCOUNT_REQUIRED' using errcode = '42501';
  end if;

  select c.* into v_certificate
  from public.certificates c
  where c.id = p_certificate_id
  for update;

  if not found then
    raise exception 'CERTIFICATE_NOT_FOUND' using errcode = 'P0002';
  end if;

  if v_certificate.status not in ('submitted', 'flagged', 'needs_resubmission') then
    raise exception 'CERTIFICATE_NOT_REVIEWABLE' using errcode = '22023';
  end if;

  -- Serialize approvals for one student so simultaneous reviews cannot exceed
  -- the academic-cycle point limits.
  select s.department_id, s.entry_type
  into v_department_id, v_entry_type
  from public.students s
  where s.user_id = v_certificate.student_user_id
  for update;

  if not found then
    raise exception 'STUDENT_NOT_FOUND' using errcode = 'P0002';
  end if;

  if v_actor_role = 'advisor' then
    select saa.id into v_assignment_id
    from public.student_advisor_assignments saa
    where saa.student_user_id = v_certificate.student_user_id
      and saa.advisor_user_id = v_actor_id
      and saa.valid_from <= current_date
      and (saa.valid_until is null or saa.valid_until >= current_date)
    for share;

    if not found then
      raise exception 'ADVISOR_NOT_ASSIGNED_TO_STUDENT' using errcode = '42501';
    end if;
  elsif v_actor_role = 'admin' then
    if not private.can_manage_department(v_department_id) then
      raise exception 'ADMIN_CANNOT_MANAGE_DEPARTMENT' using errcode = '42501';
    end if;
  else
    raise exception 'REVIEWER_ROLE_REQUIRED' using errcode = '42501';
  end if;

  if p_action = 'rejected' then
    if p_activity_rule_id is not null or p_points is not null then
      raise exception 'REJECTION_CANNOT_AWARD_POINTS' using errcode = '22023';
    end if;

    v_new_status := 'rejected';
    update public.certificates
    set status = v_new_status,
        approved_activity_rule_id = null
    where id = v_certificate.id;
  else
    if p_activity_rule_id is null then
      raise exception 'ACTIVITY_RULE_REQUIRED' using errcode = '22023';
    end if;

    select ar.activity_group, ar.points
    into v_rule_group, v_rule_points
    from public.activity_rules ar
    where ar.id = p_activity_rule_id
      and ar.academic_cycle_id = v_certificate.academic_cycle_id
      and ar.is_active
    for share;

    if not found then
      raise exception 'ACTIVE_ACTIVITY_RULE_REQUIRED' using errcode = '22023';
    end if;

    if p_action = 'approved' and v_rule_group <> v_certificate.claimed_group then
      raise exception 'USE_CORRECTED_ACTION_FOR_GROUP_CHANGES' using errcode = '22023';
    end if;

    v_awarded_points := coalesce(p_points, v_rule_points);

    if v_awarded_points <= 0 or v_awarded_points > v_rule_points then
      raise exception 'INVALID_AWARDED_POINTS' using errcode = '22023';
    end if;

    if p_action = 'approved' and v_awarded_points <> v_rule_points then
      raise exception 'USE_CORRECTED_ACTION_FOR_POINT_CHANGES' using errcode = '22023';
    end if;

    if exists (
      select 1 from public.point_ledger pl
      where pl.certificate_id = v_certificate.id
        and pl.entry_type = 'award'
    ) then
      raise exception 'CERTIFICATE_ALREADY_AWARDED' using errcode = '23505';
    end if;

    select
      case v_entry_type
        when 'lateral' then ac.lateral_group_cap
        else ac.regular_group_cap
      end,
      case v_entry_type
        when 'lateral' then ac.lateral_total_cap
        else ac.regular_total_cap
      end
    into v_group_cap, v_total_cap
    from public.academic_cycles ac
    where ac.id = v_certificate.academic_cycle_id
    for share;

    if not found then
      raise exception 'ACADEMIC_CYCLE_NOT_FOUND' using errcode = 'P0002';
    end if;

    select coalesce(sum(pl.points), 0)::integer
    into v_group_total
    from public.point_ledger pl
    where pl.student_user_id = v_certificate.student_user_id
      and pl.academic_cycle_id = v_certificate.academic_cycle_id
      and pl.activity_group = v_rule_group;

    select coalesce(sum(pl.points), 0)::integer
    into v_student_total
    from public.point_ledger pl
    where pl.student_user_id = v_certificate.student_user_id
      and pl.academic_cycle_id = v_certificate.academic_cycle_id;

    if v_awarded_points > v_group_cap - v_group_total
      or v_awarded_points > v_total_cap - v_student_total then
      raise exception 'POINT_CAP_EXCEEDED' using errcode = '22023';
    end if;

    v_new_status := 'approved';
    update public.certificates
    set status = v_new_status,
        approved_activity_rule_id = p_activity_rule_id
    where id = v_certificate.id;

    insert into public.point_ledger (
      student_user_id,
      academic_cycle_id,
      certificate_id,
      activity_group,
      entry_type,
      points,
      reason,
      created_by
    ) values (
      v_certificate.student_user_id,
      v_certificate.academic_cycle_id,
      v_certificate.id,
      v_rule_group,
      'award',
      v_awarded_points,
      trim(p_reason),
      v_actor_id
    );
  end if;

  insert into public.review_decisions (
    certificate_id,
    reviewer_user_id,
    action,
    reason,
    old_values,
    new_values
  ) values (
    v_certificate.id,
    v_actor_id,
    p_action,
    trim(p_reason),
    jsonb_build_object(
      'status', v_certificate.status,
      'activity_rule_id', v_certificate.approved_activity_rule_id
    ),
    jsonb_build_object(
      'status', v_new_status,
      'activity_rule_id', case when p_action = 'rejected' then null else p_activity_rule_id end,
      'activity_group', case when p_action = 'rejected' then null else v_rule_group::text end,
      'points', case when p_action = 'rejected' then null else v_awarded_points end
    )
  );

  insert into public.audit_events (
    actor_user_id,
    action,
    target_table,
    target_id,
    reason,
    old_values,
    new_values
  ) values (
    v_actor_id,
    'certificate.' || p_action::text,
    'certificates',
    v_certificate.id,
    trim(p_reason),
    jsonb_build_object('status', v_certificate.status),
    jsonb_build_object('status', v_new_status)
  );

  return jsonb_build_object(
    'certificate_id', v_certificate.id,
    'status', v_new_status,
    'activity_rule_id', case when p_action = 'rejected' then null else p_activity_rule_id end,
    'activity_group', case when p_action = 'rejected' then null else v_rule_group::text end,
    'points_awarded', case when p_action = 'rejected' then 0 else v_awarded_points end
  );
end;
$$;

create or replace function public.review_certificate(
  p_certificate_id uuid,
  p_action public.review_action,
  p_reason text,
  p_activity_rule_id uuid default null,
  p_points integer default null
)
returns jsonb
language sql
security invoker
set search_path = ''
as $$
  select private.review_certificate(
    p_certificate_id,
    p_action,
    p_reason,
    p_activity_rule_id,
    p_points
  );
$$;

revoke all on function private.can_view_department(uuid) from public, anon;
revoke all on function private.can_manage_department(uuid) from public, anon;
revoke all on function private.is_current_advisor_for(uuid) from public, anon;
revoke all on function private.can_access_student(uuid) from public, anon;
revoke all on function private.can_view_profile(uuid) from public, anon;
grant execute on function private.can_view_department(uuid) to authenticated;
grant execute on function private.can_manage_department(uuid) to authenticated;
grant execute on function private.is_current_advisor_for(uuid) to authenticated;
grant execute on function private.can_access_student(uuid) to authenticated;
grant execute on function private.can_view_profile(uuid) to authenticated;
revoke all on function private.review_certificate(uuid, public.review_action, text, uuid, integer)
  from public, anon;
grant execute on function private.review_certificate(uuid, public.review_action, text, uuid, integer)
  to authenticated;
revoke all on function public.review_certificate(uuid, public.review_action, text, uuid, integer)
  from public, anon;
grant execute on function public.review_certificate(uuid, public.review_action, text, uuid, integer)
  to authenticated;

alter table public.departments enable row level security;
alter table public.profiles enable row level security;
alter table public.students enable row level security;
alter table public.advisors enable row level security;
alter table public.admin_memberships enable row level security;
alter table public.academic_cycles enable row level security;
alter table public.activity_rules enable row level security;
alter table public.student_advisor_assignments enable row level security;
alter table public.certificates enable row level security;
alter table public.review_decisions enable row level security;
alter table public.point_ledger enable row level security;
alter table public.audit_events enable row level security;

create policy "authenticated users read departments"
  on public.departments for select to authenticated using (true);

create policy "active admins read permitted profiles"
  on public.profiles for select to authenticated using (
    private.can_view_profile(id)
  );

create policy "users read accessible students"
  on public.students for select to authenticated
  using (private.can_access_student(user_id));

create policy "advisors and admins read permitted advisors"
  on public.advisors for select to authenticated
  using (
    user_id = (select auth.uid())
    or private.can_view_department(department_id)
  );

create policy "admins read permitted admin memberships"
  on public.admin_memberships for select to authenticated
  using (
    user_id = (select auth.uid())
    or private.can_view_department(department_id)
  );

create policy "authenticated users read academic cycles"
  on public.academic_cycles for select to authenticated using (true);

create policy "authenticated users read activity rules"
  on public.activity_rules for select to authenticated using (true);

create policy "users read accessible advisor assignments"
  on public.student_advisor_assignments for select to authenticated
  using (private.can_access_student(student_user_id));

create policy "students submit their own certificates"
  on public.certificates for insert to authenticated
  with check (
    student_user_id = (select auth.uid())
    and status = 'submitted'
    and extracted_fields is null
    and extraction_confidence is null
    and cardinality(flag_reasons) = 0
    and split_part(object_path, '/', 1) = (select auth.uid())::text
    and exists (
      select 1 from public.profiles p
      where p.id = (select auth.uid())
        and p.role = 'student'
        and p.status = 'active'
    )
    and exists (
      select 1 from public.academic_cycles ac
      where ac.id = certificates.academic_cycle_id
        and ac.is_active
        and certificates.activity_date between ac.starts_on and ac.ends_on
    )
  );

create policy "users read certificates they are allowed to access"
  on public.certificates for select to authenticated
  using (private.can_access_student(student_user_id));

create policy "users read decisions for accessible certificates"
  on public.review_decisions for select to authenticated
  using (
    exists (
      select 1 from public.certificates c
      where c.id = review_decisions.certificate_id
        and private.can_access_student(c.student_user_id)
    )
  );

create policy "users read accessible point history"
  on public.point_ledger for select to authenticated
  using (private.can_access_student(student_user_id));

create policy "admins read audit events"
  on public.audit_events for select to authenticated
  using (
    exists (
      select 1 from public.profiles p
      where p.id = (select auth.uid())
        and p.role = 'admin'
        and p.status = 'active'
    )
  );

-- Start with explicit least-privilege grants. Workflow writes will be added
-- through reviewed RPCs in a later migration, not direct client updates.
revoke all on table
  public.departments,
  public.profiles,
  public.students,
  public.advisors,
  public.admin_memberships,
  public.academic_cycles,
  public.activity_rules,
  public.student_advisor_assignments,
  public.certificates,
  public.review_decisions,
  public.point_ledger,
  public.audit_events
from anon, authenticated;

grant select on table
  public.departments,
  public.profiles,
  public.students,
  public.advisors,
  public.admin_memberships,
  public.academic_cycles,
  public.activity_rules,
  public.student_advisor_assignments,
  public.certificates,
  public.review_decisions,
  public.point_ledger,
  public.audit_events
to authenticated;

grant insert (
  student_user_id,
  academic_cycle_id,
  title,
  claimed_activity_type,
  claimed_group,
  activity_date,
  object_path
) on public.certificates to authenticated;

-- Certificate files are private and namespaced by the authenticated student UUID.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'certificates',
  'certificates',
  false,
  15728640,
  array['application/pdf', 'image/jpeg', 'image/png']
)
on conflict (id) do update set
  public = excluded.public,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

create policy "students upload files to their own certificate folder"
  on storage.objects for insert to authenticated
  with check (
    bucket_id = 'certificates'
    and split_part(name, '/', 1) = (select auth.uid())::text
    and exists (
      select 1 from public.profiles p
      where p.id = (select auth.uid())
        and p.role = 'student'
        and p.status = 'active'
    )
  );

create policy "users download files for accessible certificates"
  on storage.objects for select to authenticated
  using (
    bucket_id = 'certificates'
    and (
      (
        split_part(name, '/', 1) = (select auth.uid())::text
        and exists (
          select 1 from public.profiles p
          where p.id = (select auth.uid())
            and p.role = 'student'
            and p.status = 'active'
        )
      )
      or exists (
        select 1 from public.certificates c
        where c.object_path = storage.objects.name
          and private.can_access_student(c.student_user_id)
      )
    )
  );
