# Stage 5 — Migrate the four tab screens

## Goal

Bring Overview, Transactions, Accounts and Profile onto the shared page skeleton and component system, with consistent async states, refresh and motion.

## Prerequisites

- Stages 2 and 3 are merged and component APIs are stable.
- Stage 4 routing contracts are agreed; this stage may proceed in parallel with Stage 6 only when shared API edits are coordinated.

## Investigation targets / files

- `lib/screens/home/overview_screen.dart`, `overall_view.dart`, `transaction_summary_view.dart`.
- `lib/screens/home/recent_transactions.dart`, `lib/widgets/transaction_list.dart`.
- `lib/screens/account/account_list.dart` and `account_group_list.dart` (confirm actual paths before editing).
- `lib/screens/user/user_screen.dart` (confirm actual path) and relevant account/recent-transaction/overview blocs.
- Existing screen and layout tests; preserve adaptive and accessibility behavior.

## Work steps

1. Refactor each tab to `PiggyScaffold` with slivers, shared canvas, sections/cards, and `PiggyAmountText`; remove the custom `topBarOpacity` header.
2. Build Overview's spending visualization with `fl_chart` on solid cards; keep existing data/business logic unchanged.
3. Migrate transaction rows to grouped `PiggyListTile`s; add glass swipe actions for edit/delete, confirmation, haptics, search and pull-to-refresh using existing bloc events.
4. Group account lists with balances and migrate Profile to a shared header and navigation rows for Categories, Reports, Settings, Currency and Logout.
5. Represent each tab's loading, empty and error conditions using `PiggySkeleton`, `PiggyEmptyState` and `PiggyErrorState`; wire retry to the existing reload event.
6. Add restrained staggered entrance motion using `flutter_animate`; respect reduced-motion settings.
7. Add render/loading/empty/error tests for each tab and 200% text-scale overflow checks.

## Acceptance criteria

- Every tab uses `PiggyScaffold` and no screen imports the glass package or defines local palette colors.
- Async states and retries are consistent; data remains correct while moving to the new presentation.
- Lists remain readable on solid surfaces; chart output is usable in light and dark themes.
- Pull-to-refresh, search, edit/delete, haptic and profile navigation paths work.
- Tab tests and large-text checks pass without layout overflow.

## Verification

```sh
flutter analyze
flutter test test/screens test/widgets
flutter test --tags accessibility
flutter build apk --debug
```

Use the repository's actual test directories/tags; if there is no accessibility tag, run the focused text-scale tests directly.

## Out of scope

Router architecture changes, new ledger business rules, API modifications, or secondary-screen redesign.