-- T-013/T-014 safety scaffolds. No OCR provider or academic portal is configured
-- in this repository, so jobs wait for configuration and nothing is sent.

create table public.certificate_screening_jobs (
  certificate_id uuid primary key references public.certificates(id) on delete restrict,
  status text not null default 'waiting_provider'
    check (status in ('waiting_provider', 'processing', 'complete', 'failed')),
  attempt_count integer not null default 0 check (attempt_count >= 0),
  last_error_code text,
  processed_at timestamptz,
  updated_at timestamptz not null default now()
);
revoke all on public.certificate_screening_jobs from public, anon, authenticated;

create or replace function private.enqueue_certificate_screening()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  insert into public.certificate_screening_jobs(certificate_id)
  values (new.id) on conflict (certificate_id) do nothing;
  return new;
end;
$$;
revoke all on function private.enqueue_certificate_screening() from public, anon, authenticated;
create trigger certificate_screening_enqueue after insert on public.certificates
for each row execute function private.enqueue_certificate_screening();

create or replace function public.record_certificate_screening_result(
  p_certificate_id uuid,
  p_extracted_fields jsonb,
  p_confidence numeric,
  p_flag_reasons text[] default '{}',
  p_error_code text default null
)
returns void language plpgsql security definer set search_path = '' as $$
declare
  v_role text := current_setting('request.jwt.claim.role', true);
  v_status public.certificate_status;
  v_rows integer;
begin
  if v_role is distinct from 'service_role' then
    raise exception 'TRUSTED_PROCESSOR_REQUIRED' using errcode = '42501';
  end if;
  if p_confidence is not null and p_confidence not between 0 and 1 then
    raise exception 'INVALID_SCREENING_CONFIDENCE' using errcode = '22023';
  end if;
  if p_extracted_fields is not null and jsonb_typeof(p_extracted_fields) <> 'object' then
    raise exception 'INVALID_EXTRACTED_FIELDS' using errcode = '22023';
  end if;

  if p_error_code is not null then
    v_status := 'flagged';
    update public.certificates set status = v_status,
      flag_reasons = array_append(coalesce(p_flag_reasons, '{}'), 'screening_failed')
    where id = p_certificate_id and status in ('submitted', 'flagged');
  else
    -- Automatic approval remains disabled: even a high-confidence document
    -- stays submitted for an authorized person to review.
    v_status := case when coalesce(cardinality(p_flag_reasons), 0) > 0
      or coalesce(p_confidence, 0) < 0.95 then 'flagged'::public.certificate_status
      else 'submitted'::public.certificate_status end;
    update public.certificates set status = v_status,
      extracted_fields = p_extracted_fields,
      extraction_confidence = p_confidence,
      flag_reasons = coalesce(p_flag_reasons, '{}')
    where id = p_certificate_id and status in ('submitted', 'flagged');
  end if;
  get diagnostics v_rows = row_count;
  if v_rows = 0 then
    raise exception 'SCREENING_CLAIM_NOT_FOUND_OR_CLOSED' using errcode = 'P0002';
  end if;

  update public.certificate_screening_jobs set
    status = case when p_error_code is null then 'complete' else 'failed' end,
    attempt_count = attempt_count + 1,
    last_error_code = case when p_error_code is null then null else left(p_error_code, 120) end,
    processed_at = now(), updated_at = now()
  where certificate_id = p_certificate_id;
  if not found then raise exception 'SCREENING_JOB_NOT_FOUND' using errcode = 'P0002'; end if;

  insert into public.audit_events(actor_user_id, action, target_table, target_id, reason, new_values)
  values (null, 'certificate.screened', 'certificates', p_certificate_id,
    case when p_error_code is null
      then 'Trusted screening result recorded; manual advisor review remains required.'
      else 'Trusted screening failed; certificate routed to manual advisor review.' end,
    jsonb_build_object('status', v_status, 'confidence', p_confidence));
