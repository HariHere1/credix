-- Trusted roster import for the single-class pilot.
-- The roster is keyed by normalized college email. Only an active admin may
-- import it; the database applies matching entries in the same transaction.

create table private.provisioning_roster (
  email text primary key,
  display_name text not null,
  role public.account_role not null check (role in ('student', 'advisor', 'admin')),
  department_code text,
  roll_number text,
  batch_start_year smallint,
  batch_end_year smallint,
  entry_type public.student_entry_type,
  employee_code text,
  admin_role public.admin_role,
  advisor_email text,
  updated_by uuid references public.profiles (id) on delete set null,
  updated_at timestamptz not null default now(),
  constraint roster_email_normalized check (email = lower(trim(email))),
  constraint roster_student_fields check (
    role <> 'student' or (
      department_code is not null and roll_number is not null
      and batch_start_year is not null and batch_end_year is not null
      and entry_type is not null
    )
  ),
  constraint roster_advisor_fields check (
    role <> 'advisor' or department_code is not null
  ),
  constraint roster_admin_fields check (
    role <> 'admin' or admin_role is not null
  )
);

revoke all on table private.provisioning_roster from public, anon, authenticated;

-- A signed-in user must be able to load their own pending/active role record.
create policy "users read own identity profile"
  on public.profiles for select to authenticated
  using (id = (select auth.uid()));

create or replace function public.import_provisioning_roster(p_rows jsonb)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_actor uuid := auth.uid();
  v_row jsonb;
  v_email text;
  v_name text;
  v_role public.account_role;
  v_department_id uuid;
  v_auth_id uuid;
  v_existing_role public.account_role;
  v_advisor_id uuid;
  v_advisor_email text;
  v_imported integer := 0;
  v_matched integer := 0;
  v_unmatched integer := 0;
