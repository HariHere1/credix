# Activity Points

A Flutter mobile app for a college **activity point allocation system**. Students upload certificates to claim activity points; faculty advisors review flagged submissions, approve/correct/reject them, and sync points to the academic portal. UI-only build with hardcoded mock data (no backend).

## Objectives

- **Digitize activity-point claims**: let students submit certificates (PDF/JPG/PNG) straight from the app and track their status.
- **Automate first-pass screening**: simulate OCR extraction and auto-approve high-confidence certificates, while flagging low-confidence or mismatched ones for review.
- **Give advisors a clear review workflow**: a queue grouped by flag reason, with Approve / Correct & Approve / Reject actions and rejection reasons visible to students.
- **Make progress visible**: per-student total and group-wise point totals (Group I/II/III, max 40 each, 120 total) with animated progress.
- **Track and export**: a student directory with points, plus Excel-style export and portal-sync simulation.
- **Keep it accessible**: a restrained monochrome dark UI, DM Sans typography, section-based layouts, and friendly empty states.

## Roles

- **Student** — Certificates, Points, Account.
- **Advisor** — Review Queue, Students, Export, Account.

## Getting Started

Provide the Supabase project URL and **publishable key** when launching the app:

```powershell
flutter run --dart-define='SUPABASE_URL=https://YOUR_PROJECT.supabase.co' --dart-define='SUPABASE_PUBLISHABLE_KEY=YOUR_PUBLISHABLE_KEY'
```

Find both values in the Supabase dashboard under **Project Settings → API Keys**. The publishable key is intended for client apps; never use the `service_role` secret key here. The app will stop at startup with a configuration message if either value is missing.

```powershell
flutter pub get
flutter run --dart-define='SUPABASE_URL=https://YOUR_PROJECT.supabase.co' --dart-define='SUPABASE_PUBLISHABLE_KEY=YOUR_PUBLISHABLE_KEY'
```

Use the same two `--dart-define` values when building, for example:

```powershell
flutter build windows --dart-define='SUPABASE_URL=https://YOUR_PROJECT.supabase.co' --dart-define='SUPABASE_PUBLISHABLE_KEY=YOUR_PUBLISHABLE_KEY'
```

Verify with:

```powershell
flutter analyze
```

