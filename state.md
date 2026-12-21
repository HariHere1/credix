# CREDIX Agent State Ledger

> **Read this file before opening implementation files or editing code.** It is the shared handoff ledger for agents working in separate chat sessions. Then read the linked plan and only the ticket's required specs. Claim one ticket before work; confirm its blockers are cleared; update this ledger before ending the session.

## Project snapshot

- **Project:** CREDIX college activity point allocation system.
- **Repository:** Flutter student/advisor app, separate Flutter Web admin app, and initial Supabase/Postgres backend foundation.
- **Snapshot date:** 2026-12-19.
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

**Phase 2 — Certificate submission, review, points, and admin operations.** T-001 and T-002 are complete. Identity/provisioning and the core live workflows now have backend and Flutter implementations. Supabase migration verification remains outstanding; institution-specific cycle dates and rules must be entered by the faculty administrator.

## Ticket status

Statuses: `Not started`, `In progress`, `Blocked`, `Done`.

| Ticket | Short title | Status | Owner / session | Blockers | Last update |
| --- | --- | --- | --- | --- | --- |
| T-001 | Establish scaffolding and module boundaries | Done | Codex session | None | 2026-12-03 |
| T-002 | Approve design spec and image references | Done | Codex session | None; product owner approved a new visual direction in the screen refresh request | 2026-12-03 |
| T-003 | Trusted identity provisioning | In progress | Codex session | Code and admin class-list import implemented; migration/live verification pending | 2026-12-19 |
| T-004 | Student/advisor sign-in experience | In progress | Codex session | Code implemented; local Supabase sign-in/session verification pending | 2026-12-19 |
| T-005 | Backend certificate submission lifecycle | In progress | Codex session | Migration implemented; local database/storage verification pending | 2026-12-19 |
| T-006 | Student certificate submission/tracking UI | In progress | Codex session | Supabase upload/tracking path implemented; live verification pending | 2026-12-19 |
| T-007 | Backend review and points ledger | In progress | Codex session | Atomic decision RPC and assigned-advisor queue implemented; local verification pending | 2026-12-19 |
| T-008 | Advisor review UI | In progress | Codex session | Live queue, private document access, and decision UI implemented; live verification pending | 2026-12-19 |
| T-009 | Scoped points and roster backend reads | In progress | Codex session | Scoped summary/detail RPCs implemented; query verification pending | 2026-12-19 |
| T-010 | Student points/advisor roster UI | In progress | Codex session | Live points and assigned roster/detail screens implemented; live verification pending | 2026-12-19 |
| T-011 | Scoped admin backend queries | In progress | Codex session | Scoped dashboard/user/submission/audit/configuration RPCs implemented; role verification pending | 2026-12-19 |
| T-012 | Admin web data integration | In progress | Codex session | Live dashboard, directory/import, submissions, rules, cycles, audit, and sync status implemented; live verification pending | 2026-12-19 |
| T-013 | Trusted certificate screening | Blocked | Codex session | Safe queue/result contract implemented; approved OCR provider and document-retention policy required | 2026-12-19 |
| T-014 | Academic portal synchronization | Blocked | Codex session | Durable award outbox/status UI implemented; portal API, owner, mapping, credentials, and idempotency contract required | 2026-12-19 |

## Handoff notes and known risks

