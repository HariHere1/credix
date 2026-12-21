# CREDIX Technology Stack

## Product

CREDIX is a college activity point allocation application. The repository contains a student/advisor mobile app, a separate administrative web app, and an initial Supabase/Postgres backend foundation.

## Languages and platforms

- Dart with Flutter; the package requires Dart SDK `>=3.3.0 <4.0.0`.
- Android, iOS, web, Windows, macOS, and Linux platform scaffolding is present. The admin entry point is documented for Flutter Web.
- The primary client starts at `lib/main.dart`; the admin client starts at `lib/main_admin.dart`.
- Backend schema and access controls are defined as Supabase SQL under `supabase/`.

## Flutter packages

| Package | Current role |
| --- | --- |
| `provider` | State management dependency; usage should be assessed as architecture evolves. |
| `go_router` | Admin named routes and session redirect guard. |
| `file_picker` | Certificate file selection. |
| `excel` | Spreadsheet export support in advisor workflow. |
| `google_fonts` | Present as a dependency; the app also bundles DM Sans locally. |
| `flutter_animate`, `animations` | UI motion and transitions. |
| `skeletonizer` | Loading/skeleton presentation. |
| `flutter_test`, `flutter_lints` | Flutter test and lint tooling. |

Material 3 theming and the `assets/fonts/DMSans-*.ttf` font files are configured in `pubspec.yaml`. The CREDIX logo is bundled at `assets/brand/credix_logo.png`.

## Backend foundation

Supabase Auth, Postgres, Row Level Security, and private Storage are the intended backend components. The checked-in migrations create a protected role model, academic cycles and rules, student/advisor assignments, certificate metadata, review decisions, point ledger, audit events, the roster provisioning RPC, and the private `certificates` bucket. The student/advisor app has an Auth/profile adapter behind its identity boundary, with a mock sign-in fallback when Supabase settings are absent. Other Flutter workflows still use hardcoded mock data and are not yet connected to Supabase.

## Development commands

```powershell
flutter pub get
flutter run
flutter run -d web-server --web-hostname 127.0.0.1 --web-port 7357 -t lib/main_admin.dart
flutter analyze
```

For local Supabase development, install the Supabase CLI and follow `supabase/README.md` (`supabase start`, then `supabase db reset`).
