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

Dark mode keeps the forest-green identity while moving large surfaces to deep green-black tones. Use `#0D1511` for the canvas, `#16211B` for surfaces, `#24332B` for raised/input surfaces, `#F0F5F1` for primary text, and `#B3C1B8` for secondary text. Use brighter mint green for primary actions and selected navigation. Place the mode switch in Account settings for student and advisor roles; it applies across the app session.

Use DM Sans throughout. Screen titles are 23–28sp, section headings 15–17sp, body copy 13–15sp, and metadata no smaller than 11sp. Prefer sentence case. Keep content left aligned and use the page margin and spacing tokens consistently. Cards use white surfaces, fine green-gray borders, and 16–20px corners; reserve stronger emphasis for the points summary and important next action.

## Interaction and layout

- Student tabs: Certificates, Points, Account. Advisor tabs: Review queue, Students, Analytics, Advisor.
- Use a persistent, legible bottom navigation with a pale-green selected state and deep-green icon/text.
- Keep a light/dark appearance switch in Account settings for student and advisor roles.
- Keep lists vertically scannable, place status directly beside its record, and make attention states explain the next action.
- Maintain responsive single-column layouts on phones, safe-area padding, visible focus states, and touch targets of at least 44px.
- Respect reduced-motion settings; use motion only to confirm a user action.
- Keep current mock data and navigation behavior until the feature tickets connect the backend.

## Composition

Student certificates open with the learner's earned-points progress, then concise status filters and grouped records. The advisor queue opens with work counts, then filters and reviewable submissions. Auth screens lead with the product purpose, then role selection, credentials, and one primary action. Avoid decorative metrics or labels that do not help a user decide what to do next.
