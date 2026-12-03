# Stage 6 — Migrate detail, form, report and auth screens

## Goal

Apply the shared design system to secondary screens, unify account/category detail presentation, and retain route/form behavior.

## Prerequisites

- Stages 2 and 3 are merged and `Piggy*` component APIs are stable.
- Coordinate route signatures with Stage 4; this stage may proceed alongside Stage 5 only with non-overlapping edits.

## Investigation targets / files

- `lib/screens/account/account_detail.dart` (855 lines) and `lib/screens/category/category_detail.dart` (828 lines), which are near duplicates.
- Transaction detail and form screens, `account_form.dart`, `category_form.dart`, and the calculator sheet.
- `lib/screens/category/category_list.dart`, report screens, `settings_screen.dart`, currency settings, login, intro and splash screens.
- Existing category layout, form route, category route reproduction and transaction detail tests.

## Work steps

1. Create `lib/features/ledger/ledger_screen.dart` with header/data-source customization, date range selection in a glass sheet, transaction list and edit action; migrate account and category detail to it.
2. Move transaction-detail surfaces/comments onto shared solid cards and themed typography (Neumorphic was already removed in Stage 2).
3. Present transaction/account/category forms as shared sheets or full-screen covers using `PiggyTextField` and `PiggyDropdown`; restyle calculator sheet and preserve validation and `DismissDialogAction` return values.
4. Migrate categories to `PiggyListTile` while retaining FontAwesome category icon identifiers.
5. Add report donut and monthly bar charts with `fl_chart` on cards; preserve `DataTable` drill-down behavior.
6. Migrate Settings and Currency settings to grouped shared sections; keep theme selection intact.
7. Apply the shared theme and appropriate glass hero to Login, Intro and Splash without changing authentication semantics.
8. Add shared-ledger tests for account and category sources and update affected form/route tests.

## Acceptance criteria

- Both detail flows use the shared ledger presentation and retain their distinct header/data behavior.
- Forms validate, open and dismiss through the expected routes/sheets, and preserve result values.
- Report charts render in both themes and the existing table drill-down remains available.
- No migrated screen uses neumorphic styling, a local color palette, or direct glass-library imports.
- Route, detail and form tests pass; no regression to auth or stored category icons.

## Verification

```sh
flutter analyze
flutter test test/features/ledger_screen_test.dart
flutter test test/screens test
flutter build apk --debug
```

Use the actual test paths where they differ. Verify both the account and category ledger variants.

## Out of scope

Changing data models/API contracts, replacing FontAwesome category storage, changing product rules, or deleting legacy widgets still used by unmigrated screens.