end;
$$;
revoke all on function public.record_certificate_screening_result(uuid, jsonb, numeric, text[], text)
  from public, anon, authenticated;
grant execute on function public.record_certificate_screening_result(uuid, jsonb, numeric, text[], text)
  to service_role;

create table public.portal_sync_jobs (
  id uuid primary key default gen_random_uuid(),
  ledger_entry_id uuid not null unique references public.point_ledger(id) on delete restrict,
  status text not null default 'waiting_configuration'
    check (status in ('waiting_configuration', 'queued', 'processing', 'synced', 'failed')),
  attempt_count integer not null default 0 check (attempt_count >= 0),
  remote_reference text,
  last_error_code text,
  synced_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index portal_sync_jobs_status_created_idx
  on public.portal_sync_jobs(status, created_at);
revoke all on public.portal_sync_jobs from public, anon, authenticated;

create or replace function private.enqueue_portal_sync()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if new.entry_type = 'award' then
    insert into public.portal_sync_jobs(ledger_entry_id) values (new.id)
    on conflict (ledger_entry_id) do nothing;
  end if;
  return new;
end;
$$;
revoke all on function private.enqueue_portal_sync() from public, anon, authenticated;
create trigger point_ledger_portal_sync_enqueue after insert on public.point_ledger
for each row execute function private.enqueue_portal_sync();

create or replace function public.record_portal_sync_result(
  p_job_id uuid, p_remote_reference text, p_error_code text default null
)
returns void language plpgsql security definer set search_path = '' as $$
declare v_role text := current_setting('request.jwt.claim.role', true);
begin
  if v_role is distinct from 'service_role' then
    raise exception 'TRUSTED_PORTAL_ADAPTER_REQUIRED' using errcode = '42501';
  end if;
  update public.portal_sync_jobs set
    status = case when p_error_code is null then 'synced' else 'failed' end,
    attempt_count = attempt_count + 1,
    remote_reference = case when p_error_code is null then left(p_remote_reference, 200) else remote_reference end,
    last_error_code = case when p_error_code is null then null else left(p_error_code, 120) end,
    synced_at = case when p_error_code is null then now() else synced_at end,
    updated_at = now()
  where id = p_job_id and status in ('queued', 'processing', 'failed');
  if not found then raise exception 'PORTAL_SYNC_JOB_NOT_READY' using errcode = 'P0002'; end if;
end;
$$;
revoke all on function public.record_portal_sync_result(uuid, text, text) from public, anon, authenticated;
grant execute on function public.record_portal_sync_result(uuid, text, text) to service_role;

create or replace function public.admin_portal_sync_queue(p_limit integer default 100)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  v_rows jsonb;
  v_limit integer := greatest(1, least(coalesce(p_limit, 100), 200));
begin
  if not exists (select 1 from public.profiles p join public.admin_memberships am on am.user_id = p.id
      where p.id = auth.uid() and p.role = 'admin' and p.status = 'active') then
    raise exception 'ACTIVE_ADMIN_REQUIRED' using errcode = '42501';
  end if;
  select coalesce(jsonb_agg(to_jsonb(x) order by x.created_at desc), '[]'::jsonb) into v_rows
  from (
    select j.id, j.status, j.attempt_count, j.last_error_code, j.remote_reference,
      j.created_at, j.synced_at, d.name as department, s.roll_number, c.title,
      pl.points, pl.activity_group::text as activity_group
    from public.portal_sync_jobs j
    join public.point_ledger pl on pl.id = j.ledger_entry_id
    join public.students s on s.user_id = pl.student_user_id
    join public.departments d on d.id = s.department_id
    join public.certificates c on c.id = pl.certificate_id
    where private.can_view_department(s.department_id)
    order by j.created_at desc limit v_limit
  ) x;
  return jsonb_build_object('rows', v_rows, 'limit', v_limit);
end;
$$;

revoke all on function public.admin_portal_sync_queue(integer) from public, anon;
grant execute on function public.admin_portal_sync_queue(integer) to authenticated;
