# Piggy Flutter Design Guide

## Purpose

This document is the visual source of truth for the Piggy Flutter app. The direction is a calm, readable finance app with selective liquid-glass surfaces. Use it when building new screens and when gradually bringing existing screens into alignment.

Liquid glass is a surface treatment, not a reason to blur every panel. Financial information should remain clear, legible, and easy to scan.

## Design principles

- **Consistent foundation:** Screens share one app canvas, typography system, and component language. A page should not introduce its own background or palette without a clear product reason.
- **Glass with restraint:** Use translucent, softly layered glass for floating navigation and lightweight controls. Keep dense content such as transaction lists, forms, and reports on solid, high-contrast surfaces.
- **Readable first:** Text, amounts, chart labels, and controls must remain legible over every surface. Blur and transparency must never be required to understand financial data.
- **Purposeful color:** Use color to communicate hierarchy and financial meaning, not as decoration. Income and expense colors are semantic and should not be repurposed.
- **Adaptive by default:** Preserve safe areas and support compact and expanded layouts; glass effects must not obscure content or controls.

## Shared visual system

### Color and backgrounds

- `lib/design_system/tokens/piggy_tokens.dart` is the source of truth for the shared canvas, surfaces, semantic colors, spacing, radii and glass tint. Use `PiggyTokens.of(context)` rather than screen-level constants.
- Use `surface` for content that needs a stable reading surface (white in light, near-black in dark) and `surfaceMuted` for input fills and secondary blocks. Translucent surfaces belong on floating or secondary UI, not behind dense text.
- The brand seed is teal `#54D3C2` (`PiggyTheme.seedColor`); the Material 3 `ColorScheme` is generated from it per brightness. Income, expense and transfer colors are semantic and tuned per theme for WCAG AA on `surface`.
- Prefer `Theme.of(context).colorScheme` and named `PiggyTokens` values over screen-local color literals. Add or adjust shared tokens centrally when the system needs a color that does not exist yet.
- Use a different background only when a screen has a specific, intentional product need; document the exception and keep its text contrast accessible.

#### Token reference

Values below mirror `PiggyTokens.light` / `PiggyTokens.dark`; the Dart file wins if they ever disagree.

| Token | Light | Dark | Use |
|---|---|---|---|
| `canvas` | `#F2F3F8` | `#101216` | Page background behind every screen and under the glass chrome |
| `surface` | `#FFFFFF` | `#1C1F26` | Cards, sections, list rows, dialogs, sheets content |
| `surfaceMuted` | `#E9ECF2` | `#262A33` | Input fills, secondary blocks, skeleton base |
| `income` | `#1E7B34` | `#6FD38A` | Positive amounts only |
| `expense` | `#C62828` | `#FF8A80` | Negative amounts only |
| `transfer` | `#1565C0` | `#82B1FF` | Transfers between own accounts only |
| `glassTint` | `#FFFFFF` @ 60% | `#1C1F26` @ 40% | Glass chrome tint (applied by the design system) |
| `glassBorder` | `#FFFFFF` @ 50% | `#FFFFFF` @ 20% | Glass chrome edge highlight |

- **Spacing (`tokens.spacing`):** `xs` 4, `s` 8, `m` 12, `l` 16, `xl` 24, `xxl` 32. Horizontal gutters and card padding use `l`; pick every other gap from this scale rather than raw numbers.
- **Radii (`tokens.radii`):** `card` 20, `sheet` 28, `pill` 999. Inputs use half the card radius; dialogs and sheets use `sheet`.

#### Theme mode

- Light and dark are both first-class. The app follows the system setting by default; Settings offers System / Light / Dark, persisted by `ThemeModeCubit`.
- Always design and review a screen in both themes. Never branch on brightness inside a screen to pick colors; read tokens or the `ColorScheme` instead.

### Typography

- WorkSans (`PiggyTheme.fontFamily`) is the only font family. Use the shared `Theme.of(context).textTheme` styles for headings, labels, and body content.
- Render money with `PiggyAmountText`, which applies semantic colors and tabular figures and scales down instead of overflowing.
- Keep amounts easy to scan and distinguish primary totals from supporting metadata through the shared type hierarchy, not one-off font styling.
- Avoid introducing page-specific font families or arbitrary text sizes.

### Surfaces and liquid glass

- Keep the page canvas consistent; create hierarchy with content surfaces, spacing, and elevation rather than unrelated page colors.
- Apply glass to navigation, app bars, toolbars, add actions, sheets, dialogs and toasts. Keep tint, blur, border and shape consistent through the `lib/design_system/` wrappers.
- Preserve opaque or sufficiently contrasted surfaces for forms, tables, transaction rows, charts, and other information-dense content.
- Provide a readable fallback when translucency has little background detail to reveal; do not make glass the only affordance or rely on blur for separation.

### Components and layout

- Prefer shared Flutter theme styles and reusable widgets over recreating buttons, fields, cards, and navigation styles on each page.
- Keep spacing, corner treatment, and control states consistent within a screen and across related screens.
- Respect device insets and the existing adaptive layouts; page backgrounds should extend consistently behind system and navigation areas.
- Make selected, disabled, focused, loading, and error states distinguishable without relying on color alone.

### Navigation

