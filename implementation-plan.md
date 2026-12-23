# CREDIX Implementation Plan

**Status:** Implementation tracker updated 2026-12-22. Ticket status and verification evidence are in [`state.md`](state.md).
**Tracker:** [`state.md`](state.md) is the first-read coordination ledger for every implementation session.  
**Product specifications:** [`spec/tech-stack.md`](spec/tech-stack.md), [`spec/architecture.md`](spec/architecture.md), [`spec/features.md`](spec/features.md), [`spec/implementation.md`](spec/implementation.md).  
**Backend foundation:** [`supabase/README.md`](supabase/README.md) and the migration under `supabase/migrations/`.

## Plan principles

- Organize work around a few cohesive modules with narrow interfaces: identity/provisioning, claims, review/points, and administration. Keep UI, domain/use-case, and data-access responsibilities inside each module rather than creating app-wide horizontal tickets.
- Each ticket delivers a coherent outcome within one implementation layer. Backend tickets own SQL/RPC/edge/service behavior; frontend tickets own Flutter presentation and client-side repository adapters. Never edit both layers in one ticket.
- A frontend implementer must read the approved `spec/design-system.md` before changing UI. No separate reference images were supplied; the existing refreshed app screens are the reference baseline approved for T-002.
- A fresh agent must be able to take any ticket using its stated goal, context, dependencies, exact reading list, and acceptance criteria. Read `state.md` first and claim the ticket there.
- Preserve the current mock UI as a development/demo path until its replacement is implemented and reviewed. Do not expose partially connected functionality as production-ready.

## Current repository baseline

Flutter entry points exist for the student/advisor app (`lib/main.dart`) and admin web app (`lib/main_admin.dart`). Supabase-backed paths now cover identity, student certificate upload/tracking, advisor review, student points, advisor roster, and scoped admin reads/configuration. The mock/demo path remains available without Supabase settings. Migrations are applied to the linked Supabase project; complete live workflow verification remains outstanding. OCR and portal sending remain disabled pending external contracts.

## Tickets and dependency order

### T-001 — Establish application scaffolding and module boundaries

- **Outcome:** Confirm the existing two-app Flutter scaffold and document a lintable, incremental module structure that lets separate agents extend cohesive modules without creating cross-layer dependencies.
- **Layer:** Scaffold / Flutter architecture.
- **Scope:** Confirm the two app entry points; define module ownership, interface responsibilities, dependency direction, and target file placement for identity, claims, review/points, and administration; document the existing lint/format conventions and known legacy seams. Prefer incremental moves and avoid an unrelated rewrite of working screens.
- **Likely modules/files:** `lib/main.dart`, `lib/main_admin.dart`, `lib/models/`, `lib/data/`, `lib/screens/`, `lib/admin/`, `analysis_options.yaml`, `spec/architecture.md`.
- **Read first:** `state.md`; `spec/tech-stack.md`; `spec/architecture.md`; `spec/implementation.md`; `pubspec.yaml`; `analysis_options.yaml`.
- **Blockers:** None. This is the foundation ticket and must be completed before feature tickets.
- **Acceptance criteria:**
  - The student/advisor and admin entry points, module ownership, and narrow interface responsibilities are documented.
  - Dependency direction and target file placement are documented, including the rule that screens use their module boundary rather than data-source details.
  - Existing direct mock-data imports and cross-app model dependencies are explicitly recorded with the feature ticket that will remove each seam; no broad legacy rewrite is bundled into this foundation ticket.
  - Existing Flutter lint configuration is inspected and retained or intentionally adjusted with its rationale documented.
- **Out of scope:** Rewriting all current screens or wiring any backend service.

### T-002 — Approve the frontend design specification and image references

