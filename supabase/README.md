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

When someone registers in the CREDIX app, Supabase Auth creates the login and the auth trigger creates a pending profile. The account has no student or advisor permissions yet. The admin panel signs in through Supabase Auth and calls `pending_account_requests()` to show pending registrations. After verifying the account, the faculty admin can approve it as a student by entering the official student ID, class/department, batch years and entry type, or as a faculty advisor by entering the department and optional employee code. `approve_pending_account(jsonb)` checks the caller's admin role and department scope, reuses the trusted provisioner, activates the profile and creates its role-specific record in one transaction. Declining requires a reason, suspends the account and writes an audit event. The user must sign in again after approval.

Registration names are display-only and are not proof of eligibility. Faculty must verify the email and official details against institutional records before approving. Pending approval supports student and faculty-advisor accounts; admin roles still use the trusted roster/bootstrap path.

The live **Users** page also accepts CSV and XLSX class lists through `import_provisioning_roster(jsonb)`. Headers use the field names in the table above; the client also accepts `name`, `student_name`, `department`, `student_id`, `official_student_id`, `start_year`, `end_year`, and `advisor` as aliases. Each imported batch is one transaction: invalid rows, duplicate emails, department-scope failures, and conflicting identifiers reject the batch without partial writes.

The Users page also supports direct assignment changes after the student and FA accounts are active. `admin_student_advisor_options(uuid)` returns only active FAs in the student's department to a department admin or super admin; `admin_set_student_advisor(uuid, uuid)` assigns, changes, or removes the current relationship under the same scope check, serializes changes per student, and records an audit event. The student-facing `student_assigned_advisor()` RPC returns only the signed-in student's active FA details. The admin roster directory exposes the current assignment. Existing certificate review and private file access remain restricted to the currently assigned FA.

## Certificate, review, and points workflows (T-005–T-010)

The migrations `202612190001_certificate_submission.sql`, `202612190002_scoped_student_reads.sql`, and `202612190005_academic_configuration.sql` add the live application contracts. Apply them locally with `supabase db reset` after `supabase start`; migrations run in timestamp order.

- **Configure a real cycle first.** A super admin or department admin uses **Academic Year** to add the institution's actual dates, batch start/end years, and cycle limits. Each cohort can have one active cycle at the same time, and activity dates must fall inside that cycle's date range. Student rows are mapped to the cycle matching their batch years.
- **Configure activity rules.** Use **Rulebook** to add the college-approved codes, names, groups, and point values. Rules are cycle-specific and changes are audited. A rule cannot exceed the regular group cap. Until a cycle and active rules exist, submission/review operations fail safely.
- `seed_btech_2024_scheme_2023_2027.sql` contains the institution's PDF-derived rule import for the 2023-2027 cohort; it is data for this linked pilot, not a universal default for other colleges or batches.
- **Submit a certificate.** `submit_certificate(p_object_path, p_title, p_activity_type, p_activity_group, p_activity_date)` accepts only an active student, an uploaded object owned by that student, the private `certificates` bucket, and PDF/JPEG/PNG content up to 15 MiB with an extension matching its stored MIME type. The activity date must fall inside the active cycle mapped to that student's cohort. Direct client metadata inserts are revoked. The object path format is `<student-auth-uuid>/<new-uuid>.<pdf|jpg|jpeg|png>` and acts as the retry key. Exact retries are serialized and return the existing claim; reusing that path with different metadata fails. A rejected claim is terminal; a student submits a new claim with a new file/path.
- **Review.** `advisor_review_queue` returns only submitted/flagged claims belonging to the caller's active advisor assignments. `review_certificate` records approve/correct/reject, points, review history, and audit history atomically. It checks assignment/department scope, active rules, duplicate awards, and current-cycle caps. Rejections award no points and require a reason. No client can update a claim or point ledger directly.
- **Student/advisor reads.** `student_points_summary` returns the caller's current-cycle totals, group caps, and recent claims. `advisor_student_roster` and `advisor_student_detail` return only currently assigned students. Roster pages are capped at 100 rows; the review queue is capped at 200.

## Admin data and academic configuration (T-011/T-012)

The admin app uses scoped RPCs: `admin_dashboard_summary`, `admin_roster_directory`, `admin_student_directory`, `admin_submission_queue`, `admin_audit_log`, and `admin_portal_sync_queue`. They require an active membership and bound response pages. Department admins see their department, super admins have global scope, and auditors are read-only. Direct audit-table reads are revoked; the scoped audit RPC is the read path. Supported admin mutations use trusted functions that add audit entries.

The **Users** page imports a class list and lists active student, advisor, and admin accounts in scope. **Pending Approvals** remains the path for a new registration that has not yet been provisioned. Confirm identity using the college list; registration names are not proof of identity.

## Screening and academic portal integration (T-013/T-014)

