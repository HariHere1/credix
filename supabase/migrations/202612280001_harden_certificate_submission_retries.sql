-- T-005 follow-up: serialize retries by immutable object path, use the
-- student's mapped cycle, and require the path extension to match MIME type.
create or replace function public.submit_certificate(
  p_object_path text,
  p_title text,
  p_activity_type text,
  p_activity_group public.activity_group,
  p_activity_date date
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_actor uuid := (select auth.uid());
  v_student_cycle uuid;
  v_object storage.objects%rowtype;
  v_existing public.certificates%rowtype;
  v_created public.certificates%rowtype;
  v_size bigint;
  v_mime text;
  v_extension text;
begin
  if v_actor is null then
    raise exception 'AUTHENTICATION_REQUIRED' using errcode = '42501';
  end if;
  if nullif(trim(coalesce(p_title, '')), '') is null
     or nullif(trim(coalesce(p_activity_type, '')), '') is null
     or p_activity_date is null or p_activity_group is null then
    raise exception 'CERTIFICATE_FIELDS_REQUIRED' using errcode = '22023';
  end if;
  if p_object_path is null
     or p_object_path !~ ('^' || v_actor::text || '/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\.(pdf|jpg|jpeg|png)$') then
    raise exception 'INVALID_CERTIFICATE_OBJECT_PATH' using errcode = '22023';
  end if;
  if not exists (
    select 1 from public.profiles p
    join public.students s on s.user_id = p.id
    where p.id = v_actor and p.role = 'student' and p.status = 'active'
  ) then
    raise exception 'ACTIVE_STUDENT_REQUIRED' using errcode = '42501';
  end if;

  -- A row lock cannot serialize a retry while the original row is still
  -- uncommitted, so lock the deterministic key before checking for a claim.
  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtext(v_actor::text),
    pg_catalog.hashtext(p_object_path)
  );

  select c.* into v_existing from public.certificates c
  where c.object_path = p_object_path for update;
  if found then
    if v_existing.student_user_id = v_actor
       and v_existing.title = trim(p_title)
       and v_existing.claimed_activity_type = trim(p_activity_type)
       and v_existing.claimed_group = p_activity_group
       and v_existing.activity_date = p_activity_date then
      return jsonb_build_object('id', v_existing.id, 'status', v_existing.status,
        'created_at', v_existing.created_at, 'idempotent_retry', true);
    end if;
    raise exception 'IDEMPOTENCY_KEY_REUSED' using errcode = '23505';
  end if;

  select so.* into v_object from storage.objects so
  where so.bucket_id = 'certificates' and so.name = p_object_path;
  if not found or v_object.owner_id is distinct from v_actor::text then
    raise exception 'OWNED_CERTIFICATE_FILE_REQUIRED' using errcode = '42501';
  end if;
  v_mime := lower(coalesce(v_object.metadata ->> 'mimetype', ''));
  v_extension := lower(split_part(p_object_path, '.', 2));
  if coalesce(v_object.metadata ->> 'size', '') !~ '^[0-9]+$' then
    raise exception 'CERTIFICATE_FILE_METADATA_INVALID' using errcode = '22023';
  end if;
  v_size := (v_object.metadata ->> 'size')::bigint;
  if v_size < 1 or v_size > 15728640
     or not (
       (v_extension = 'pdf' and v_mime = 'application/pdf')
       or (v_extension in ('jpg', 'jpeg') and v_mime = 'image/jpeg')
       or (v_extension = 'png' and v_mime = 'image/png')
     ) then
    raise exception 'CERTIFICATE_FILE_TYPE_OR_SIZE_NOT_ALLOWED' using errcode = '22023';
  end if;

  select s.academic_cycle_id into v_student_cycle
  from public.students s
  where s.user_id = v_actor
  for share;

  perform 1 from public.academic_cycles ac
  where ac.id = v_student_cycle
    and ac.is_active
    and p_activity_date between ac.starts_on and ac.ends_on
  for share;
  if not found then
    raise exception 'NO_ACTIVE_CYCLE_FOR_ACTIVITY_DATE' using errcode = '22023';
  end if;

  insert into public.certificates (
    student_user_id, academic_cycle_id, title, claimed_activity_type,
    claimed_group, activity_date, object_path, status
  ) values (
    v_actor, v_student_cycle, trim(p_title), trim(p_activity_type),
    p_activity_group, p_activity_date, p_object_path, 'submitted'
  ) returning * into v_created;
  return jsonb_build_object('id', v_created.id, 'status', v_created.status,
    'created_at', v_created.created_at, 'idempotent_retry', false);
end;
$$;

revoke all on function public.submit_certificate(text, text, text, public.activity_group, date)
  from public, anon;
grant execute on function public.submit_certificate(text, text, text, public.activity_group, date)
  to authenticated;
