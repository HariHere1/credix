# CREDIX Implementation Specification

## Purpose and status

This specification describes the current repository and an incremental path from the mock application to a connected product. The Flutter UI and Supabase SQL foundation are separate today. Do not infer production readiness from screens, mock services, or schema objects alone.

## Current implementation

1. **Student/advisor client:** Flutter app launched from `lib/main.dart`. Supabase Auth/profile loading is being implemented behind the identity repository; without Supabase settings the app retains the mock sign-in/demo path. Student/advisor feature content still comes from local mock data.
2. **Admin client:** Flutter web app launched from `lib/main_admin.dart`. `GoRouter` guards routes using the admin session. Supabase credentials enable database-backed admin authentication and pending registration approvals; dashboard and other modules still use `MockDashboardRepository`/mock data.
3. **Shared presentation:** Theme, typography, spacing, and reusable widgets live under `lib/theme/` and `lib/widgets/`.
4. **Backend foundation:** `supabase/migrations/202612030001_backend_foundation.sql` defines schema, RLS, review transaction, and private storage policies. Follow `supabase/README.md` before applying it locally or to a hosted project.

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

### OCR, exports, and portal sync

- Implement document extraction as a trusted service with explicit confidence thresholds, supported formats, retry/error states, and traceable extraction output. Automation must not grant itself authorization to award points outside the reviewed backend workflow.
- Provide scoped export queries and protect downloaded certificate files according to existing access policies.
- Treat academic portal synchronization as a separate integration with retries, reconciliation, and visible sync status; it is not present in the current migration.

## Suggested delivery sequence

1. Apply and review the local Supabase migration; configure local secrets without committing service-role credentials.
2. Implement trusted roster registration, activation, and advisor assignment as identified in `supabase/README.md`.
3. Add Flutter auth/profile loading and typed repository interfaces, retaining mock implementations for previews if useful.
4. Connect student submission and private Storage upload; then connect advisor review and server-authoritative point views.
5. Connect admin scoped repositories and persistent audit-backed operations.
6. Add OCR, export/report APIs, and portal sync as separately observable backend integrations.

## Operational constraints

- Never embed a Supabase service-role key in Flutter or commit it to source control.
- Keep authorization decisions in RLS and trusted server-side functions.
- Confirm that client models accurately map SQL enums, nullability, identifiers, timestamps, and status transitions before enabling live traffic.
- The repository README documents `flutter analyze` as the static-analysis command. Run it as part of development verification when requested by the project workflow.
