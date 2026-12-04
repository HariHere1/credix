# CREDIX visual system

**Status:** Approved by product owner through the 2026-12-03 request to redesign and implement the app screens.

## Direction

CREDIX should feel like a calm, dependable campus record: clear enough to use between classes, warm without looking playful, and focused on progress that students and advisors can act on. Use forest green as the signature color, supported by a quiet mineral palette. Keep the existing DM Sans family so the redesign remains consistent with the bundled font assets.

## Tokens

| Role | Color |
| --- | --- |
| Page background | `#F5F7F4` |
| Main surface | `#FFFFFF` |
| Subtle surface | `#EEF3EF` |
| Primary ink | `#18251E` |
| Secondary ink | `#65736A` |
| Brand green | `#176B4B` |
| Deep green | `#10563C` |
| Soft green | `#E4F2E9` |
| Warning | `#A96C13` |
| Error | `#B43F3F` |

### Dark mode

Dark mode keeps the campus-green identity while using neutral charcoal foundations so content does not take on a muddy green cast. Use `#111613` for the canvas, `#191F1B` for main surfaces, `#29332D` for raised/input surfaces, `#F2F5F2` for primary text, and `#B8C2BB` for secondary text. Use `#58C987` for primary actions and `#9CE5B6` for selected navigation and positive status text. Place the theme button in the shared screen header; it applies across the app session.

Use DM Sans throughout. Screen titles are 23–28sp, section headings 15–17sp, body copy 13–15sp, and metadata no smaller than 11sp. Prefer sentence case. Keep content left aligned and use the page margin and spacing tokens consistently. Cards use white surfaces, fine green-gray borders, and 16–20px corners; reserve stronger emphasis for the points summary and important next action.

## Interaction and layout

- Student tabs: Certificates, Points, Account. Advisor tabs: Review queue, Students, Analytics, Advisor.
- Use a persistent, legible bottom navigation with a pale-green selected state and deep-green icon/text.
- Keep a light/dark appearance button in the shared header for student and advisor roles.
- Keep lists vertically scannable, place status directly beside its record, and make attention states explain the next action.
- Maintain responsive single-column layouts on phones, safe-area padding, visible focus states, and touch targets of at least 44px.
- Respect reduced-motion settings; use motion only to confirm a user action.
- Keep current mock data and navigation behavior until the feature tickets connect the backend.

## Composition

Student certificates open with the learner's earned-points progress, then concise status filters and grouped records. The advisor queue opens with work counts, then filters and reviewable submissions. Auth screens lead with the product purpose, then role selection, credentials, and one primary action. Avoid decorative metrics or labels that do not help a user decide what to do next.
