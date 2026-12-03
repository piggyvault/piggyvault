# Stage 3 — Design system: tokens, themes and `Piggy*` components

## Goal

Create the single app-level visual system, with light/dark themes, persisted theme selection, glass configuration and reusable components that keep glass implementation details out of screens.

## Prerequisites

- Stage 2 is merged and the app builds with `material_ui`.
- Confirm the installed `liquid_glass_widgets` APIs against the resolved package version; do not rely on unverified examples.

## Investigation targets / files

- `lib/theme/piggy_app_theme.dart`, `lib/theme/theme.dart`, `lib/main.dart` / `lib/app/app.dart`.
- `pubspec.yaml` and `settings_screen.dart` for `shared_preferences` and theme control integration.
- Existing shared widgets under `lib/widgets/common/`, plus `input_dropdown.dart` and `settings_group.dart` / `settings_item.dart`.
- `design.md` and the glass package exports in the pub cache.

## Work steps

1. Add `lib/design_system/tokens/` with immutable `PiggyTokens` as a `ThemeExtension`, including canvas/surfaces, semantic income/expense/transfer colors, glass tint/border, spacing and radii.
2. Add `PiggyTheme.light()`, `.dark()` and the glass-theme mapping using the teal `#54D3C2` seed and existing WorkSans typography. Define contrast-safe surfaces and semantic colors for each brightness.
3. Add a design-system barrel export and wire `LiquidGlassWidgets.wrap` plus `GlassAccessibilityScope` at the app boundary. Keep direct glass APIs inside `lib/design_system/`.
4. Implement the planned component APIs: scaffold, nav/add button, cards/sections/list tiles/amounts, inputs/search/segmented control, sheets/dialog/toast, empty/error/skeleton states.
5. Implement `ThemeModeCubit` with system default, load/save through `shared_preferences`, and add System/Light/Dark selection in Settings.
6. Add a debug-only component gallery demonstrating both themes and the shared components.
7. Add component tests, theme/token presence and contrast assertions, `ThemeModeCubit` persistence tests, and light/dark gallery goldens.

## Acceptance criteria

- `PiggyTokens.of(context)` is present for both themes; no theme consumer needs a second palette source.
- System/light/dark mode works and persists across restart.
- Glass remains confined to chrome and overlays; data surfaces remain readable and solid.
- All planned component wrappers are exported and their public APIs avoid exposing glass tuning parameters.
- Gallery, tests, goldens and contrast assertions pass; app remains buildable.

## Verification

```sh
flutter analyze
flutter test test/design_system test/blocs/theme_mode_cubit_test.dart
flutter test --update-goldens test/design_system
flutter test
flutter build apk --debug
```

Only update goldens after reviewing the rendered changes; run the gallery tests again without `--update-goldens` for the passing result.

## Out of scope

Migrating all screens, router replacement, replacing category icon storage, or removing old theme/widgets before their consumers have migrated.