- **Outcome:** Frontend agents have an authoritative visual specification and reference images to follow.
- **Layer:** Product/design documentation; no app code.
- **Scope:** Collect/confirm approved reference images; document typography, color, spacing, component behavior, responsive expectations, and any role-specific differences in `spec/design-system.md`; add the approved images under `spec/design-references/` and link them from the design spec.
- **Likely modules/files:** `spec/design-system.md`, `spec/design-references/`, existing `lib/theme/` for comparison only.
- **Read first:** `state.md`; `spec/features.md`; `spec/architecture.md`; `lib/theme/app_theme.dart`; `lib/theme/app_colors.dart`; `lib/theme/app_spacing.dart`.
- **Blockers:** None. The product owner approved the refreshed visual system in the 2026-12-03 screen refresh; no reference images were supplied, so current Credix screens are the reference baseline.
- **Acceptance criteria:**
  - `spec/design-system.md` exists and describes the approved design rules and responsive behavior.
  - Every frontend ticket can link to at least one relevant, approved reference image or a documented screen reference set.
  - The asset paths and design rules are unambiguous; unresolved visual decisions are listed rather than guessed.

### T-003 — Implement trusted identity provisioning and role activation

- **Outcome:** A trusted backend workflow can provision roster-backed accounts and let an authorized faculty admin approve or decline pending student and faculty-advisor registrations without letting clients self-authorize.
- **Layer:** Backend.
- **Scope:** Define and implement the approved roster import/verification path, account activation, student/advisor profile creation, and advisor assignments. Reuse the existing profile and assignment constraints where possible. Add secure server-side operations and deployment/runbook notes.
- **Likely modules/files:** `supabase/migrations/`, trusted server function/workflow location selected by T-001, `supabase/README.md`.
- **Read first:** `state.md`; `spec/tech-stack.md`; `spec/architecture.md`; `spec/implementation.md`; `supabase/README.md`; existing migration in `supabase/migrations/`.
- **Blockers:** T-001 (complete). Product decisions confirmed for the pilot: an email-keyed class roster, case-insensitive college-email matching, and one named faculty department admin responsible for roster/role changes. Department and student cohort fields follow the existing backend schema. The initial faculty admin is bootstrapped once through the trusted Supabase SQL editor; routine imports use the authenticated admin RPC.
- **Acceptance criteria:**
  - Only the trusted provisioning path can assign app role, active status, department, entry type, or advisor assignment.
  - Roster matching rejects duplicates and mismatches without activating an unintended account.
  - Tests or repeatable verification steps cover valid student, valid advisor, duplicate roster identity, and unauthorized client attempts.
  - Setup and recovery steps are documented without exposing service-role secrets.
  - Pending registration read/approve/decline operations are exposed through admin-only RPCs; approval creates the role-appropriate student/advisor record and activates the matching Auth account atomically, while decline suspends it and records a reason.
- **Implementation:** `supabase/migrations/202612150001_trusted_roster_provisioning.sql` adds the private roster and authenticated, scope-checked import RPC. `supabase/README.md` documents the row contract, first-admin bootstrap, and repeatable verification cases. T-012 provides CSV/XLSX import through that RPC. Migrations are deployed, and one live pending approval has succeeded; class-list import, duplicate matching, and role/scope cases remain to be verified.

### T-004 — Deliver the student and advisor sign-in experience

- **Outcome:** Students and advisors can sign in, see an appropriate pending/active/error state, and reach only their authorized app shell.
- **Layer:** Frontend (Flutter clients only).
- **Scope:** Implement the approved sign-in, session restoration/loading, pending account, sign-out, and role-based entry presentation using a narrow auth client interface. Do not change Supabase schema or server functions.
- **Likely modules/files:** `lib/screens/auth/`, app entry/router boundaries from T-001, client auth adapter within the identity module.
- **Read first:** `state.md`; `spec/features.md`; `spec/architecture.md`; `spec/design-system.md` and referenced sign-in images; T-001 module/interface notes; T-003 auth/profile contract.
- **Blockers:** T-001 and T-002 are complete. The T-003 role/status contract is deployed, and the first pending-account approval has been exercised. Student/advisor sign-in and session restoration still need live verification.
- **Acceptance criteria:**
  - Sign-in, sign-out, session restoration, pending-account, and error/loading states match the approved references.
  - An active student/advisor is routed to the correct shell; a pending or unsupported role cannot enter protected screens.
  - Auth UI depends on the auth interface, not direct database calls from widgets.
  - No backend/schema files are changed in this ticket.

