# CREDIX Agent State Ledger

> **Read this file before opening implementation files or editing code.** It is the shared handoff ledger for agents working in separate chat sessions. Then read the linked plan and only the ticket's required specs. Claim one ticket before work; confirm its blockers are cleared; update this ledger before ending the session.

## Project snapshot

- **Project:** CREDIX college activity point allocation system.
- **Repository:** Flutter student/advisor app, separate Flutter Web admin app, and initial Supabase/Postgres backend foundation.
- **Snapshot date:** 2026-12-03.
- **Plan:** [`implementation-plan.md`](implementation-plan.md).
- **Core specs:** [`spec/tech-stack.md`](spec/tech-stack.md), [`spec/architecture.md`](spec/architecture.md), [`spec/features.md`](spec/features.md), [`spec/implementation.md`](spec/implementation.md).
- **Backend guidance:** [`supabase/README.md`](supabase/README.md).
- **Frontend design inputs:** `spec/design-system.md` records the refreshed visual system approved by the product owner on 2026-12-03. No reference image set was supplied; the app screens are the implementation reference.

## How to use this ledger

1. Read `implementation-plan.md` and select one ticket whose blockers are clear.
2. Before editing, set the ticket to **In progress**, add your agent/chat identifier and start date, and state your intended scope. Do not claim a ticket already owned by another active session.
3. If a prerequisite or product decision is missing, set **Blocked**, record the exact missing artifact/decision and who can provide it, and continue only with independent, unblocked work.
4. Keep frontend and backend implementation in separate tickets. Every frontend ticket requires the approved design spec and references listed in its plan entry.
5. At handoff, update status, owner/session, last update, and concise notes on files changed, acceptance criteria checked, remaining risks, and the next unblocked ticket. Do not mark a ticket done without evidence against its acceptance criteria.
6. This is a coordination ledger, not a file lock. If two sessions claim the same ticket, preserve both claims in the notes and resolve ownership explicitly.

## Current phase

**Phase 1 — Identity and account access.** T-001 and T-002 are complete. T-003 now includes the pending-registration approval backend, T-004 connects student/advisor authentication, and the first T-012 admin slice connects faculty sign-in and approvals. Local Supabase verification remains outstanding.

## Ticket status

Statuses: `Not started`, `In progress`, `Blocked`, `Done`.

| Ticket | Short title | Status | Owner / session | Blockers | Last update |
| --- | --- | --- | --- | --- | --- |
| T-001 | Establish scaffolding and module boundaries | Done | Codex session | None | 2026-12-03 |
| T-002 | Approve design spec and image references | Done | Codex session | None; product owner approved a new visual direction in the screen refresh request | 2026-12-03 |
| T-003 | Trusted identity provisioning | In progress | Codex session | Pilot decisions confirmed; migration verification pending | 2026-12-15 |
| T-004 | Student/advisor sign-in experience | In progress | Codex session | T-001/T-002 complete; local Supabase sign-in verification pending | 2026-12-15 |
| T-005 | Backend certificate submission lifecycle | Not started | — | T-001, T-003; cycle and duplicate policy | 2026-12-03 |
| T-006 | Student certificate submission/tracking UI | Not started | — | T-001, T-002, T-004, T-005 | 2026-12-03 |
| T-007 | Backend review and points ledger | Not started | — | T-001, T-003, T-005; activity/review rules | 2026-12-03 |
| T-008 | Advisor review UI | Not started | — | T-001, T-002, T-004, T-005, T-007 | 2026-12-03 |
| T-009 | Scoped points and roster backend reads | Not started | — | T-001, T-003, T-007; view fields | 2026-12-03 |
| T-010 | Student points/advisor roster UI | Not started | — | T-001, T-002, T-004, T-009 | 2026-12-03 |
| T-011 | Scoped admin backend queries | Not started | — | T-001, T-003, T-007; module/role matrix | 2026-12-03 |
| T-012 | Admin web data integration | In progress | Codex session | Identity approval slice uses T-003 contracts; other modules remain blocked on T-011/role matrix | 2026-12-15 |
| T-013 | Trusted certificate screening | Not started | — | T-001, T-005, T-007; provider and policy decisions | 2026-12-03 |
| T-014 | Academic portal synchronization | Not started | — | T-001, T-007, T-009; portal API and owner | 2026-12-03 |

