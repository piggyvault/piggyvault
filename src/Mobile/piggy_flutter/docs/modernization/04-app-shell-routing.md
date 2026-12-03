# Stage 4 — App shell and `go_router` navigation

## Goal

Replace imperative tab switching and ad-hoc routes with persistent indexed tab navigation, auth redirects, and router-driven notification/share links.

## Prerequisites

- Stages 2 and 3 are merged; `PiggyNavBar`, `PiggyAddButton` and theme APIs are stable.
- Validate `GlassNavigationShell` and vertical-bar behavior against the installed glass package and existing adaptive-layout tests.

## Investigation targets / files

- `lib/screens/home/home_screen.dart`, `bottom_bar_view.dart`, `side_bar_view.dart`, `lib/widgets/common/common_drawer.dart` (if present).
- `lib/main.dart` / `lib/app/app.dart`, `lib/utils/adaptive_layout.dart` and side-strip/portal implementation.
- Auth contracts in `lib/blocs/auth/`.
- OneSignal and share-intent `MethodChannel` handling in the home shell.
- Existing `start_page`, `side_bar_view`, `side_strip_portal`, `adaptive_layout`, add-button and form-route tests.

## Work steps

1. Add `go_router`; define route constants in `lib/app/routes.dart` and router configuration in `lib/app/router.dart`.
2. Add an `AuthBloc`-stream-backed refresh notifier and declarative redirects for splash, intro, login and authenticated routes. Preserve existing auth-state semantics.
3. Configure `StatefulShellRoute.indexedStack` with Overview, Transactions, Accounts and Profile branches.
4. Create `lib/app/app_shell.dart` using the shared nav/add components; route the add action to account creation on Accounts and transaction creation elsewhere.
5. Wrap the router with `GlassNavigationShell` in `MaterialApp.router`; preserve adaptive content width and validate vertical navigation before retiring old side-strip code.
6. Move notification/share handling to `lib/app/deep_links.dart`. Use `/transactions/:id` and `/transactions/new?description=`; resolve a notification transaction by id rather than trusting payload object data.
7. Move Categories, Reports and Settings entry points under Profile routes; remove drawer usage and obsolete tab-swapping / `TabIconData` code only when no longer referenced.
8. Add router tests for redirects, tab-state retention, contextual add routing, deep links and form pop results; migrate existing shell tests.

## Acceptance criteria

- Tabs retain their state and scroll position across navigation.
- Auth redirects, transaction/account/category detail routes, and shared-description prefill work.
- The notification path loads the transaction by id; the share path navigates through the router.
- Add action and profile destinations work as specified; side-strip/landscape coverage remains green.
- Form routes preserve `DismissDialogAction` results when popped.

## Verification

```sh
flutter analyze
flutter test test/app/router_test.dart
flutter test test/screens/home test
flutter build apk --debug
```

Use the actual existing test paths if they differ; do not omit the adaptive-shell tests when migrating them.

## Out of scope

Screen visual redesign beyond wiring the shell, backend/auth business-logic changes, and removing adaptive utilities before replacement coverage passes.