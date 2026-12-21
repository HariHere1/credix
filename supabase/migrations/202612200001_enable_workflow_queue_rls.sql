-- Protect internal workflow queues from direct client table access.
-- The Flutter admin screen reads portal sync status through the existing
-- department-scoped admin_portal_sync_queue function. Trusted functions and
-- triggers continue to manage both queues; no client-facing table policy is
-- needed because neither queue has direct app reads or writes.

begin;

alter table public.certificate_screening_jobs enable row level security;
alter table public.portal_sync_jobs enable row level security;

-- Keep table privileges closed for signed-out and signed-in app clients.
-- Existing server-role grants are unchanged.
revoke all on table public.certificate_screening_jobs
  from public, anon, authenticated;
revoke all on table public.portal_sync_jobs
  from public, anon, authenticated;

-- These restrictive policies also deny direct client access if a permissive
-- policy is added later. They do not change the existing RPC or trigger paths.
create policy "block direct client access to screening queue"
  on public.certificate_screening_jobs
  as restrictive
  for all
  to anon, authenticated
  using (false)
  with check (false);

create policy "block direct client access to portal queue"
  on public.portal_sync_jobs
  as restrictive
  for all
  to anon, authenticated
  using (false)
  with check (false);

commit;