This repository has no approved OCR provider, document-retention policy, or credentials. Screening jobs wait in `waiting_provider`; there is no worker that downloads documents, extracts text, or auto-approves claims. The service-only `record_certificate_screening_result` contract can record a trusted result, and a screened claim still needs advisor review. The safe initial confidence threshold is 0.95; low or missing confidence is flagged. Automatic approval remains disabled.

Approved point awards create one `portal_sync_jobs` row per ledger award. Jobs wait in `waiting_configuration`; no data is sent. `record_portal_sync_result` is service-role-only and records an outcome once an approved adapter exists. There is no portal adapter, remote identifier contract, or retry/reconciliation connection in this repository, so portal sync is not live.

## Repeatable local checks

After local migration reset and first-admin bootstrap:

1. Create a cycle using the institution-approved dates and caps, mark it active, then add active rules for the activity groups.
2. As an active student, upload a PDF/JPEG/PNG up to 15 MiB and submit a date inside the student's mapped cycle. Repeat the exact request after simulating a lost response and confirm the same certificate ID is returned. Submit the same path concurrently and confirm both responses identify the same claim. Change a title while reusing the path and confirm the idempotency error. Mismatch a `.pdf` extension with image MIME metadata and confirm rejection.
3. Try an unsupported MIME type, over-limit file, missing file, another student's object path, and an activity date outside the cycle; each request must fail without creating claim metadata.
4. As an unassigned advisor, call `advisor_review_queue`/`review_certificate` for another advisor's claim and confirm access is denied. As the assigned advisor, approve a claim, repeat the decision, then try an award above either applicable cap.
5. As the student, check `student_points_summary` and `student_certificates`; confirm only their own claims and ledger totals are returned. As an advisor, read roster/detail and verify only current assignments are returned.
6. As a department admin, import accounts and read the dashboard, submission, and audit RPCs. As an auditor, verify reads are scoped and roster import, cycle/rule changes, and review writes are denied. As an out-of-scope department admin, confirm reads and writes are denied.
7. Confirm new certificates have a screening job waiting for provider configuration and awarded ledger rows have a portal job waiting for configuration. No external request should be made.

Migrations through `202612230006_keep_inactive_cycles_unassigned.sql` are applied to the linked Supabase project. The T-005 follow-up migration `202612280001_harden_certificate_submission_retries.sql` still needs to be applied. The student-to-FA assignment flow and end-to-end Auth, Storage, review, and admin workflows still need to be exercised against the linked project.

### First faculty administrator bootstrap

The first administrator must be bootstrapped by an operator with access to the trusted Supabase SQL editor; no client can appoint itself. First create the named faculty account in the connected app and confirm its email. Then open `supabase/bootstrap_faculty_admin.sql`, change the three value strings at the top (email, department code, and department name), and run it once in the Supabase SQL editor. The script creates the department if it does not already exist, requires the faculty account to still be pending, activates it as a department admin, and writes an audit record. It stops with an error if a placeholder or account is missing.

Use a separate named account for each future administrator; do not share credentials. Review membership at the start of each semester and update it when responsibility changes. For student sign-ups, use Pending Approvals. Bulk roster imports and advisor/admin provisioning use the trusted RPC from the authenticated admin panel.

### Repeatable provisioning checks

In a local Supabase project, bootstrap a department admin as above, then call the RPC as that authenticated user and confirm:

1. A matching student email becomes an active student with the roster's roll number, cohort, entry type, and department.
2. A matching advisor email becomes an active advisor; a student's `advisor_email` creates the current assignment when it names that active advisor in the same department.
3. A roster entry for an email not yet present in Auth is counted under `awaiting_signup` and cannot read student/advisor features; re-import after signup to provision it. Separately, a student who signs up first appears in the pending queue for individual approval.
4. Repeated email rows and duplicate roll numbers fail without partially applying the batch.
5. An authenticated student, advisor, auditor, or out-of-scope department admin cannot import a roster or grant themselves a role; department admins cannot assign `super_admin`.
6. Changing a roster role updates the profile membership while retaining domain history; role-gated RLS continues to restrict access to the newly assigned role.
7. A newly registered account appears in the pending queue; a valid approval activates it with the entered student details, while a decline suspends it and records the reason.
8. A department admin can assign a student to an active same-department FA, change or remove that assignment, and cannot assign across departments. The student sees the assignment, the assigned FA sees the student's pending certificate and can access its file, and a different FA cannot see or review it.

The service-role key is not needed in Flutter and must never be added there. Only initial bootstrap uses the trusted SQL editor; routine roster changes use the authenticated admin session.

## External setup still required

- Apply/reset the migrations in a local or hosted Supabase project, bootstrap the faculty admin, and add the institution's actual academic cycle and rules.
- Select and approve an OCR provider and retention policy before implementing or activating certificate screening.
- Obtain the academic portal API contract, process owner, field mapping, credentials, and idempotency contract before implementing or activating portal sending.
