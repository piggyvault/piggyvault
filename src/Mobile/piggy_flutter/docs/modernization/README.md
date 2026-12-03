# Piggy Flutter modernization

## Decision: Flutter remains a good choice in 2026

**Yes.** This project runs on Flutter 3.50.1 / Dart 3.14, and already has a substantial Flutter and BLoC implementation. A custom cross-platform visual system is a good fit for Flutter's shared rendering model; rewriting the app would add cost without solving the consistency problems. The existing `liquid_glass_widgets` package and Flutter ecosystem provide the required glass chrome, navigation, state management, charts, and motion tools.

## Goals and confirmed decisions

Deliver a cohesive finance app with one light/dark design system, shared page structure, persistent tab navigation, consistent loading/empty/error states, and accessible motion and overlays.

- Apply liquid glass to navigation and chrome only; keep dense financial content on solid surfaces.
- Support system, light, and dark theme modes, with the choice persisted in Settings.
- Use the same glass design on iOS and Android, allowing quality fallbacks on constrained devices.
- Use `go_router` and `StatefulShellRoute.indexedStack` inside `GlassNavigationShell`.
- Keep the design system in `lib/design_system/`; screens use `Piggy*` wrappers, never glass-library APIs directly.
- Keep BLoC and existing backend behavior; add only wiring and the theme-mode cubit.
- Retain adaptive layout support until the replacement vertical navigation passes existing side-strip coverage.

## Stage order and dependencies

| Stage | Brief | Outcome | Depends on |
|---|---|---|---|
| 1 | [Roadmap and briefs](01-roadmap-and-briefs.md) | Shared implementation contract | None |
| 2 | [Foundation](02-foundation.md) | `material_ui`, analyzer cleanup, clean bootstrap | Stage 1 |
| 3 | [Design system](03-design-system.md) | Tokens, themes, `Piggy*` components and gallery | Stage 2 |
| 4 | [App shell and routing](04-app-shell-routing.md) | Persistent tabs, auth redirects and deep links | Stages 2–3 |
| 5 | [Tab screens](05-tab-screens.md) | Overview, Transactions, Accounts and Profile migration | Stages 2–3; can run alongside 6 after shared APIs are stable |
| 6 | [Detail, form, report and auth screens](06-detail-form-report-auth.md) | Secondary-screen migration and shared ledger | Stages 2–3; can run alongside 5 after shared APIs are stable |
| 7 | [Cleanup and polish](07-cleanup-polish.md) | Remove superseded UI, accessibility and performance gate | Stages 4–6 |

Each brief is independently delegatable after its prerequisites are merged. Stages 5 and 6 can proceed in parallel only after stages 2 and 3 are merged and the `Piggy*` APIs are stable; avoid overlapping edits to shared components, `pubspec.yaml`, or router files. Run the stated validation for each stage and resolve regressions before merging.

## Definition of done

- **Stage 1:** Roadmap, conventions and all seven numbered briefs exist; `design.md` agrees with the token/component direction.
- **Stage 2:** App compiles using `material_ui`, targeted root fixes are in place, and the analyzer has no deprecation warnings. Existing tests and an Android debug build pass.
- **Stage 3:** Light and dark themes, persisted theme mode, documented components, gallery, contrast assertions and component tests are in place.
- **Stage 4:** Router tests cover auth redirects, indexed tab state, add-action destinations, deep links, and form-pop results; existing adaptive-shell coverage is migrated and passing.
- **Stage 5:** All four tabs use the shared scaffold and components, represent loading/empty/error states, and pass render and large-text checks.
- **Stage 6:** All specified secondary screens use the design system; account/category ledger behavior is shared; form results and deep links remain correct.
- **Stage 7:** Superseded packages and code are removed only after replacement coverage exists; accessibility/performance checks are recorded; analyze, tests, goldens and Android/iOS debug builds pass.

## Validation and boundaries

Use the exact commands in each brief. The overall final gate is `flutter analyze`, `flutter test`, `flutter build apk --debug`, and an iOS debug compile on a supported macOS/Xcode environment. Record any environment-blocked check rather than claiming it passed. Keep web compiling, but do not spend time on web-specific polish.

Backend/API changes, unrelated product features, and a replacement for the FontAwesome icon model are out of scope. See [00-conventions.md](00-conventions.md) for implementation rules and [design.md](../../design.md) for the visual contract.

## Status

| Stage | Status | Key outcomes |
|---|---|---|
| 1 | Implemented | Roadmap, conventions and seven briefs; `design.md` aligned with tokens/components. |
| 2 | Implemented | `material_ui` imports only, `flutter_neumorphic_plus` removed, clean bootstrap, no deprecation infos. |
| 3 | Implemented | `PiggyTokens`, `PiggyTheme.light()/dark()`, persisted `ThemeModeCubit`, `Piggy*` catalog, component gallery and goldens. |
| 4 | Implemented | `go_router` + `StatefulShellRoute.indexedStack` in `PiggyNavigationShell`, auth redirects, deep links and router tests. |
| 5 | Implemented | Overview, Transactions, Accounts and Profile tabs on `PiggyScaffold` with skeleton/empty/error states. |
| 6 | Implemented | Detail, form, report and auth screens migrated; account/category ledgers share `LedgerScreen`. |
| 7 | Implemented | Legacy packages/widgets/theme removed, side rail rebuilt on the design system, accessibility test, adaptive glass quality. |

