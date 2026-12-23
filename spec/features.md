# CREDIX Features

This document records the intended product behavior and distinguishes it from the current demo implementation.

## Student

- Register or sign in, with account identity and institutional roster details.
- Select a certificate file (PDF, JPG, or PNG) and submit an activity claim.
- View claim details, status, rejection reason, and extracted fields when available.
- View overall and Group I/II/III point totals and progress toward the applicable limits.
- Manage account information and sign out.

**Current state:** Supabase Auth and pending-account handling use the identity repository. With Supabase configured and migrations applied, students can upload a private certificate, track database status/review feedback, view current-cycle ledger totals, and see their assigned FA or guidance to request an assignment. Without configuration, the sample sign-in/data remain available. Profile editing and downloadable reports are not connected.

## Advisor

- View a review queue and inspect flagged or pending submissions.
- Approve, correct and approve, or reject a claim with a reason.
- Browse student records and individual point summaries.
- Export student/point information to an Excel-compatible file and simulate academic portal sync.

**Current state:** With Supabase configured, advisors see their assigned claims and student roster, can inspect private certificate files, and can approve/correct/reject through the audited review RPC. Points and roster detail come from scoped backend reads. Advisor analytics and XLSX roster export now use the paginated, assignment-scoped roster; runtime export verification remains pending. Every claim waits for advisor review; screening and portal sending are not active.

## Administration

- View department and submission summary metrics.
- Navigate user, submission, rulebook, audit, reporting, detection-settings, announcement, academic-year, and system-settings areas.
- Support super-admin, department-admin, and read-only auditor roles.

**Current state:** The separate admin Flutter Web app uses Supabase administrator sign-in and pending-registration approval. When configured and migrated, the dashboard, active account directory and roster import, student-to-FA assignment management, submissions, activity rules, academic cycles, audit log, and portal-sync queue use scoped backend APIs. Announcements and system settings are unavailable. Auditors are read-only. T-016's migration is applied; live assignment and scope verification remains pending.

## Automated screening

New certificates receive a screening-queue record, but the queue waits for a trusted provider and retention policy. No provider downloads or processes files, and auto-approval is disabled. If a trusted processor is later configured, low/missing confidence is flagged at the safe initial 0.95 threshold; every claim still requires advisor review.

## Point rules

The demo product describes three activity groups with a regular-student maximum of 40 points per group and 120 total. The SQL foundation models academic cycles and separate regular/lateral-entry caps (defaults: 120 total/40 per group and 90 total/30 per group). The admin configures the institution's actual active cycle/rules; point totals and caps come from the server, not client constants.

## Backend safeguards in the foundation

- New Auth users default to pending role/status; trusted provisioning assigns roles and activates accounts.
- Students may submit their own certificate metadata and upload within their UUID-scoped folder.
- Review writes, point awards, and audit entries are restricted to backend-controlled paths.
- The review RPC validates role/scope, active rules, duplicate awards, and group/overall point caps.
- Certificate files are private and limited to PDF/JPEG/PNG with a 15 MiB object-size cap.
- Metadata submission is routed through `submit_certificate`, which checks student ownership, storage-object ownership/metadata, MIME/size, and active-cycle dates. Exact retries return the original claim.
- Scoped student/advisor/admin read RPCs return points, rosters, dashboard data, and audit history. Direct client review/point/audit writes remain unavailable.
- Awarded ledger entries create a durable portal outbox row. It waits for configuration and sends no data until an approved server adapter exists.
