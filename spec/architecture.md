# CREDIX Architecture

## System overview

```text
Student/advisor Flutter app (lib/main.dart)
  ├── Auth screens
  ├── Student shell and certificate/points/account views
  ├── Advisor shell and review/students/export/account views
  ├── Shared domain models, mock data, theme, reusable widgets
  └── Currently local UI/demo behavior; no API integration

Admin Flutter Web app (lib/main_admin.dart)
  ├── GoRouter routes and in-memory session guard
  ├── Admin login, shell, dashboard and modules
  ├── DashboardRepository interface + mock implementation
  └── Currently local demo behavior; no API integration

Supabase backend foundation (supabase/)
  ├── Auth-linked profiles and role/scope records
  ├── Postgres domain tables, RLS policies, review RPC
  └── Private certificate Storage bucket and access policies
```

## Client structure

- `lib/screens/auth/` contains student-facing login and registration screens.
- `lib/screens/student/` contains navigation shell, certificate list, point summary, account, and upload flow.
- `lib/screens/advisor/` contains review queue/detail, student directory/detail, export, and account screens.
- `lib/screens/shared/` contains certificate detail presentation.
- `lib/models/` defines student, advisor, and certificate domain data.
- `lib/data/mock_data.dart` supplies demo records for the primary app.
- `lib/widgets/` and `lib/theme/` provide shared presentation components and styling.
- `lib/admin/` is the isolated admin client, with routes, theme, models, screens, widgets, mock data, repository abstraction, and audit service.

## Module ownership and interfaces

The repository already has separate app entry points and presentation areas. Keep these as the product grows; do not merge the student/advisor and admin apps into one shell.

| Module | Owns | Public interface boundary |
| --- | --- | --- |
| Identity | Sign-in, session state, profile/role loading, sign-out | An identity/session repository used by app routing and auth screens; it must not grant roles or assign advisors. |
| Claims | Certificate selection/submission orchestration and the student's claim list/detail | A claim repository that accepts a claim request and returns persisted claim state; it does not award points. |
| Review and points | Advisor review queue and decisions; authoritative point history and totals | A review repository for scoped queue/decision operations and a points read interface for server-authoritative summaries. Keep point award rules on the backend. |
| Administration | Admin session, role-scoped dashboard and modules, audit presentation | Admin repositories exposing only the operations needed by approved admin screens; writes go through trusted audited backend operations. |
| Shared presentation | Theme, spacing, reusable visual widgets, shared display-only certificate details | Reusable UI and presentation types only. Shared widgets must not query repositories or own feature workflows. |

### Dependency rules

1. `main.dart` and `main_admin.dart` are composition roots: they select the app, theme, routes, and concrete dependencies.
2. Screens depend on their feature's public repository/use-case boundary and display models. They must not depend on Supabase clients, SQL details, another feature's mock-data implementation, or admin internals.
3. Repository implementations depend on domain models and the selected data source. Backend authorization and point-award decisions remain in RLS and trusted server operations.
4. Feature modules do not import each other's screens. Shared UI contains no feature-specific data access.
5. Use the existing `flutter_lints` baseline and package conventions. Keep current relative-import style unless a separately reviewed change establishes a consistent package-import convention.

### Target layout

Apply this layout incrementally as feature tickets are implemented; do not move every existing screen in a foundation-only change:

```text
lib/
  main.dart                 # Student/advisor composition root
  main_admin.dart           # Admin composition root
  app/                      # App-level routing and dependency composition
  modules/
    identity/               # Identity boundary, profile/session use cases, adapters
    claims/                 # Claim workflow and claim repository
    review/                 # Advisor review workflow and review repository
    points/                 # Point summary/history read boundary
    administration/         # Admin-only contracts and adapters
  shared/
    models/                 # Types genuinely shared across feature modules
    theme/                  # Design tokens and app themes
    widgets/                # Reusable presentation-only widgets
```

Keep each module internally cohesive. Add only the interface needed by a feature, and put the mock or remote implementation behind that interface. Do not create empty abstraction layers before a consumer exists.

### Current migration seams

Demo screens still read `lib/data/mock_data.dart` directly, and some legacy admin code remains behind the no-Supabase/demo branch. Live claim, review, points/roster, and operational admin paths use repository adapters. Keep new live widgets on those boundaries; do not expand the legacy mock dependencies.

The admin dashboard already demonstrates the intended seam with `DashboardRepository` and `MockDashboardRepository` in `lib/admin/data/admin_repository.dart`. Follow that separation where useful, but keep contracts small and owned by the module that consumes them.

The primary app uses a `MaterialApp` starting on `LoginScreen`. The admin app uses `GoRouter` with paths for login, dashboard, users, submissions, rulebook, audit log, reports, detection settings, announcements, academic year, and system settings. The router redirects unauthenticated users to `/login`; the current session is in-memory demo state.

## Domain and backend boundaries

Core domain concepts include students, advisors, certificates, activity groups, extracted certificate fields, review status, and awarded points. The UI models are currently lightweight Dart objects and are not generated from or directly mapped to the SQL schema.

The SQL migration models departments, profiles, students, advisors, admin memberships, academic cycles, activity rules, advisor assignments, certificates, review decisions, point ledger entries, and audit events. RLS scopes reads to the signed-in user, assigned advisor, or authorized admin. Certificate review is intended to go through a transaction-backed RPC, which validates reviewer scope and point caps and records review and audit history atomically.

## Current integration boundary

The student/advisor app has an Auth/profile repository and session gate when Supabase settings are supplied; without settings it uses the demo auth adapter. Live claim upload/tracking, assigned FA visibility, advisor review, student points, advisor roster and XLSX export, and the scoped admin dashboard/directory/submission/rule/cycle/audit views use Supabase adapters. Advisor export and FA assignment runtime verification remain pending. OCR and portal queues are waiting-only; SQL contracts alone do not activate an external provider or send portal data. All ten migrations through `202612220001` are applied to the linked Supabase project. Complete live workflow verification remains outstanding.

## Proposed production connection

Introduce explicit data/auth repositories behind the existing screen boundaries. Keep authorization and point-award decisions on trusted backend functions and RLS; the Flutter client should submit claims and render server-authoritative statuses and totals. Upload files to the private bucket using UUID-scoped object paths, and store only the matching metadata path in Postgres. Add scoped dashboard/export operations before replacing mock admin data.
