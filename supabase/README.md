# CREDIX backend

This folder contains the initial Supabase/Postgres backend foundation. The migration creates the role and department model, academic cycles and rules, student-advisor assignments, certificate metadata, review history, point ledger, audit events, row-level access policies, and a private certificate storage bucket.

## Security defaults

- New Auth users receive a `pending` profile with no app role. A name from Auth metadata is display-only and cannot grant access.
- Student, advisor, and admin roles are provisioned by a trusted administrator or server-side workflow. The client must never write its own role, account status, advisor assignment, review decision, points, or audit event.
- Students may insert only their own submitted certificate metadata and upload under their own UUID folder. They cannot update or delete submissions through the client.
- Advisors and admins read student records through active advisor assignments or admin department scope. Admin roles are super admin, department admin, and auditor.
- Clients cannot directly update submissions or insert review, points, or audit rows. The `review_certificate` RPC delegates to a hardened function in the unexposed `private` schema; it validates reviewer scope, locks the student while checking caps, and writes the status, decision, point award, and audit event atomically.
- Role provisioning, account activation, and advisor assignment still require a trusted server/admin workflow. Never grant those operations to the client directly.

## Apply locally

Install the Supabase CLI, then run `supabase start` from the repository root. Apply migrations with `supabase db reset`. The local API, database, and Storage endpoints and local development keys are printed by `supabase start`.

Before linking or pushing to a hosted project, create that project and review the migration and its access policies. Never place a Supabase secret/service-role key in Flutter or commit it to this repository.

## Trusted roster provisioning (T-003)

The single-class pilot uses a class list keyed by **college email**. Email is normalized to lowercase and trimmed before matching Auth users. Names from registration are display data only. For individual student registrations, the faculty admin checks the class list in the Pending Approvals screen and enters the official details before approving. The bulk import RPC is also available for trusted roster-based provisioning; unmatched entries remain pending until the person signs up and the roster is imported again. Duplicate emails, unknown departments, invalid role fields, conflicting unique identifiers, and advisor mismatches fail the entire import transaction.

The migration `202612150001_trusted_roster_provisioning.sql` adds the private roster and `public.import_provisioning_roster(jsonb)` RPC. It accepts an array of entries with these fields:

| Field | Required | Meaning |
| --- | --- | --- |
| `email` | Yes | Unique college email; matching is case-insensitive. |
| `display_name` | Yes | Name shown in the app. |
| `role` | Yes | `student`, `advisor`, or `admin`. |
| `department_code` | For students/advisors and department admins | Must already exist and be within the importing admin's scope. |
| `roll_number` | Students | Unique institutional student identifier. |
| `batch_start_year`, `batch_end_year` | Students | Class/cohort years. |
| `entry_type` | Students | `regular` or `lateral`. |
| `employee_code` | Optional | Advisor's institutional identifier. |
| `advisor_email` | Optional | Student's assigned advisor's college email; advisor must already be provisioned in the same department. |
| `admin_role` | Admins | `department_admin`, `auditor`, or `super_admin`. Only a super admin can assign a super-admin role. |

Import from an authenticated admin client with `supabase.rpc('import_provisioning_roster', { 'p_rows': rows })`. The RPC checks that the caller is an active super admin or department admin, enforces department scope, writes profile and role-specific rows atomically, creates advisor assignments, and records a profile audit event. Client apps cannot write the private roster or update role/status tables directly. A department admin can manage only their department and cannot grant super-admin access.

### Student registration approval flow

When someone registers in the CREDIX app, Supabase Auth creates the login and the auth trigger creates a pending profile. The account has no student permissions yet. The admin panel signs in through Supabase Auth and calls `pending_account_requests()` to show pending registrations. The faculty admin checks the email/name, enters the official student ID, class/department, batch years and entry type, then approves. `approve_pending_account(jsonb)` checks the caller's admin role and department scope, reuses the trusted provisioner, activates the profile and creates its student record in one transaction. Declining requires a reason, suspends the account and writes an audit event. A student must sign in again or tap **Check again** on the pending screen after approval.

Registration names are display-only and are not proof of eligibility. Faculty must verify the email and official details against the institution's class list before approving. The approval screen currently supports student accounts; advisor/admin provisioning remains on the trusted roster path.

### First faculty administrator bootstrap

The first administrator must be bootstrapped by an operator with access to the trusted Supabase SQL editor; no client can appoint itself. For the pilot, create your named Auth account and the class department row, then run this once in the SQL editor after replacing the example college email and department code:

```sql
begin;

update public.profiles p
set role = 'admin', status = 'active'
from auth.users u
where p.id = u.id
  and lower(u.email) = lower('faculty@college.edu');

insert into public.admin_memberships (user_id, role, department_id)
select p.id, 'department_admin', d.id
from public.profiles p
join public.departments d on d.code = 'CLASS-01'
where lower(p.email) = lower('faculty@college.edu')
on conflict (user_id) do update
set role = excluded.role, department_id = excluded.department_id;

insert into public.audit_events (
  actor_user_id, action, target_table, target_id, reason, new_values
)
select p.id, 'identity.admin_bootstrap', 'profiles', p.id,
  'Initial named faculty administrator bootstrap',
  jsonb_build_object('role', 'admin', 'admin_role', 'department_admin')
from public.profiles p
where lower(p.email) = lower('faculty@college.edu');

commit;
```

Use a separate named account for each future administrator; do not share credentials. Review membership at the start of each semester and update it when responsibility changes. For student sign-ups, use Pending Approvals. Bulk roster imports and advisor/admin provisioning use the trusted RPC; the panel does not yet have a spreadsheet upload screen.

### Repeatable provisioning checks

In a local Supabase project, bootstrap a department admin as above, then call the RPC as that authenticated user and confirm:

1. A matching student email becomes an active student with the roster's roll number, cohort, entry type, and department.
2. A matching advisor email becomes an active advisor; a student's `advisor_email` creates the current assignment when it names that active advisor in the same department.
3. A roster entry for an email not yet present in Auth is counted under `awaiting_signup` and cannot read student/advisor features; re-import after signup to provision it. Separately, a student who signs up first appears in the pending queue for individual approval.
4. Repeated email rows and duplicate roll numbers fail without partially applying the batch.
5. An authenticated student, advisor, auditor, or out-of-scope department admin cannot import a roster or grant themselves a role; department admins cannot assign `super_admin`.
6. Changing a roster role updates the profile membership while retaining domain history; role-gated RLS continues to restrict access to the newly assigned role.
7. A newly registered account appears in the pending queue; a valid approval activates it with the entered student details, while a decline suspends it and records the reason.

The service-role key is not needed in Flutter and must never be added there. Only initial bootstrap uses the trusted SQL editor; routine roster changes use the authenticated admin session.

## Next backend steps

1. Add the remaining submission lifecycle operations, including resubmission, reopening, revocation, and any approved automated-review policy.
2. Add scoped RPCs for dashboards and exports, then connect the Flutter repositories and authentication flows.
