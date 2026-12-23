# Credix Admin Panel

The admin panel is a separate Flutter Web entry point for super admins, department admins and read-only auditors. Without Supabase settings it retains the demo login and mock data. With the Supabase URL and publishable key configured and migrations applied, it uses scoped live data for the dashboard, people directory, student-to-FA assignments, submissions, activity rules, academic cycles, audit log, and portal-sync queue. Unsupported announcement and system-setting workflows are unavailable instead of showing editable sample records.

To run the live admin app, apply the Supabase migrations, create the faculty Auth account, and bootstrap it as a department admin using the instructions in [`supabase/README.md`](supabase/README.md). Add the real academic cycle dates and point rules in **Academic Year** and **Rulebook** before students submit certificates.

## Run the admin app on this computer

The admin app runs in Zen Browser from this project folder. First copy `supabase.local.json.example` to `supabase.local.json`, then put your Supabase project URL and publishable key in that file. Use the same values as the student APK. The local settings file is ignored by Git.

After that, double-click `run_admin.bat`. It starts the Flutter web server in a terminal and opens the admin app in Zen Browser. Zen Browser should be installed in Program Files or your local Programs folder. To start the web server manually from PowerShell, run:

```powershell
flutter run -d web-server --web-hostname 127.0.0.1 --web-port 7357 -t lib/main_admin.dart --dart-define-from-file=supabase.local.json
```

Then open `http://127.0.0.1:7357/` in Zen Browser.

After a student or faculty advisor registers, open **Pending Approvals**. Check the email and choose the correct account type. Student approval requires the official student ID, department/class and cohort details. Faculty-advisor approval requires a department and accepts an optional employee code. Declining requires a reason and suspends the pending account. Never put a service-role key in the Flutter app.

In **Users**, an authorized admin can import a CSV or XLSX class list using the trusted roster operation. Required columns are `email`, `display_name`, and `role`. Student rows also require `department_code`, `roll_number`, `batch_start_year`, `batch_end_year`, and `entry_type`; advisor/admin-specific columns are documented in the Supabase runbook. The database checks department scope and logs role changes. Auditors can read scoped information but cannot import or change academic settings.

Once a student and FA are active, use **Manage Faculty Advisor** on the student row to assign, change or remove the relationship. Only active FAs in that student's department are offered. Pending certificates from assigned students appear in the FA's review queue; the student certificate screen also shows the current FA. Existing class lists can still set assignments with the `advisor_email` column. These controls require migration `202612220001_student_advisor_assignment_management.sql` to be applied.

Certificate screening and academic-portal sending are not active. New claims always wait for advisor review. Point awards create a portal-sync queue record that remains in `waiting_configuration` until the institution supplies an approved portal connection.

## Run

```powershell
flutter run -d web-server --web-hostname 127.0.0.1 --web-port 7357 -t lib/main_admin.dart
```

## Build

Use the same Supabase URL and publishable key as the student APK so both apps
read and update the same project. Replace the placeholders with the values from
the Supabase dashboard:

```powershell
flutter build web --target lib/main_admin.dart --base-href /credix-admin/ --dart-define-from-file=supabase.local.json
```

## Structure

- `lib/main_admin.dart` — admin-only application entry point.
- `lib/admin/admin_router.dart` — named routes, deep links and session guard.
- `lib/admin/admin_theme.dart` — admin colors and theme.
- `lib/admin/screens/` — login, shell, dashboard and feature screens.
- `lib/admin/widgets/` — shared cards, status pills and reason dialog.
- `lib/admin/models/` — role, user, session and audit entry models.
- `lib/admin/mock_data/` — dashboard and rulebook sample data.
- `lib/admin/data/` — repository interfaces and mock implementation.
- `lib/admin/services/audit_service.dart` — central audit log writer.

Without Supabase, the mock login accepts any non-empty email and password so you can preview roles. `AuditService.instance` writes demo-only audit entries; live admin changes use scoped, audited backend functions. The student/advisor app continues to use `lib/main.dart`.
