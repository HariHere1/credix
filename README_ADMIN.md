# Credix Admin Panel

The admin panel is a separate Flutter Web entry point for super admins, department admins and read-only auditors. Without Supabase settings it retains the demo login and mock data. With the Supabase URL and publishable key configured, administrator sign-in uses Supabase Auth and the database role; the Pending Approvals screen loads registration requests and approves or declines them through the protected backend functions. Other admin dashboard/modules continue to use mock data.

To run the live approval flow, apply the Supabase migrations, create the faculty Auth account, and bootstrap it as a department admin using the instructions in [`supabase/README.md`](supabase/README.md). Then launch the admin app with the project's URL and publishable key:

```powershell
flutter run -d chrome -t lib/main_admin.dart --dart-define='SUPABASE_URL=https://YOUR_PROJECT.supabase.co' --dart-define='SUPABASE_PUBLISHABLE_KEY=YOUR_PUBLISHABLE_KEY'
```

After a student registers, open **Pending Approvals**. Check the student's email and enter the official student ID, department/class and cohort details before approving. Declining requires a reason and suspends the pending account. Never put a service-role key in the Flutter app.

## Run

```powershell
flutter run -d chrome -t lib/main_admin.dart
```

## Build

```powershell
flutter build web --target lib/main_admin.dart --base-href /credix-admin/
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

The mock login accepts any non-empty email and password. Choose a role on the sign-in screen to preview that role's permissions. `AuditService.instance` is the only write path for audit entries. The student/tutor app continues to use `lib/main.dart`.