### T-005 — Complete the backend certificate submission lifecycle

- **Outcome:** An active student can securely upload an allowed certificate and create a matching submitted claim for an active academic cycle.
- **Layer:** Backend.
- **Scope:** Validate and complete upload/metadata lifecycle operations around the existing private bucket and insert policy; define duplicate/retry/error behavior and ensure object paths and metadata cannot be mismatched. Add lifecycle actions required for supported resubmission/reopening only if policy is decided.
- **Likely modules/files:** `supabase/migrations/`, trusted service/function code selected by T-001, `supabase/README.md`.
- **Read first:** `state.md`; `spec/features.md`; `spec/implementation.md`; `supabase/README.md`; existing certificate/storage policies in the migration.
- **Blockers:** T-001/T-003 are complete in code. Each student uses the active cycle mapped to their batch years; activity date must fall inside that cycle. Object paths remain immutable retry keys, and rejected claims require a new file/path. Live database/storage verification remains pending.
- **Acceptance criteria:**
  - Only active students submit claims for themselves and upload within their own UUID namespace.
  - File type and size limits match the private bucket policy (PDF/JPEG/PNG, maximum 15 MiB) and are enforced server-side/storage-side.
  - Metadata references the uploaded object and active academic cycle; failed or repeated requests have deterministic outcomes.
- `submit_certificate` checks Storage ownership, MIME, size, active student role, and exact object metadata retry before creating the claim; direct authenticated inserts are revoked.
  - Access-control verification covers another student's object/metadata access and unauthorized insert attempts.
  - No Flutter UI files are changed in this ticket.

### T-006 — Connect student certificate submission and tracking

- **Outcome:** A student can submit a certificate and see persisted claim status and review feedback in the app.
- **Layer:** Frontend (Flutter clients only).
- **Scope:** Implement file selection, upload progress/error handling, claim submission through the T-005 client contract, and status/detail display. Keep server decisions authoritative and use the existing mock path only where needed for preview compatibility.
- **Likely modules/files:** `lib/screens/student/upload_screen.dart`, `lib/screens/student/certificates_tab.dart`, `lib/screens/shared/certificate_detail_screen.dart`, claims module and client adapter.
- **Read first:** `state.md`; `spec/features.md`; `spec/architecture.md`; `spec/design-system.md` and referenced upload/list/detail images; T-001 module notes; T-005 API/storage contract.
- **Blockers:** T-001, T-002, T-004, and T-005.
- **Acceptance criteria:**
  - Upload, invalid file, too-large file, network failure, retry, pending status, and review feedback states follow approved references.
  - The client sends only user claims and file metadata; awarded points and final status come from the backend.
  - A successful submission appears in the student's list after refresh/session restoration.
  - No SQL, RPC, storage policy, or server function is changed in this ticket.

### T-007 — Deliver the backend review and points ledger workflow

- **Outcome:** Authorized advisors/admins can make scoped review decisions and the backend records status, award, decision, and audit history atomically.
- **Layer:** Backend.
- **Scope:** Validate the existing `review_certificate` RPC against confirmed rules, complete required review state transitions and point-ledger behavior, and add narrowly scoped read operations required by the review interface. Preserve transaction locking/caps and least privilege. Do not add OCR automation here.
- **Likely modules/files:** `supabase/migrations/`, trusted RPC/service code, `supabase/README.md`.
- **Read first:** `state.md`; `spec/features.md`; `spec/implementation.md`; `supabase/README.md`; existing `review_certificate` implementation and RLS policies.
- **Blockers:** T-001/T-003/T-005 are implemented in code. Rejections require a reason and do not award points; no reopen/revoke action is enabled. Admin-configured cycle rules supply correction values. Live review and ledger verification remains pending.
- **Acceptance criteria:**
  - Only the assigned advisor or appropriately scoped admin can decide on a claim.
  - Approval/correction and rejection enforce valid reason/rule/points and group/total caps.
  - Status, ledger award, review decision, and audit event succeed or fail atomically.
  - Repeat decisions and duplicate awards are safely rejected; relevant authorization and cap cases are verified.
  - No Flutter UI files are changed in this ticket.