- Supabase config enables live student uploads/status, advisor review, student points, advisor roster, and scoped admin data. Without config, the demo path remains available. Advisor export is still demo-only.
- New migrations add submission/idempotency validation, scoped reads, academic configuration, admin queries, a waiting-only screening queue, and an award portal outbox. As of 2026-12-21, all nine current migration files have been applied to the linked Supabase project and the CLI reports matching local and remote versions.
- No screen-reference images were supplied. The product owner approved a new written visual system in `spec/design-system.md` for the current presentation refresh.
- Safe defaults are recorded below: one active cycle/date range, exact retries by immutable object path, rejected claims require a new submission, an advisor decision is required for every award, existing regular/lateral caps apply, and admin scope follows `admin_memberships`. The institution's actual cycle dates and approved activity catalog are entered in the admin panel.
- T-001 handoff: confirmed the existing `lib/main.dart` and `lib/main_admin.dart` entry points, preserved the existing `flutter_lints` configuration, and documented module ownership, interface responsibilities, dependency rules, target layout, and legacy mock-data seams in `spec/architecture.md`. Updated T-001 acceptance criteria in `implementation-plan.md` to make its foundation scope explicit. No application code or existing user changes were modified; legacy mock imports are scheduled for their feature tickets.
- 2026-12-03 screen refresh: product owner explicitly requested a redesigned, polished app UI and approved establishing a refreshed Credix visual system. Added `spec/design-system.md`; T-002 is complete. Implemented a presentation-only refresh across the shared theme, student/advisor navigation, student certificate and points views, advisor queue/roster, and authentication screens. Existing mock behavior remains in place; backend feature tickets remain outstanding. Pre-existing admin screen modifications were preserved.
- 2026-12-15 T-003 decisions: product owner selected a single-class roster document, college email as its matching key, and one named faculty member (the product owner) responsible for roster and role changes. Admin accounts are individual; no shared credentials. Pilot admin scope is `department_admin` for the class department.
- 2026-12-15 T-003 implementation: added `supabase/migrations/202612150001_trusted_roster_provisioning.sql` with a private email-keyed roster, authenticated transactional provisioning RPC, self-read profile policy, pending-account queue, approve operation, and audited decline operation. Approval verifies the caller's admin role and department scope, then activates the Auth-backed profile and creates the student record atomically. Database migration execution remains outstanding.
- 2026-12-15 T-004 implementation: added identity account model, auth repository interface, Supabase/mock implementations, session restoration, role/status routing, pending/suspended states, sign-out, and college-email registration/sign-in.
- 2026-12-19 T-003/T-012: added live CSV/XLSX class-list import, scoped active account directory, pending approval, dashboard, submission list, activity-rule and cycle editing, audit log, and portal queue status. Supported writes use audited backend RPCs; auditor controls are read-only.
- 2026-12-19 T-005–T-010: added student-owned upload and exact retry, claim tracking, assigned-advisor queue and review UI, point awards, student points, and advisor roster/detail screens. `flutter analyze` reports no issues.
- 2026-12-19 T-013/T-014: added safe disabled integration boundaries. Claims always stay in manual advisor review; screening waits for a provider, and portal award rows wait for configuration with no outbound requests.
- Current handoff: implementation code is present for all tickets that can be completed from this repository context. T-003–T-012 remain In progress until exercised against Supabase. T-013/T-014 remain Blocked on external provider/portal contracts. Demo mode remains available without Supabase settings.
- 2026-12-19 full-ticket implementation pass: product owner authorized proceeding without further questions. For unresolved business rules, use conservative defaults: one active academic cycle with activity dates inside its range; unique immutable upload paths with exact-repeat idempotency; rejected claims do not award points and require a new claim; all submitted claims stay in advisor review (no automated approval); existing cycle-specific regular/lateral caps apply; admin scope follows `admin_memberships`. T-013 and T-014 receive safe processing/outbox contracts but remain blocked from external processing/sending because there is no approved provider or academic-portal connection contract/credential in the repository.
- 2026-12-19 final review: advisor and admin claim screens now load activity rules from the claim's original academic cycle, including claims reviewed after a new cycle starts. Direct certificate metadata insertion is revoked at both table and column privilege levels. `flutter analyze` and `git diff --check` are clean. Supabase migration lint could not connect because the local database is not running; T-003–T-012 therefore remain In progress until migrations and live workflows are verified in Supabase.
- 2026-12-20 faculty admin setup: added `supabase/bootstrap_faculty_admin.sql`, a one-time guarded SQL Editor script that creates the pilot department, activates a pre-registered pending faculty account as department admin, and records the bootstrap in the audit log. The script has not been run because the profile lookup for the configured faculty email returned no rows; the account must first be registered in the connected app. T-003 remains In progress until live activation is verified.
- 2026-12-20 bootstrap script correction: validation now checks for the generic `replace_with_` marker instead of comparing against editable values, so replacing the three settings does not make the guard reject them. Personal values pasted into the local template were removed.
- 2026-12-20 bootstrap precheck: the faculty bootstrap now verifies that the base CREDIX tables exist and reports an actionable migration/setup error instead of failing at the first missing table. The original `public.departments` error was resolved by applying the migrations to the linked Supabase project.
- 2026-12-21 migration deployment: marked the empty remote-only migration `20261220054723` reverted, previewed the nine local migrations, applied them to the linked Supabase project, and verified all nine versions appear in both local and remote migration history. No end-to-end application workflow has yet been verified against this project.
- 2026-12-21 admin launch path: added a Windows `run_admin.bat` launcher and ignored local Supabase settings file. The faculty can start the admin Flutter Web app in Zen Browser from the project folder with the same URL and publishable key used by the student APK.
- 2026-12-21 signup connectivity: the Supabase host embedded in the reported APK did not match the active linked project's URL in `supabase.local.json`; the failed signup never reached Supabase Auth. Added friendly network-error messages to student/admin auth, added `build_student_apk.bat` using the shared config, and built a new release APK. Faculty registration and admin bootstrap remain pending.
- 2026-12-21 Android release permission: added `android.permission.INTERNET` to the main Android manifest; it was previously present only in debug/profile manifests. Verified the configured Supabase URL matches the linked active project and resolves from the workspace, then rebuilt `app-release.apk` with the shared Supabase settings.
- 2026-12-21 first live approval: a real student pending request appeared in the admin queue and was approved successfully. This verifies the pending queue and one approval path; student sign-in after approval, certificate upload/review, points, and live spreadsheet import/export remain to be verified.
