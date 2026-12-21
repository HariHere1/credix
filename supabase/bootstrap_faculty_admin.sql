-- One-time setup for the named faculty administrator in the class pilot.
-- Change only the three value strings below before running this in the SQL Editor.
-- First create this Auth account through the connected app and confirm its email.

do $bootstrap$
declare
  v_email text := lower(trim('harigovind.p3921@gmail.com'));
  v_department_code text := trim('ER');
  v_department_name text := trim('Electrical and Computer Engineering');
  v_user_id uuid;
  v_department_id uuid;
begin
  if position('replace_with_' in v_email) > 0
     or position('@' in v_email) < 2
     or position('replace_with_' in lower(v_department_code)) > 0
     or position('replace_with_' in lower(v_department_name)) > 0
     or v_department_code = ''
     or v_department_name = '' then
    raise exception 'Replace the email, department code, and department name before running this script.';
  end if;

  if to_regclass('public.departments') is null
     or to_regclass('public.profiles') is null
     or to_regclass('public.admin_memberships') is null
     or to_regclass('public.audit_events') is null then
    raise exception 'CREDIX database migrations are not installed on this Supabase project. Apply them before bootstrapping the faculty admin.';
  end if;

  insert into public.departments (code, name)
  values (v_department_code, v_department_name)
  on conflict (code) do nothing;

  select d.id into v_department_id
  from public.departments d
  where d.code = v_department_code;
  if v_department_id is null then
    raise exception 'The department could not be found.';
  end if;

  select p.id into v_user_id
  from public.profiles p
  where lower(p.email) = v_email
    and p.role = 'pending'
    and p.status = 'pending';
  if v_user_id is null then
    raise exception 'Create the faculty Auth account first. It must have a pending profile for this email.';
  end if;

  update public.profiles
  set role = 'admin', status = 'active', updated_at = now()
  where id = v_user_id;

  insert into public.admin_memberships (user_id, role, department_id)
  values (v_user_id, 'department_admin', v_department_id)
  on conflict (user_id) do update
  set role = excluded.role, department_id = excluded.department_id;

  insert into public.audit_events (
    actor_user_id, action, target_table, target_id, reason, new_values
  ) values (
    v_user_id, 'identity.admin_bootstrap', 'profiles', v_user_id,
    'Initial named faculty administrator bootstrap',
    jsonb_build_object('role', 'admin', 'admin_role', 'department_admin')
  );
end;
$bootstrap$;