### T-008 — Connect the advisor review workflow

- **Outcome:** Advisors can inspect their assigned review queue and submit approve/correct/reject decisions with reasons.
- **Layer:** Frontend (Flutter clients only).
- **Scope:** Replace mock-only queue/detail/action behavior with the T-007 client contract. Present server errors and refreshed status clearly. Do not implement backend decision rules.
- **Likely modules/files:** `lib/screens/advisor/review_queue_tab.dart`, `lib/screens/advisor/review_screen.dart`, certificate detail/review client adapter.
- **Read first:** `state.md`; `spec/features.md`; `spec/architecture.md`; `spec/design-system.md` and referenced advisor queue/detail images; T-001 module notes; T-007 API contract.
- **Blockers:** T-001, T-002, T-004, T-005, and T-007.
- **Acceptance criteria:**
  - Queue loading, empty, error, detail, decision confirmation, and success states follow approved references.
  - Decision actions require the inputs defined by the backend contract and show backend validation failures accessibly.
  - Updated status/points are reloaded from the backend after a successful decision.
  - No SQL, RPC, storage policy, or server function is changed in this ticket.

### T-009 — Provide scoped backend point and roster read models

- **Outcome:** Students and advisors can retrieve only the point summaries and roster records their role is allowed to see.
- **Layer:** Backend.
- **Scope:** Add efficient, scoped read operations for a student's point totals/history and an advisor's assigned student summary/detail. Derive totals from the point ledger and current cycle caps. Avoid broad unscoped endpoints.
- **Likely modules/files:** `supabase/migrations/`, backend query/RPC location from T-001.
- **Read first:** `state.md`; `spec/architecture.md`; `spec/features.md`; `spec/implementation.md`; existing RLS and point ledger schema.
- **Blockers:** T-001/T-003/T-007 are implemented in code. The live views use the fields already present in the student/advisor screens; query verification remains pending.
- **Acceptance criteria:**
  - Student queries expose only the caller's own points and claim history.
  - Advisor queries expose only students with current assignments.
  - Group and total values use ledger entries and active cycle/entry-type caps.
  - Query plans/pagination behavior are suitable for the expected roster size and are documented.
  - No Flutter UI files are changed in this ticket.

### T-010 — Connect student points and advisor roster views

- **Outcome:** Students see authoritative progress and advisors see their assigned students' current summaries.
- **Layer:** Frontend (Flutter clients only).
- **Scope:** Connect student points and advisor student list/detail screens to T-009 through the module interfaces. Keep export and admin dashboards out of this ticket.
- **Likely modules/files:** `lib/screens/student/points_tab.dart`, `lib/screens/advisor/students_tab.dart`, `lib/screens/advisor/student_detail_screen.dart`, points/roster client adapters.
- **Read first:** `state.md`; `spec/features.md`; `spec/architecture.md`; `spec/design-system.md` and referenced points/roster images; T-001 module notes; T-009 API contract.
- **Blockers:** T-001, T-002, T-004, and T-009.
- **Acceptance criteria:**
  - Student totals and group progress render from server data, including empty/loading/error states.
  - Advisor list/detail shows only scoped students and refreshes after reviews.
  - Point caps and labels are taken from returned cycle data rather than duplicated constants.
  - No backend/schema files are changed in this ticket.

### T-011 — Add scoped backend administration queries and audit reads

- **Outcome:** Admin web modules can load users, submissions, summaries, and audit history within granted role/department scope.
- **Layer:** Backend.
- **Scope:** Implement the minimum scoped read contracts needed by the approved admin screens and preserve auditor read-only behavior. Any mutation must use a trusted, auditable operation; do not grant broad table writes.
- **Likely modules/files:** `supabase/migrations/`, admin query/RPC/service location from T-001, `supabase/README.md`.
- **Read first:** `state.md`; `spec/architecture.md`; `spec/features.md`; `spec/implementation.md`; `README_ADMIN.md`; existing admin membership, RLS, and audit schema.
- **Blockers:** T-001/T-003/T-007 are implemented in code. The pilot role matrix follows `admin_memberships`: super admin and department admin can manage; auditor is read-only; reads are department-scoped except global roles. Local authorization verification remains pending.
- **Acceptance criteria:**
  - Super admin, department admin, and auditor query access matches approved scope; auditors have no mutation route.
  - User/submission/dashboard/audit responses expose only fields required by the admin UI.
  - Every supported state-changing operation uses a trusted audited backend path.
  - Authorization tests cover each admin role and cross-department access.
  - No Flutter UI files are changed in this ticket.

