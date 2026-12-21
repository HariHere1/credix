# Activity Points

A Flutter mobile app and separate admin website for a college **activity point allocation system**. With Supabase configured and the migrations applied, students can submit certificates, advisors can review them, points and assigned-student lists are loaded from the database, and administrators can manage class access, academic cycles, and activity rules. Without Supabase settings, the sample sign-in and demo records remain available.

## Objectives

- **Digitize activity-point claims**: let students submit certificates (PDF/JPG/PNG) straight from the app and track their status.
- **Screen certificates safely**: screening is reserved for a future trusted provider. Current submissions always wait for advisor review; no automatic point approval is enabled.
- **Give advisors a clear review workflow**: flagged claims appear first, with Approve / Correct & Approve / Reject actions and review feedback visible to students.
- **Make progress visible**: per-student total and group-wise point totals use the active cycle limits for regular and lateral-entry students.
- **Track progress**: students and advisors see scoped, database-backed points and roster information.
- **Keep it accessible**: a restrained monochrome dark UI, DM Sans typography, section-based layouts, and friendly empty states.

## Roles

- **Student** — Certificates, Points, Account.
- **Advisor** — Review Queue, Students, Export, Account.

- **Faculty admin**: Pending Approvals, Users, Submissions, Rulebook, Academic Year, Audit Log, and Portal Sync status.

## Getting Started

Without Supabase settings, the app runs with the local demo accounts. To use Supabase authentication, copy `supabase.local.json.example` to `supabase.local.json` and enter the project's URL and **publishable key**. This file is ignored by Git. Use the same file for the student and admin apps:

```powershell
flutter run --dart-define-from-file=supabase.local.json
```

Find both values in the Supabase dashboard under **Project Settings → API Keys**. The publishable key is intended for client apps; never use the `service_role` secret key here. With both values set, the app uses Supabase Auth and the account role/status in `public.profiles`; without them, the mock sign-in flow remains available for demos.

Demo sign-in: `alex.j@college.edu` / `student123` or `tinu.thomas@college.edu` / `advisor123`.

To connect the live workflows locally, start Supabase and apply the migrations:

```powershell
supabase start
supabase db reset
```

Create the named faculty administrator as described in [`supabase/README.md`](supabase/README.md), then use **Academic Year** to add the institution's actual cycle dates and **Rulebook** to add the approved activity rules. The database intentionally has no invented semester dates or activity catalog. Until an active cycle and rules exist, submissions fail safely. The OCR provider and academic portal are not configured; their durable queues remain waiting and do not send data.

The admin **Users** page accepts CSV or XLSX class lists with `email`, `display_name`, and `role` columns. Student entries also need `department_code`, `roll_number`, `batch_start_year`, `batch_end_year`, and `entry_type`; advisor and administrator fields are listed in the Supabase runbook.

## Build an Android APK

For a demo APK, build without Supabase settings. It will use the local demo accounts:

```powershell
flutter build apk --release
```

For an APK that uses Supabase Auth, provide the project URL and publishable key at build time:

```powershell
flutter build apk --release --dart-define-from-file=supabase.local.json
```

You can also double-click `build_student_apk.bat` to make the live APK. After the build completes, find it at `build/app/outputs/flutter-apk/app-release.apk`. The publishable key is public app configuration; never use the Supabase secret/service-role key in the app.

```powershell
flutter pub get
flutter run
```

Use the same two `--dart-define` values when building, for example:

```powershell
flutter build windows --dart-define='SUPABASE_URL=https://YOUR_PROJECT.supabase.co' --dart-define='SUPABASE_PUBLISHABLE_KEY=YOUR_PUBLISHABLE_KEY'
```

Verify with:

```powershell
flutter analyze
```

