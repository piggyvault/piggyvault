# Modernization conventions

These rules apply to every stage and every agent working on it.

## Imports and design-system boundary

- Use `package:material_ui/material_ui.dart`; do not add `package:flutter/material.dart` imports.
- Screens import shared components from `lib/design_system/design_system.dart` (or a narrower design-system export where appropriate).
- Screens must not import `liquid_glass_widgets` directly. Glass effects, configuration and fallbacks belong in `lib/design_system/`.
- Use `PiggyTokens.of(context)` and the active `ThemeData` for colors, spacing, radii and typography. Do not introduce local color literals or new screen-level palette constants.
- Use `Piggy*` components for shared page structure, surfaces, controls, overlays, feedback and async states. Keep dense content opaque and legible; glass is for chrome only.

## Behavior and accessibility

- Preserve existing BLoC contracts and backend behavior; change business logic only when a planned integration requires it.
- Keep loading, empty and error states distinct. Retry actions must call the existing reload path.
- Preserve semantics labels, safe areas, adaptive layouts, keyboard behavior and large text scaling.
- Respect reduced motion and reduced transparency through the glass accessibility integration; do not add fake delays.
- Do not remove tests until equivalent behavior is covered by replacement tests.

## Code and verification

- Follow the surrounding Dart style, use `const` where valid, and keep edits scoped to the current brief.
- Do not add a dependency unless it is in the roadmap or justified in the brief and reviewed first.
- For each stage, run the focused tests first, then the required broader checks; report commands and outcomes accurately.
- Do not hide analyzer or test failures by weakening assertions, disabling tests, or suppressing diagnostics without an explicit documented reason.

## Planned component responsibilities

- `PiggyScaffold`: shared canvas, glass large-title chrome, safe-area/inset handling, scroll-edge fade and optional refresh/search/toolbars.
- `PiggyCard`, `PiggySection`, `PiggyListTile`, `PiggyAmountText`: consistent solid content surfaces, grouping, rows and semantic financial amounts.
- `PiggyTextField`, `PiggyDropdown`, `PiggySegmentedControl`, `PiggySearchBar`: themed inputs and controls.
- `PiggySheet`, `PiggyConfirmDialog`, `PiggyToast`: glass overlays and feedback.
- `PiggyEmptyState`, `PiggyErrorState`, `PiggySkeleton`: consistent async states, with retry where applicable.
- `PiggyNavBar`, `PiggyAddButton`: app navigation chrome and contextual create action.