begin
  if v_actor is null then
    raise exception 'ROSTER_IMPORT_AUTH_REQUIRED' using errcode = '42501';
  end if;
  if p_rows is null or jsonb_typeof(p_rows) is distinct from 'array'
     or jsonb_array_length(p_rows) = 0 then
    raise exception 'ROSTER_MUST_BE_NONEMPTY_ARRAY' using errcode = '22023';
  end if;
  if not exists (
    select 1
    from public.profiles p
    join public.admin_memberships am on am.user_id = p.id
    where p.id = v_actor and p.role = 'admin' and p.status = 'active'
      and am.role in ('super_admin', 'department_admin')
  ) then
    raise exception 'ROSTER_IMPORT_FORBIDDEN' using errcode = '42501';
  end if;

  -- Validate duplicate and malformed identities before making any changes.
  if exists (
    select 1
    from jsonb_array_elements(p_rows) e(value)
    group by lower(trim(e.value ->> 'email'))
    having count(*) > 1
  ) then
    raise exception 'ROSTER_DUPLICATE_EMAIL' using errcode = '22023';
  end if;
  for v_row in select value from jsonb_array_elements(p_rows)
    order by case value ->> 'role' when 'advisor' then 0 else 1 end
  loop
    v_email := lower(trim(coalesce(v_row ->> 'email', '')));
    v_name := trim(coalesce(v_row ->> 'display_name', ''));
    if v_email !~ '^[^[:space:]@]+@[^[:space:]@]+\.[^[:space:]@]+$' or v_name = '' then
      raise exception 'ROSTER_INVALID_EMAIL_OR_NAME' using errcode = '22023';
    end if;
    if coalesce(v_row ->> 'role', '') not in ('student', 'advisor', 'admin') then
      raise exception 'ROSTER_INVALID_ROLE' using errcode = '22023';
    end if;
    if coalesce(v_row ->> 'role', '') = 'student' and (
      nullif(trim(v_row ->> 'department_code'), '') is null
      or nullif(trim(v_row ->> 'roll_number'), '') is null
      or nullif(v_row ->> 'batch_start_year', '') is null
      or nullif(v_row ->> 'batch_end_year', '') is null
      or coalesce(v_row ->> 'entry_type', '') not in ('regular', 'lateral')
    ) then
      raise exception 'ROSTER_STUDENT_FIELDS_REQUIRED' using errcode = '22023';
    end if;
    if coalesce(v_row ->> 'role', '') = 'advisor'
       and nullif(trim(v_row ->> 'department_code'), '') is null then
      raise exception 'ROSTER_DEPARTMENT_REQUIRED' using errcode = '22023';
    end if;
    if coalesce(v_row ->> 'role', '') = 'admin'
       and coalesce(v_row ->> 'admin_role', '') not in ('super_admin', 'department_admin', 'auditor') then
      raise exception 'ROSTER_ADMIN_ROLE_REQUIRED' using errcode = '22023';
    end if;
    if coalesce(v_row ->> 'role', '') = 'admin'
       and coalesce(v_row ->> 'admin_role', '') in ('department_admin', 'auditor')
       and nullif(trim(v_row ->> 'department_code'), '') is null then
      raise exception 'ROSTER_DEPARTMENT_REQUIRED' using errcode = '22023';
    end if;
    if coalesce(v_row ->> 'admin_role', '') = 'super_admin'
       and not exists (
         select 1 from public.admin_memberships am
         where am.user_id = v_actor and am.role = 'super_admin'
       ) then
      raise exception 'SUPER_ADMIN_CANNOT_BE_ASSIGNED_BY_DEPARTMENT_ADMIN' using errcode = '42501';
    end if;
    if nullif(trim(v_row ->> 'department_code'), '') is not null and not exists (
      select 1 from public.departments d
      where d.code = trim(v_row ->> 'department_code')
        and private.can_manage_department(d.id)
    ) then
      raise exception 'ROSTER_DEPARTMENT_OUT_OF_SCOPE' using errcode = '42501';
    end if;
  end loop;

  -- Retire assignments first so every student has at most one current advisor.
  for v_row in select value from jsonb_array_elements(p_rows)
  loop
    v_email := lower(trim(v_row ->> 'email'));
    if coalesce(v_row ->> 'role', '') = 'student' then
      select u.id into v_auth_id from auth.users u where lower(u.email) = v_email;
      if v_auth_id is not null then
        if lower(coalesce(v_row ->> 'advisor_email', '')) is distinct from (
          select lower(u.email) from public.student_advisor_assignments saa
          join auth.users u on u.id = saa.advisor_user_id
          where saa.student_user_id = v_auth_id and saa.valid_until is null
          limit 1
        ) then
          delete from public.student_advisor_assignments saa
          where saa.student_user_id = v_auth_id and saa.valid_until is null
            and saa.valid_from = current_date;
          update public.student_advisor_assignments saa
          set valid_until = current_date - 1
          where saa.student_user_id = v_auth_id and saa.valid_until is null
            and saa.valid_from < current_date;
        end if;
      end if;
    end if;
  end loop;

  for v_row in select value from jsonb_array_elements(p_rows)
    order by case value ->> 'role' when 'advisor' then 0 else 1 end
  loop
    v_email := lower(trim(v_row ->> 'email'));
    v_name := trim(v_row ->> 'display_name');
    v_role := (v_row ->> 'role')::public.account_role;
    v_department_id := null;
    if nullif(trim(v_row ->> 'department_code'), '') is not null then
      select d.id into v_department_id from public.departments d
      where d.code = trim(v_row ->> 'department_code');
      if v_department_id is null then
        raise exception 'ROSTER_UNKNOWN_DEPARTMENT' using errcode = '22023';
      end if;
      if not private.can_manage_department(v_department_id) then
        raise exception 'ROSTER_DEPARTMENT_OUT_OF_SCOPE' using errcode = '42501';
      end if;
    end if;

    insert into private.provisioning_roster (
      email, display_name, role, department_code, roll_number,
      batch_start_year, batch_end_year, entry_type, employee_code,
      admin_role, advisor_email, updated_by, updated_at
    ) values (
      v_email, v_name, v_role, nullif(trim(v_row ->> 'department_code'), ''),
      nullif(trim(v_row ->> 'roll_number'), ''),
      nullif(v_row ->> 'batch_start_year', '')::smallint,
      nullif(v_row ->> 'batch_end_year', '')::smallint,
      nullif(v_row ->> 'entry_type', '')::public.student_entry_type,
      nullif(trim(v_row ->> 'employee_code'), ''),
      nullif(v_row ->> 'admin_role', '')::public.admin_role,
      nullif(lower(trim(v_row ->> 'advisor_email')), ''), v_actor, now()
    ) on conflict (email) do update set
      display_name = excluded.display_name,
      role = excluded.role,
      department_code = excluded.department_code,
      roll_number = excluded.roll_number,
      batch_start_year = excluded.batch_start_year,
      batch_end_year = excluded.batch_end_year,
      entry_type = excluded.entry_type,
      employee_code = excluded.employee_code,
      admin_role = excluded.admin_role,
      advisor_email = excluded.advisor_email,
      updated_by = excluded.updated_by,
      updated_at = excluded.updated_at;

    select u.id into v_auth_id from auth.users u where lower(u.email) = v_email;
    if v_auth_id is null then
      v_unmatched := v_unmatched + 1;
      v_imported := v_imported + 1;
      continue;
    end if;
    if (select count(*) from auth.users u where lower(u.email) = v_email) <> 1 then
      raise exception 'ROSTER_AUTH_EMAIL_NOT_UNIQUE' using errcode = '22023';
    end if;

    select p.role into v_existing_role from public.profiles p where p.id = v_auth_id;
    update public.profiles set email = v_email, display_name = v_name,
      role = v_role, status = 'active' where id = v_auth_id;

    if v_role = 'student' then
      insert into public.students (
        user_id, roll_number, department_id, batch_start_year,
        batch_end_year, entry_type
      ) values (
        v_auth_id, trim(v_row ->> 'roll_number'), v_department_id,
        (v_row ->> 'batch_start_year')::smallint,
        (v_row ->> 'batch_end_year')::smallint,
        (v_row ->> 'entry_type')::public.student_entry_type
      ) on conflict (user_id) do update set
        roll_number = excluded.roll_number, department_id = excluded.department_id,
        batch_start_year = excluded.batch_start_year,
        batch_end_year = excluded.batch_end_year, entry_type = excluded.entry_type;
      delete from public.admin_memberships where user_id = v_auth_id;
    elsif v_role = 'advisor' then
      insert into public.advisors (user_id, department_id, employee_code)
      values (v_auth_id, v_department_id, nullif(trim(v_row ->> 'employee_code'), ''))
      on conflict (user_id) do update set
        department_id = excluded.department_id, employee_code = excluded.employee_code;
      delete from public.admin_memberships where user_id = v_auth_id;
    else
      insert into public.admin_memberships (user_id, role, department_id)
      values (v_auth_id, (v_row ->> 'admin_role')::public.admin_role,
        case when (v_row ->> 'admin_role')::public.admin_role = 'super_admin'
          then null else v_department_id end)
      on conflict (user_id) do update set
        role = excluded.role, department_id = excluded.department_id;
    end if;

    if v_role = 'student' and nullif(trim(v_row ->> 'advisor_email'), '') is not null then
      v_advisor_email := lower(trim(v_row ->> 'advisor_email'));
      select a.user_id into v_advisor_id
      from public.advisors a
      join auth.users u on u.id = a.user_id
      join public.profiles p on p.id = a.user_id
      where lower(u.email) = v_advisor_email and p.role = 'advisor'
        and p.status = 'active' and a.department_id = v_department_id;
      if v_advisor_id is null then
        raise exception 'ROSTER_ADVISOR_NOT_PROVISIONED_IN_DEPARTMENT' using errcode = '22023';
      end if;
      if not exists (
        select 1 from public.student_advisor_assignments saa
        where saa.student_user_id = v_auth_id and saa.advisor_user_id = v_advisor_id
          and saa.valid_until is null
      ) then
        delete from public.student_advisor_assignments
        where student_user_id = v_auth_id and valid_until is null;
        insert into public.student_advisor_assignments (
          student_user_id, advisor_user_id, assigned_by
        ) values (v_auth_id, v_advisor_id, v_actor);
      end if;
    end if;

    insert into public.audit_events (
      actor_user_id, action, target_table, target_id, reason,
      old_values, new_values
    ) values (
      v_actor, 'identity.roster_provisioned', 'profiles', v_auth_id,
      'Provisioned from trusted college email roster',
      jsonb_build_object('role', v_existing_role),
      jsonb_build_object('role', v_role, 'status', 'active', 'email', v_email)
    );
    v_matched := v_matched + 1;
    v_imported := v_imported + 1;
  end loop;

  return jsonb_build_object(
    'roster_entries', v_imported,
    'accounts_activated', v_matched,
    'awaiting_signup', v_unmatched
  );