## Handoff notes and known risks

- Student/advisor sign-in can use Supabase Auth/profile loading when project settings are supplied; without settings, mock sign-in remains available. Certificate, points, advisor, and admin feature data remain mock/local behavior.
- Supabase migrations include role/profile scope, RLS, private certificate storage, a review RPC, and the pending-account approval/provisioning contract. OCR, claim/points client connectivity, broader admin queries, and portal sync remain outstanding.
- No screen-reference images were supplied. The product owner approved a new written visual system in `spec/design-system.md` for the current presentation refresh.
- Product decisions still needed include active-cycle and duplicate-claim policy, activity rule catalog, review correction/reopen policy, OCR provider/thresholds, initial admin role-to-module matrix, and portal integration contract. Pilot identity decisions are recorded below.
- Repository status already showed changes in `lib/admin/screens/admin_shell.dart`, `lib/admin/screens/dashboard_screen.dart`, `lib/admin/screens/module_screen.dart`, `pubspec.yaml`, `pubspec.lock`, and untracked `spec/` and `supabase/` content. Treat these as existing work; inspect before modifying and do not overwrite or discard them without explicit direction.
- T-001 handoff: confirmed the existing `lib/main.dart` and `lib/main_admin.dart` entry points, preserved the existing `flutter_lints` configuration, and documented module ownership, interface responsibilities, dependency rules, target layout, and legacy mock-data seams in `spec/architecture.md`. Updated T-001 acceptance criteria in `implementation-plan.md` to make its foundation scope explicit. No application code or existing user changes were modified; legacy mock imports are scheduled for their feature tickets.
- 2026-12-03 screen refresh: product owner explicitly requested a redesigned, polished app UI and approved establishing a refreshed Credix visual system. Added `spec/design-system.md`; T-002 is complete. Implemented a presentation-only refresh across the shared theme, student/advisor navigation, student certificate and points views, advisor queue/roster, and authentication screens. Existing mock behavior remains in place; backend feature tickets remain outstanding. Pre-existing admin screen modifications were preserved.
- 2026-12-15 T-003 decisions: product owner selected a single-class roster document, college email as its matching key, and one named faculty member (the product owner) responsible for roster and role changes. Admin accounts are individual; no shared credentials. Pilot admin scope is `department_admin` for the class department.
- 2026-12-15 T-003 implementation: added `supabase/migrations/202612150001_trusted_roster_provisioning.sql` with a private email-keyed roster, authenticated transactional provisioning RPC, self-read profile policy, pending-account queue, approve operation, and audited decline operation. Approval verifies the caller's admin role and department scope, then activates the Auth-backed profile and creates the student record atomically. Database migration execution remains outstanding.
- 2026-12-15 T-004 implementation: added the identity account model, auth repository interface, Supabase and mock implementations, session restoration gate, role/status routing, pending/suspended states, sign-out callbacks, and college-email registration/sign-in. Supabase-configured sessions show a notice that feature screens still use sample data. Auth screens now use the identity boundary rather than direct data/database access. No tests/analyzer were run; `dart format` did not complete in this environment.
- 2026-12-15 T-012 first slice: added Supabase administrator sign-in/session restoration, a Pending Approvals route/screen, and approve/decline UI using the T-003 RPCs. Approval asks the faculty admin for the official student ID, class/department and cohort fields before activation. Other admin modules remain demo-only.
- Current handoff: T-003, T-004, and the T-012 identity approval slice remain In progress pending local migration application and live verification. The no-config demo paths remain available.