Stage 7 final gate (recorded on macOS with Flutter 3.50.1 / Dart 3.14): `flutter analyze` reports 6 infos and 0 warnings/errors; `flutter test` passes 180 tests; `flutter build apk --debug`, `flutter build ios --debug --no-codesign` and `flutter build web` all build.

### Removed in Stage 7

- Packages: `flutter_spinkit`, `auto_size_text_plus`, `flutter_font_icons` (`font_awesome_flutter` and `flutter_iconpicker` stay for stored category icons).
- `lib/theme/` (`PiggyAppTheme`, `settings_styles.dart`, `theme.dart`), `lib/widgets/common/`, `lib/widgets/widgets.dart`, settings group/item, `primary_color_override.dart`, `liquid_glass_add_button.dart`, `transaction_list.dart`, and the old home `overall_view`, `transaction_summary_view`, `bottom_bar_view` and `tab_icon_data`.
- `AnimationControllerHost` in `router.dart`; the categorywise-accounts report now uses `PiggyScaffold`, `PiggySection`/`PiggyListTile`/`PiggyAmountText` and the shared async states.

### Deferred: `AdaptiveFrame` / `SideStripPortal`

`AdaptiveFrame` and `SideStripPortal` (`lib/utils/adaptive_layout.dart`) are kept on purpose. They host the landscape/expanded side strip for `app.dart`, `AppShell` and `adaptive_primary_action.dart`, and are covered by `adaptive_layout_test`, `side_strip_portal_test`, `side_strip_builder_repro_test` and side-strip cases in `router_test` / `category_layout_test`. The design system has no equivalent layout primitive yet, and replacing them would be a large, risky rewrite of the shell. They already take `PiggyTokens` and contain no `PiggyAppTheme` or color literals. The rail they host (`SideBarView`) is now a thin wrapper around `PiggyNavRail`.

## Accessibility

- `test/accessibility_test.dart` runs `textContrastGuideline`, `labeledTapTargetGuideline` and `androidTapTargetGuideline` on Overview, Transactions, Accounts, Profile and the transaction form, in light and dark. It also scans `lib/screens`, `lib/features`, `lib/login` and `lib/splash` for `Color(0x…)` and `Colors.*` (only `Colors.transparent` allowed).
- Fixes found by the test: `PiggySearchBar` is now a token-styled Material pill (≥ 48 high, whole pill focusable, clear/cancel suffix buttons with tooltips), and `PiggySegmentedControl` segments are 48 high (`height: 52`).
- Every `PiggyNavRail`/`PiggyNavBar` destination has a tooltip and button/selected semantics; the date-range action on the report has a tooltip; `InputDropdown` announces itself as a button.
- `PiggyEntrance` and `PiggySkeleton` shimmer both use `PiggyEntrance.reduceMotionOf` (system reduce motion / disable animations). Glass surfaces fall back to opaque surfaces under reduce transparency or high contrast.

## Performance

What was done (code changes only; nothing was profiled):

- `PiggyGlassSetup.wrap` calls `LiquidGlassWidgets.wrap(adaptiveQuality: true, …)`. `liquid_glass_widgets` 1.25.0 then benchmarks raster times after start-up and lowers or restores the global glass quality ceiling on slower devices. `PiggyGlassSetup.initialize()` pre-warms the shaders before `runApp`.
- All three charts (Overview bar chart, the categorywise recent-months pie and bar charts) are wrapped in `RepaintBoundary`.
- Analyzer `const` suggestions are applied; the analyzer reports no `prefer_const_*` infos.

**Overview profiling — not measured in this environment.** No device was available, so there are no numbers. To measure on a representative device:

1. Connect a physical Android or iOS device (profile mode is not supported on simulators/emulators) and confirm it is listed by `flutter devices`.
2. From `src/Mobile/piggy_flutter`, run `flutter run --profile -d <device-id>`.
3. Sign in; the app opens on Overview (`/overview`).
4. Press `v` in the `flutter run` terminal to open DevTools, then open the Performance page. Optionally press `P` to toggle the performance overlay.
5. In DevTools, start recording, then on the device scroll Overview top-to-bottom and back three times, pull to refresh once, and switch Overview → Transactions → Overview.
6. Stop recording, and note the average and worst UI/raster frame times and the count of janky frames (> 16 ms at 60 Hz). Repeat once in dark mode.
7. Record the device model, OS version, Flutter version, build mode (profile) and method next to the results in this section.

## Known analyzer infos

`flutter analyze` reports 6 infos, all in `lib/intro_views/`. This is a vendored intro-slider package. Its files are deliberately not reformatted (one file uses CRLF line endings), and renaming its public API would mean a larger edit to third-party code:

| Lint | Location | Reason kept |
|---|---|---|
| `library_private_types_in_public_api` | `Animation_Gesture/page_dragger.dart:27`, `intro_views_flutter.dart:123` | `createState()` returns a private state type; vendored code. |
| `constant_identifier_names` | `Constants/constants.dart:4,6,8` (`BUBBLE_WIDTH`, `FULL_TARNSITION_PX`, `PERCENT_PER_MILLISECOND`) | Vendored constants used across the slider. |
| `library_prefixes` | `intro_views_flutter.dart:16` (`introPage`) | Vendored import prefix. |