- Four tabs (Overview, Transactions, Accounts, Profile) plus a contextual glass add action: it creates an account on Accounts and a transaction everywhere else. Each tab keeps its own stack and scroll position.
- Categories, Reports and Settings are reached from Profile; there is no drawer. Detail and form screens are pushed routes (see `lib/app/routes.dart`) and keep their back behavior and results.
- Compact layouts use the bottom glass bar; when a side strip is available (landscape, dual-screen) navigation moves to the vertical rail.

### Motion, feedback and accessibility

- Motion is short and functional: a staggered section entrance via `PiggyEntrance` and the skeleton shimmer. Both are static under reduce motion; do not add per-screen animation controllers or artificial delays.
- Haptics confirm destructive or committing gestures (currently swipe-to-delete). Do not add haptics to ordinary taps.
- Feedback uses `PiggyToast`; confirmations use `PiggyConfirmDialog`. Do not use `SnackBar` or ad-hoc dialogs.
- Glass falls back to opaque surfaces under reduce transparency or high contrast (`PiggyGlassSurface`, `PiggyDesignScope`).
- Text meets WCAG AA in both themes, tap targets are at least 48 dp and labeled, and layouts must survive 200% text scale. `test/accessibility_test.dart` enforces contrast and tap targets for the tab screens and transaction form, and rejects `Color(0x…)` / `Colors.*` (other than `Colors.transparent`) in `lib/screens`, `lib/features`, `lib/login` and `lib/splash`.

## Components and implementation guidance

- Use `PiggyScaffold` for routed screens and the shared `Piggy*` component catalog for content, controls, overlays, feedback and async states. Screens must not import `liquid_glass_widgets` directly.
- `PiggyTheme.light()` and `PiggyTheme.dark()` define the single theme source. `ThemeModeCubit` supports System, Light and Dark selection; semantic income, expense and transfer colors remain distinct.
- `liquid_glass_widgets` is an implementation dependency of `lib/design_system/`, not a screen-level API. Provide a readable fallback and respect the library's accessibility settings.
- When migrating a screen, remove accidental local background overrides and use shared canvas and surfaces. Keep semantic colors, safe areas, adaptive layouts and meaningful contrast intact.
- The delegatable stages, implementation conventions and acceptance gates are documented in [`docs/modernization/README.md`](docs/modernization/README.md).

### Component catalog

Everything below is exported from `package:piggy_flutter/design_system/design_system.dart` unless noted. `ComponentGallery` (`lib/design_system/gallery/`, debug-only route `/dev/gallery`) renders the catalog in light and dark and is covered by goldens.

| Area | Components | Use |
|---|---|---|
| Foundation | `PiggyTokens` (`PiggySpacing`, `PiggyRadii`), `PiggyTheme.light()/dark()`, `PiggyDesignScope` | Colors, spacing, radii, glass tint and themes, read via `PiggyTokens.of(context)`. `PiggyDesignScope` (in `MaterialApp.builder`) propagates reduce motion, reduce transparency and high contrast. |
| Glass bootstrap | `PiggyGlassSetup` | `initialize()` before `runApp`; `wrap()` at the app root enables adaptive glass quality and theme brightness. |
| Page structure | `PiggyScaffold` | Routed screens: canvas background, glass large-title app bar with actions, optional search bar, pull to refresh, add action and bottom toolbar. |
| Navigation | `PiggyNavigationShell`, `PiggyNavBar`, `PiggyNavRail`, `PiggyNavDestination`, `PiggyAddButton` | `PiggyNavigationShell` pins navigation chrome above the app navigator so tab items stay put during route transitions. Use the bottom glass bar on compact layouts, the vertical rail (via `SideBarView`) in the side strip, and the glass add action. Every destination has a tooltip and selected semantics. |
| Content | `PiggyCard`, `PiggySection`, `PiggyListTile`, `PiggyAmountText` (`PiggyAmountType`) | Solid surfaces for dense data; amounts use semantic income/expense/transfer colors and tabular figures. |
| Inputs | `PiggyTextField`, `PiggyDropdown`, `PiggySegmentedControl` (`PiggySegment`), `PiggySearchBar` | Form fields and filters; the segmented control and search pill keep targets at 48 dp or more. |
| Overlays and feedback | `PiggySheet`, `PiggyConfirmDialog`, `PiggyToast` (`PiggyToastType`) | Glass sheets, confirmation dialogs and toasts. |
| Async states | `PiggySkeleton`, `PiggyEmptyState`, `PiggyErrorState` | Loading, empty and error with retry; the skeleton shimmer stops under reduce motion. |
| Motion and gestures | `PiggyEntrance`, `PiggySwipeActions` (`PiggySwipeAction`) | Staggered section entrance, rendered static under reduce motion. Glass swipe actions on list rows, also exposed as custom semantics actions. |
| Glass primitive | `PiggyGlassSurface` | Chrome-only glass with an opaque fallback under reduce transparency or high contrast. |
| Shared screens | `LedgerScreen` (`lib/features/ledger/`) | Account and category transaction ledgers built from the components above. |

Legacy `PiggyAppTheme`, `lib/widgets/common/`, neumorphic styling and the old home bar widgets were removed; do not reintroduce screen-level themes, neumorphic surfaces or `Color(0x…)` literals. When a component is missing, add it to `lib/design_system/` (with a gallery entry and test) rather than building it inside a screen.

## Applying the guide

Use this guide as the review checklist for new UI and migrated screens. Follow the stage briefs in `docs/modernization/`; do not treat a screen as migrated until it uses the shared theme and component contracts.