### T-012 — Connect the admin web dashboard and operational modules

- **Outcome:** Admin users see live, role-scoped data and clear access-denied/read-only states in the admin client.
- **Layer:** Frontend (Flutter Web only).
- **Scope:** Implement the initial admin identity approval slice against the T-003 pending-account contracts (Supabase admin sign-in, session restoration, pending queue, student/faculty-advisor approve, and decline). Continue replacing mock dashboard and other modules with T-011 contracts only as their scoped APIs are available; unsupported routes remain clearly marked unavailable.
- **Likely modules/files:** `lib/admin/admin_router.dart`, `lib/admin/screens/`, `lib/admin/data/admin_repository.dart`, admin auth/session boundaries.
- **Read first:** `state.md`; `README_ADMIN.md`; `spec/features.md`; `spec/architecture.md`; `spec/design-system.md` and referenced admin images; T-001 module notes; T-011 API contract.
- **Blockers:** T-001/T-002/T-003/T-011 are implemented in code. Admin approval, dashboard, directory/import, submissions, rulebook, academic cycles, audit, and portal queue status are wired; unsupported announcements/system settings remain unavailable. Live verification remains pending.
- **Acceptance criteria:**
  - Login/session and route guards reflect authenticated backend role/scope.
  - Dashboard and enabled modules display live scoped data with loading, empty, error, and unauthorized states consistent with references.
  - Auditor role cannot perform or access mutation actions.
  - No SQL, RPC, storage policy, or server function is changed in this ticket.

### T-013 — Define and implement trusted certificate screening

- **Outcome:** Submitted claims can receive traceable extraction results and deterministic flags for advisor review.
- **Layer:** Backend/service.
- **Scope:** Define supported document extraction, confidence/flag policy, retry and failure handling, and implement processing as a trusted service. Automated screening must not bypass the reviewed point-award workflow.
- **Likely modules/files:** trusted processing service, `supabase/` schema/functions, `supabase/README.md`.
- **Read first:** `state.md`; `spec/features.md`; `spec/implementation.md`; current extraction fields and certificate statuses in migration.
- **Blockers:** Safe manual-review-only queue/result contracts are implemented. Activating extraction requires an approved OCR provider and retention policy. Initial safe confidence threshold is 0.95; automatic approval is disabled.
- **Acceptance criteria:**
  - Processing records extraction output/confidence and traceable result/error states.
  - The policy routes uncertain/mismatched claims to review and cannot award points outside an explicitly authorized backend path.
  - Retry/idempotency and unsupported/corrupt files are handled deterministically.
  - Provider credentials and document contents are not exposed in client code or logs.
  - No Flutter UI files are changed in this ticket.

### T-014 — Implement academic portal synchronization

- **Outcome:** Approved point records can be synchronized to the institution's academic portal with reconciliation and visible outcomes.
- **Layer:** Backend/integration service.
- **Scope:** Implement the external portal adapter, durable sync state, retry/reconciliation, and audit trail behind a trusted service. Do not put portal credentials or authoritative point logic in Flutter.
- **Likely modules/files:** trusted integration service, backend schema/RPCs, operations documentation.
- **Read first:** `state.md`; `spec/features.md`; `spec/implementation.md`; `supabase/README.md`; point ledger and audit schema.
- **Blockers:** Durable award outbox, service-only result contract, and admin status read are implemented. Sending requires portal API documentation, a process owner, data mapping, credentials, and an idempotency/reconciliation contract.
- **Acceptance criteria:**
  - Only eligible, approved ledger data is sent using a least-privilege credential held server-side.
  - Each sync attempt and outcome is traceable and safe to retry without duplicate portal awards.
  - Failures can be reconciled and surfaced to authorized operators.
  - No Flutter UI or client credential changes are made in this ticket.

