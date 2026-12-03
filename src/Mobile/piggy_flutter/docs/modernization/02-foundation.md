# Stage 2 — Foundation: `material_ui`, lint cleanup and root wiring

## Goal

Remove deprecated Material imports and clean up root-level app wiring so subsequent UI work starts from a supported, analyzable baseline.

## Prerequisites

- Stage 1 roadmap and conventions are merged.
- Confirm the Flutter/Dart SDK and package compatibility before changing dependencies.

## Investigation targets / files

- `pubspec.yaml`, `pubspec.lock`, `analysis_options.yaml`.
- `lib/main.dart` and the relevant app bootstrap, theme, and bloc-provider code.
- `lib/screens/home/home_screen.dart`, `lib/screens/home/overview_screen.dart`, and all `package:flutter/material.dart` imports (83 were found during planning).
- `lib/theme/piggy_app_theme.dart` and `lib/theme/theme.dart` for current theme overlap.
- Existing widget tests, especially app startup and adaptive-layout tests.

## Work steps

1. Add and resolve the compatible `material_ui` dependency; replace deprecated Material imports across Dart sources.
2. Run `dart fix --apply`; inspect every resulting change and handle remaining deprecated API usage, including `withOpacity` replacements where applicable.
3. Enable `prefer_const_constructors`, `unawaited_futures`, and `avoid_print` in `analysis_options.yaml`; do not broaden lint policy beyond the brief without agreement.
4. Remove artificial `getData()` delays and the `animationController.forward()` call from item construction; preserve real loading and animation behavior.
5. Move system-bar styling out of `App.build` into a theme-aware `AnnotatedRegion`; make bloc providers lazy except the startup-required `AuthBloc`.
6. Split bootstrap from app composition: keep `lib/main.dart` focused on initialization and introduce `lib/app/app.dart` without changing auth/business behavior.
7. Remove `flutter_neumorphic_plus` early (decision taken during implementation): it still depends on the legacy `flutter/material.dart` localizations, which would otherwise require a deprecated `GlobalMaterialLocalizations` bridge. Replace `NeumorphicTheme`, `NeumorphicAppBar`, `NeumorphicButton` and `NeumorphicIcon` in `category_list.dart`, `category_form.dart`, `account_form.dart` and `transaction_detail.dart` with plain `material_ui` widgets (`AppBar`, `FilledButton`, `Icon`), so `MaterialApp` only needs `material_ui`'s `GlobalMaterialLocalizations.delegates`.
8. Resolve new analyzer errors and warnings and update only tests affected by these changes.

## Outcome (implemented)

- 109 files moved to `material_ui`; `dart fix` applied 393 fixes; 65 `withOpacity` → `withValues`; 3 `Form.onWillPop` → `PopScope.onPopInvokedWithResult`; 694 deprecated Font Awesome getter aliases replaced in `lib/utils/font_awesome_icon_catalog.dart` (stored catalog keys unchanged).
- `flutter analyze`: 0 errors, 0 warnings, 0 deprecations; 51 infos remain (`constant_identifier_names`, `library_private_types_in_public_api`, `use_build_context_synchronously`, `overridden_fields`, `library_prefixes`), left for the stages that rewrite those files.
- All 32 widget tests pass; `flutter build apk --debug` succeeds.

## Acceptance criteria

- No `package:flutter/material.dart` import remains in application Dart code; code compiles with `material_ui`.
- No deprecation warnings remain from the migrated API surface; no new analyzer warnings are introduced.
- Root setup no longer forces an iOS platform theme, rebuilds/initializes all blocs eagerly, or applies system UI styling from `build`.
- Artificial delays and item-builder-triggered animation are removed without breaking loading or navigation behavior.
- Existing tests pass and Android debug build succeeds.

## Verification

```sh
flutter pub get
dart fix --apply
flutter analyze
flutter test
flutter build apk --debug
```

Run the analyzer and tests after the edits; the commands above are validation requirements, not a substitute for inspecting automated fixes.

## Out of scope

Design-system construction, router replacement, screen redesign, backend changes, or broad unrelated lint cleanup.