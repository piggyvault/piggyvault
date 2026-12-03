# Stage 7 — Remove legacy UI and polish accessibility/performance

## Goal

Remove superseded packages and widgets after migration, then validate accessibility, rendering performance and final build health.

## Prerequisites

- Stages 4–6 are merged; searches confirm there are no remaining consumers of each candidate package/widget.
- Replacement behavior has equivalent automated coverage before deleting old tests or code.

## Investigation targets / files

- `pubspec.yaml`, `pubspec.lock`, package imports and all usages of spinkit, auto-size text and `flutter_font_icons` (`flutter_neumorphic_plus` was already removed in Stage 2).
- `lib/theme/piggy_app_theme.dart`, `settings_styles.dart`, `lib/widgets/common/`, old home bar/drawer files, `contest_tab_header.dart`, and add-button implementation.
- `AdaptiveFrame`, `SideStripPortal`, and existing adaptive tests.
- Overview charts and accessibility settings; modernization README for final profiling notes.

## Work steps

1. Search for direct uses and remove `flutter_spinkit`, `auto_size_text_plus` and `flutter_font_icons` only after their replacements are validated. Keep `font_awesome_flutter` and `flutter_iconpicker`.
2. Delete superseded theme/settings styles, common widgets, old bars, drawer, contest header and add button after confirming there are no references.
3. Retire `AdaptiveFrame` / `SideStripPortal` only after equivalent side-strip and adaptive-layout tests pass with the new shell.
4. Verify action semantics, screen-reader labels, reduce-motion/reduce-transparency behavior and WCAG AA contrast in both themes; fix observed issues rather than suppressing checks.
5. Add `RepaintBoundary` around charts where profiling supports it, use `const` appropriately, and confirm the glass quality adapter is configured.
6. Profile Overview in profile mode on representative hardware/device configuration and record method and results (including environment) in the modernization README.
7. Run final analyzer, tests/goldens and Android/iOS debug compile checks; document any unavailable platform tooling explicitly.

## Acceptance criteria

- No imports/usages of the removed packages or deleted widgets remain; category icon support is unchanged.
- Existing adaptive, navigation, design-system, route and screen tests pass; obsolete tests were removed only after replacement coverage.
- Accessibility requirements, contrast and large-text behavior are verified for both themes.
- Overview profiling is recorded without claiming results from an unmeasured environment.
- `flutter analyze` has zero warnings, tests/goldens pass, and Android/iOS debug builds compile where toolchains are available.

## Verification

```sh
flutter pub get
flutter analyze
flutter test
flutter build apk --debug
flutter build ios --debug --no-codesign
```

Run profile measurements on a device with `flutter run --profile`; record device, build mode and measurement method. iOS build requires a supported macOS/Xcode toolchain.

## Out of scope

Backend changes, web-target polish, removing FontAwesome packages, unmeasured performance claims, or speculative cleanup unrelated to superseded UI.

## Outcome

Implemented. Details are in the [modernization README](README.md) (Status, Accessibility, Performance, Known analyzer infos).

- **Packages removed:** `flutter_spinkit` (no usages left), `auto_size_text_plus` (only the categorywise-accounts report used it; now `PiggyAmountText`) and `flutter_font_icons` (tab icons now Material `space_dashboard`, `receipt_long`, `account_balance`, `person`, each with an outlined unselected variant). `font_awesome_flutter` and `flutter_iconpicker` are unchanged, so category icons still work.
- **Deleted:** `lib/theme/` (`PiggyAppTheme`, settings styles), `lib/widgets/common/`, `widgets.dart`, settings group/item, `primary_color_override.dart`, `liquid_glass_add_button.dart`, `transaction_list.dart`, and the old home `overall_view`, `transaction_summary_view`, `bottom_bar_view`, `tab_icon_data`. `AnimationControllerHost` is gone from `router.dart`. Each deletion was made only after a search found no references. `liquid_glass_add_button_test` moved into `components_test` (`PiggyAddButton`), and `list_tile_material_test` now covers `TransactionSectionsSliver`.
- **Migrated:** the categorywise-accounts report now uses `PiggyScaffold` with sections, a date-range picker action with a tooltip, pull to refresh, and skeleton/error-retry/empty states. `SideBarView` is a thin wrapper over the new `PiggyNavRail`. `main.dart` uses `PiggyGlassSetup` instead of importing `liquid_glass_widgets`.
- **Deferred:** `AdaptiveFrame` / `SideStripPortal` are kept. They have no design-system equivalent, and replacing them would be a large rewrite of the shell. They already use tokens, and all side-strip tests pass.
- **Accessibility:** new `test/accessibility_test.dart` (contrast, labelled tap targets and Android tap targets on all four tabs plus the transaction form, light and dark, and a hard-coded colour scan). It found 48 dp tap-target failures in `PiggySearchBar` and `PiggySegmentedControl`; both components were fixed, and no checks were loosened. The skeleton shimmer now follows reduce motion.
- **Performance:** adaptive glass quality is enabled (`adaptiveQuality: true`), and all three charts sit in a `RepaintBoundary`. Overview profiling is **not measured in this environment**; the README lists the exact `flutter run --profile` steps.
- **Analyzer:** safe renames applied (`StartPage`, `TransactionsGroupBy`, `UIData` constants, `RestClient.apiEndpointUrl`) and duplicate `filters` overrides removed. The 6 remaining infos are all in vendored `lib/intro_views/`.
- **Gate:** `flutter analyze` shows 6 infos, 0 warnings, 0 errors. `flutter test` passes 180 tests; the component-gallery goldens were regenerated because the search bar and segmented control changed. `flutter build apk --debug`, `flutter build ios --debug --no-codesign` and `flutter build web` all build.