### T-015 — Connect advisor analytics and spreadsheet export to live roster data

- **Outcome:** Advisors see scoped roster metrics and can save a real Excel workbook from assigned student and points data.
- **Layer:** Frontend (student/advisor Flutter app only).
- **Scope:** Replace sample-only analytics and the placeholder roster export in the live advisor experience with the existing advisor-scoped roster RPC. Paginate through the full assigned roster and save an `.xlsx` file on supported mobile and web platforms. Keep demo data visibly marked in demo mode. Do not simulate portal delivery in a live session while T-014 is blocked.
- **Likely modules/files:** `lib/screens/advisor/export_tab.dart`, `lib/modules/claims/supabase_credix_repository.dart`, `spec/features.md`, `spec/architecture.md`.
- **Read first:** `state.md`; `spec/features.md`; `spec/architecture.md`; `spec/implementation.md`; the T-009 advisor roster contract and current advisor export screen.
- **Blockers:** T-009/T-010 roster reads are implemented. Live student values are limited to active advisor assignments; no new database contract is required. T-014's portal API contract remains blocked and must not be represented as a real sync.
- **Acceptance criteria:**
  - Live roster totals and metrics derive only from the authenticated advisor's scoped roster data.
  - XLSX export includes assigned student name, roll number, department, cohort, entry type, points, and applicable cap; pagination includes the complete roster.
  - The workbook can be saved from Android and Flutter Web, with clear handling for empty rosters, cancellation, and failures.
  - A live session never reports that points were sent to the academic portal; demo mode labels its sample behavior clearly.
  - No backend/schema files are changed in this ticket.

### T-016 — Manage student-to-advisor assignments and show the relationship

- **Outcome:** An authorized department admin can assign or reassign an active student to an active Faculty Advisor in the same department. Students can see their assigned FA, and pending certificates from assigned students appear in that FA's review queue.
- **Layer:** Backend and Flutter clients; assignment authorization and audit remain server-side.
- **Scope:** Add audited admin RPCs to list eligible FAs and manage one current student assignment; expose current FA details in the admin user directory; add a direct assignment control for each student; show the current assigned FA or missing-assignment guidance in the student's certificate view. Preserve the existing roster `advisor_email` import path.
- **Likely modules/files:** `supabase/migrations/`, `lib/admin/data/supabase_admin_repository.dart`, `lib/admin/screens/live_admin_data_screen.dart`, `lib/modules/claims/supabase_credix_repository.dart`, `lib/screens/student/certificates_tab.dart`, `supabase/README.md`, `spec/features.md`, `spec/implementation.md`.
- **Read first:** `state.md`; `spec/features.md`; `spec/architecture.md`; `spec/implementation.md`; `supabase/README.md`; existing roster import and advisor queue contracts.
- **Blockers:** T-003 trusted role provisioning and the assigned-advisor queue are implemented, and migration `202612220001` is applied to the linked Supabase project. At least one active FA must be provisioned in the department before a student can be assigned; role/scope, queue visibility, and file-access behavior still need live verification.
- **Acceptance criteria:**
  - Department admins can assign, change, or remove a student's current FA; auditors and out-of-scope admins cannot mutate assignments.
  - The RPC rejects inactive advisors and advisors from another department, serializes per-student updates, and records an audit event.
  - The admin directory shows the current FA; the student sees assigned FA identity or clear missing-assignment guidance.
  - Assigning an FA makes that student's pending and flagged claims visible only in the assigned FA's scoped queue; advisor file access remains protected by the assignment check.
  - Existing roster imports with `advisor_email` continue to assign students.

## Completion and handoff

After completing a ticket, update its status, owner/session, completion date, and handoff notes in `state.md`. Add or update the relevant specs/API contract before dependent tickets start. Keep scope changes visible in both this plan and the ledger. Do not mark work done solely because a screen or schema object exists; verify the ticket's acceptance criteria against the integrated behavior.
