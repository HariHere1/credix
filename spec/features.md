# CREDIX Features

This document records the intended product behavior and distinguishes it from the current demo implementation.

## Student

- Register or sign in, with account identity and institutional roster details.
- Select a certificate file (PDF, JPG, or PNG) and submit an activity claim.
- View claim details, status, rejection reason, and extracted fields when available.
- View overall and Group I/II/III point totals and progress toward the applicable limits.
- Manage account information and sign out.

**Current state:** Login, registration, certificate, points, and account screens exist. They use mock/local behavior. The UI models support claim status, activity group, extracted fields, points, and rejection/flag reasons. Production authentication, upload persistence, and server-backed totals are not connected.

## Advisor

- View a review queue and inspect flagged or pending submissions.
- Approve, correct and approve, or reject a claim with a reason.
- Browse student records and individual point summaries.
- Export student/point information to an Excel-compatible file and simulate academic portal sync.

**Current state:** Advisor screens and a mock dataset exist. Review decisions, exported data, and portal sync are not connected to a production service. The current backend RPC supports approved, corrected, and rejected decisions; portal synchronization is not implemented in the migration.

## Administration

- View department and submission summary metrics.
- Navigate user, submission, rulebook, audit, reporting, detection-settings, announcement, academic-year, and system-settings areas.
- Support super-admin, department-admin, and read-only auditor roles.

**Current state:** A separate admin Flutter Web entry point and routes exist. The login is a demo flow accepting non-empty credentials and a chosen role. Dashboard data comes from a mock repository. Audit service and models are present, but there is no connected backend or persistent admin workflow.

## Automated screening

The product concept includes simulated OCR extraction, confidence-based first-pass approval, and flagging for advisor review. The current SQL foundation stores extraction fields/confidence and flags, but the Flutter app does not connect to an OCR/detection service and the migration does not implement OCR processing. Treat automated screening as planned functionality until a trusted processing service and policy are implemented.

## Point rules

The demo product describes three activity groups with a regular-student maximum of 40 points per group and 120 total. The SQL foundation additionally models academic cycles and separate regular/lateral-entry caps (defaults: 120 total/40 per group and 90 total/30 per group). Production limits should come from the active academic cycle and student entry type, not hardcoded client assumptions.

## Backend safeguards in the foundation

- New Auth users default to pending role/status; trusted provisioning assigns roles and activates accounts.
- Students may submit their own certificate metadata and upload within their UUID-scoped folder.
- Review writes, point awards, and audit entries are restricted to backend-controlled paths.
- The review RPC validates role/scope, active rules, duplicate awards, and group/overall point caps.
- Certificate files are private and limited to PDF/JPEG/PNG with a 15 MiB object-size cap.