end;
$$;

revoke all on function public.import_provisioning_roster(jsonb) from public, anon;
grant execute on function public.import_provisioning_roster(jsonb) to authenticated;

-- Registration creates pending profiles. The admin panel reads this queue
-- through a narrow function rather than broadening profile-table RLS.
create or replace function public.pending_account_requests()
returns table (
  user_id uuid,
  email text,
  display_name text,
  requested_at timestamptz
)
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not exists (
    select 1
    from public.profiles p
    join public.admin_memberships am on am.user_id = p.id
    where p.id = auth.uid() and p.role = 'admin' and p.status = 'active'
      and am.role in ('super_admin', 'department_admin')
  ) then
    raise exception 'PENDING_QUEUE_FORBIDDEN' using errcode = '42501';
  end if;

  return query
  select profile.id, profile.email, profile.display_name, profile.created_at
  from public.profiles profile
  where profile.role = 'pending' and profile.status = 'pending'
  order by profile.created_at asc;
end;
$$;

create or replace function public.approve_pending_account(p_entry jsonb)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_email text := lower(trim(coalesce(p_entry ->> 'email', '')));
  v_user_id uuid;
begin
  if not exists (
    select 1
    from public.profiles p
    join public.admin_memberships am on am.user_id = p.id
    where p.id = auth.uid() and p.role = 'admin' and p.status = 'active'
      and am.role in ('super_admin', 'department_admin')
  ) then
    raise exception 'PENDING_APPROVAL_FORBIDDEN' using errcode = '42501';
  end if;
  if jsonb_typeof(p_entry) is distinct from 'object'
     or coalesce(p_entry ->> 'role', '') not in ('student', 'advisor') then
    raise exception 'PENDING_APPROVAL_INVALID_ENTRY' using errcode = '22023';
  end if;

  select profile.id into v_user_id
  from public.profiles profile
  where lower(profile.email) = v_email
    and profile.role = 'pending' and profile.status = 'pending'
  for update;
  if v_user_id is null then
    raise exception 'PENDING_ACCOUNT_NOT_FOUND' using errcode = 'P0002';
  end if;

  -- Reuse the validated transactional provisioner. It verifies admin scope,
  -- department, required student fields, roster duplicates and assignments.
  return public.import_provisioning_roster(jsonb_build_array(p_entry));
