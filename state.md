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

**Phase 0 — Foundation and product decisions.** T-001 and T-002 are complete: the app boundaries and approved visual system are documented. Backend integration work can proceed by dependency; frontend feature tickets still require their backend/interface blockers to be resolved.

## Ticket status

Statuses: `Not started`, `In progress`, `Blocked`, `Done`.

| Ticket | Short title | Status | Owner / session | Blockers | Last update |
| --- | --- | --- | --- | --- | --- |
| T-001 | Establish scaffolding and module boundaries | Done | Codex session | None | 2026-12-03 |
| T-002 | Approve design spec and image references | Done | Codex session | None; product owner approved a new visual direction in the screen refresh request | 2026-12-03 |
| T-003 | Trusted identity provisioning | Blocked | Codex session | Roster source/schema, identity matching rule, and authorized provisioning operator/process not yet confirmed | 2026-12-15 |
| T-004 | Student/advisor sign-in experience | Not started | — | T-001, T-002, T-003 | 2026-12-03 |
| T-005 | Backend certificate submission lifecycle | Not started | — | T-001, T-003; cycle and duplicate policy | 2026-12-03 |
| T-006 | Student certificate submission/tracking UI | Not started | — | T-001, T-002, T-004, T-005 | 2026-12-03 |
| T-007 | Backend review and points ledger | Not started | — | T-001, T-003, T-005; activity/review rules | 2026-12-03 |
| T-008 | Advisor review UI | Not started | — | T-001, T-002, T-004, T-005, T-007 | 2026-12-03 |
| T-009 | Scoped points and roster backend reads | Not started | — | T-001, T-003, T-007; view fields | 2026-12-03 |
| T-010 | Student points/advisor roster UI | Not started | — | T-001, T-002, T-004, T-009 | 2026-12-03 |
| T-011 | Scoped admin backend queries | Not started | — | T-001, T-003, T-007; module/role matrix | 2026-12-03 |
| T-012 | Admin web data integration | Not started | — | T-001, T-002, T-003, T-011; role/module matrix | 2026-12-03 |
| T-013 | Trusted certificate screening | Not started | — | T-001, T-005, T-007; provider and policy decisions | 2026-12-03 |
| T-014 | Academic portal synchronization | Not started | — | T-001, T-007, T-009; portal API and owner | 2026-12-03 |

## Handoff notes and known risks

- Flutter screens currently use mock/local behavior; the SQL foundation is not wired into the clients.
- Existing Supabase migration includes role/profile scope, RLS, private certificate storage, and a review RPC. It does not implement roster provisioning, OCR, client connectivity, admin queries, or portal sync.
- No screen-reference images were supplied. The product owner approved a new written visual system in `spec/design-system.md` for the current presentation refresh.
- Product decisions still needed include the institutional roster/provisioning process, active-cycle and duplicate-claim policy, activity rule catalog, review correction/reopen policy, OCR provider/thresholds, initial admin role-to-module matrix, and portal integration contract.
- Repository status already showed changes in `lib/admin/screens/admin_shell.dart`, `lib/admin/screens/dashboard_screen.dart`, `lib/admin/screens/module_screen.dart`, `pubspec.yaml`, `pubspec.lock`, and untracked `spec/` and `supabase/` content. Treat these as existing work; inspect before modifying and do not overwrite or discard them without explicit direction.
- T-001 handoff: confirmed the existing `lib/main.dart` and `lib/main_admin.dart` entry points, preserved the existing `flutter_lints` configuration, and documented module ownership, interface responsibilities, dependency rules, target layout, and legacy mock-data seams in `spec/architecture.md`. Updated T-001 acceptance criteria in `implementation-plan.md` to make its foundation scope explicit. No application code or existing user changes were modified; legacy mock imports are scheduled for their feature tickets.
- 2026-12-03 screen refresh: product owner explicitly requested a redesigned, polished app UI and approved establishing a refreshed Credix visual system. Added `spec/design-system.md`; T-002 is complete. Implemented a presentation-only refresh across the shared theme, student/advisor navigation, student certificate and points views, advisor queue/roster, and authentication screens. Existing mock behavior remains in place; backend feature tickets remain outstanding. Pre-existing admin screen modifications were preserved.
- 2026-12-15 T-003 readiness check: T-001 is complete, but T-003 remains blocked in Phase 0. Reviewed the implementation plan, state ledger, identity/architecture specs, backend README, and existing migration; none defines the institutional roster source/schema, identity matching rule, or authorized provisioning operator/process. No provisioning code or migration was added because those choices define the trust boundary and cannot safely be inferred. Required handoff from product/institution: (1) roster source and authoritative fields/schema, (2) exact match key and duplicate/mismatch handling, and (3) who may initiate provisioning and through what authenticated/operational process. Once supplied, resume T-003 with transactional provisioning and verification against student, advisor, duplicate, mismatch, and unauthorized-client cases.
- Current handoff: T-001 and T-002 complete. T-003 is blocked pending the roster and provisioning decisions recorded above; other backend tickets inherit T-003 as a dependency.
