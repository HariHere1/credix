# Project guidance for AI coding sessions

## Working in this repository

- Read the relevant screen, shared widgets, theme, and repository history before changing UI. Preserve working authentication, live data, navigation, and actions when changing presentation.
- Treat the user's stated design as the source of truth. Avoid replacing an established design with generic dashboard patterns or making unrelated visual changes.
- Keep handoff context and durable product decisions in this file or a more specific checked-in document. Do not rely on another Codex account having access to an earlier chat.
- When the user asks for a build, run the exact requested build and report its actual result. Fix all compiler errors surfaced by the build and rerun it. Do not claim success if the command is interrupted, hangs, or has not completed.
- After edits, inspect the full diff for accidental changes and check related call sites. Do not stop after fixing only the first compiler diagnostic; look for the same issue throughout the changed code.

## Advisor panel design baseline

The advisor screens have an established compact visual design. Use commit `0fa43cb` (2026-11-14, “Major UI changes”) as the main historical reference when asked to restore or match the older advisor design. Compare the relevant file at that commit with the current file using `git show 0fa43cb:lib/screens/advisor/<file>.dart` and `git diff 0fa43cb..HEAD -- lib/screens/advisor/<file>.dart`.

The design uses compact summary tiles, horizontally scrolling status filters, structured review cards, and student cards that show progress clearly. Keep the current live Supabase behavior and detail actions while matching this presentation. Later commits, especially `7d3d1f9` (2026-12-19), added live review and roster flows; use their data behavior as the functional baseline rather than copying old mock-only behavior back in.

## Flutter and `AppColors`

`AppColors` contains runtime getters for theme-aware colors. A `const` widget or style cannot use those getters. In changed code, remove `const` from the affected widget/style (or otherwise pass a compile-time constant) and inspect the full changed screen for other `const` constructors that reference `AppColors` getters. Examples include `const TextStyle(color: AppColors.textSecondary)` and `const Icon(color: AppColors.accentDark)`.

When the user asks for an Android release APK, use:

```powershell
flutter build apk --release --dart-define-from-file=supabase.local.json
```

Do not include secrets from `supabase.local.json` in chat or checked-in docs. If the build fails, fix the errors, rerun the command, and distinguish compiler/build success from a build that was stopped or did not return a result.