end;
$$;

create or replace function public.reject_pending_account(
  p_email text,
  p_reason text
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_actor uuid := auth.uid();
  v_user_id uuid;
begin
  if not exists (
    select 1
    from public.profiles p
    join public.admin_memberships am on am.user_id = p.id
    where p.id = v_actor and p.role = 'admin' and p.status = 'active'
      and am.role in ('super_admin', 'department_admin')
  ) then
    raise exception 'PENDING_REJECTION_FORBIDDEN' using errcode = '42501';
  end if;
  if nullif(trim(coalesce(p_reason, '')), '') is null then
    raise exception 'PENDING_REJECTION_REASON_REQUIRED' using errcode = '22023';
  end if;

  update public.profiles profile
  set status = 'suspended'
  where lower(profile.email) = lower(trim(p_email))
    and profile.role = 'pending' and profile.status = 'pending'
  returning profile.id into v_user_id;
  if v_user_id is null then
    raise exception 'PENDING_ACCOUNT_NOT_FOUND' using errcode = 'P0002';
  end if;

  insert into public.audit_events (
    actor_user_id, action, target_table, target_id, reason,
    old_values, new_values
  ) values (
    v_actor, 'identity.registration_rejected', 'profiles', v_user_id,
    trim(p_reason), jsonb_build_object('status', 'pending'),
    jsonb_build_object('status', 'suspended')
  );
end;
$$;

revoke all on function public.pending_account_requests() from public, anon;
revoke all on function public.approve_pending_account(jsonb) from public, anon;
revoke all on function public.reject_pending_account(text, text) from public, anon;
grant execute on function public.pending_account_requests() to authenticated;
grant execute on function public.approve_pending_account(jsonb) to authenticated;
grant execute on function public.reject_pending_account(text, text) to authenticated;
