# CREDIX Implementation Specification

## Purpose and status

This specification describes the repository implementation and remaining external setup. The Flutter clients use Supabase when configured, with the local mock path preserved for demos. Migrations and live flows still need verification in a Supabase project; static analysis alone does not prove live readiness.

## Current implementation

1. **Student/advisor client:** Flutter app launched from `lib/main.dart`. Supabase Auth/profile loading, private certificate upload/tracking, advisor review, points, and assigned roster reads use repositories. Without Supabase settings, demo sign-in/data remain available. Advisor export remains sample-only.
2. **Admin client:** Flutter web app launched from `lib/main_admin.dart`. `GoRouter` guards routes using the admin session. Supabase credentials enable admin authentication, pending approvals, scoped dashboard/user/submission/audit reads, class-list import, and academic cycle/rule configuration. Announcements and system settings are unavailable.
3. **Shared presentation:** Theme, typography, spacing, and reusable widgets live under `lib/theme/` and `lib/widgets/`.
4. **Backend:** timestamped migrations under `supabase/migrations/` define schema/RLS, identity provisioning, validated submission, review/points, scoped read models, academic settings, admin APIs, and safe external-service queues. Apply and verify them in Supabase before live use.

## Target implementation requirements

### Identity and provisioning

- Use Supabase Auth for identity and load the associated profile before granting app access. Student/advisor routing uses the profile role and status; client role selection is only a sign-in hint and never grants permissions.
- Keep new accounts pending until a trusted roster/provisioning workflow assigns role, active status, department, entry type, and (for advisors) student assignments.
- Never allow a client to assign its own role, activate an account, select its authoritative advisor scope, or write admin memberships.
- **Pilot contract (T-003):** Supabase Auth creates a pending profile when someone registers with their college email. The authenticated admin panel lists pending accounts. A named faculty department admin checks the email and official details, then approves the student with department, student ID, cohort years and entry type. The admin-only approval RPC creates the roster entry and student record and activates the profile atomically; decline suspends the account and records the reason. Direct role/status writes remain unavailable to clients. The first faculty admin is bootstrapped once through the trusted Supabase SQL editor, as documented in `supabase/README.md`.

### Student claims

- Validate supported file types and size before upload; backend Storage policy is the final authorization boundary.
- Upload to the private `certificates` bucket under `<authenticated-user-uuid>/<unique-object-name>`.
- Create certificate metadata only for the authenticated student and active academic cycle, using the object path returned by the upload flow.
- Display backend status and review feedback. Prevent local UI state from being presented as a persisted decision.
- Use an immutable UUID-scoped object path as the retry key. Exact retries are idempotent; changing metadata while reusing the path is rejected.

### Review and points

- Load advisor work only within active assignments; admin access must follow department scope and role.
- Submit decisions through `review_certificate`, with an explicit reason and active activity rule for approvals/corrections.
- Render point totals from the ledger or a server-side aggregate. Do not calculate authoritative awards solely in the client.
- Preserve the database transaction's atomic update of certificate status, point award, review decision, and audit event.

### Admin and audit

- Replace demo login/session and mock repository with backend-backed auth and scoped queries.
- Enforce role permissions on the backend as well as in navigation and presentation.
- Route audit-producing changes through trusted operations; clients must not insert or modify audit events directly.
- Add backend support for modules before presenting their demo screens as operational features.
- Configure the active academic cycle and activity rules from approved institutional data; do not seed invented dates or catalogs.

### OCR, exports, and portal sync

- The safe baseline records a screening job but leaves it waiting for a provider. All claims require advisor review. Activation requires an approved provider, retention policy, and credentials; extraction results are service-role-only and cannot award points.
- Student/advisor export remains sample-only. Admin dashboard/user/submission/audit reads are scoped and paginated.
- Approved awards create a durable portal outbox row. Sending requires portal API documentation, an owner, field mapping, credentials, and an idempotency contract.

## Suggested delivery sequence

1. Apply and verify the migrations locally; configure local secrets without committing service-role credentials.
2. Bootstrap the faculty admin, import the class list, and configure the actual academic cycle and approved activity rules.
3. Exercise live auth, uploads, review decisions, student/advisor read scope, and admin scope against Supabase.
4. Keep screening and portal queues disabled until their external provider contracts are approved and configured.

## Operational constraints

- Never embed a Supabase service-role key in Flutter or commit it to source control.
- Keep authorization decisions in RLS and trusted server-side functions.
- Confirm that client models accurately map SQL enums, nullability, identifiers, timestamps, and status transitions before enabling live traffic.
- The repository README documents `flutter analyze` as the static-analysis command. Run it as part of development verification when requested by the project workflow.
