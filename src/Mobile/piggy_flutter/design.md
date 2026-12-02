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

- Use `PiggyAppTheme.background` (`#F2F3F8`) as the shared app canvas for screens and page backgrounds.
- Use shared theme surface colors (normally white) for content that needs a stable reading surface. Translucent surfaces belong on floating or secondary UI, not behind dense text.
- Use the existing teal accent (`#54D3C2`) as the intended brand direction and retain the existing semantic income and expense colors for financial values.
- Prefer `Theme.of(context).colorScheme` and named `PiggyAppTheme` tokens over screen-local color literals. Add or adjust shared tokens centrally when the system needs a color that does not exist yet.
- Use a different background only when a screen has a specific, intentional product need; document the exception and keep its text contrast accessible.

### Typography

- Use the shared `Theme.of(context).textTheme` styles for headings, labels, and body content.
- Keep amounts easy to scan and distinguish primary totals from supporting metadata through the shared type hierarchy, not one-off font styling.
- Avoid introducing page-specific font families or arbitrary text sizes.

### Surfaces and liquid glass

- Keep the page canvas consistent; create hierarchy with content surfaces, spacing, and elevation rather than unrelated page colors.
- Apply glass to selected floating elements such as navigation or compact toolbars. Keep its tint, blur, border, and shape consistent across those components.
- Preserve opaque or sufficiently contrasted surfaces for forms, tables, transaction rows, charts, and other information-dense content.
- Provide a readable fallback when translucency has little background detail to reveal; do not make glass the only affordance or rely on blur for separation.

### Components and layout

- Prefer shared Flutter theme styles and reusable widgets over recreating buttons, fields, cards, and navigation styles on each page.
- Keep spacing, corner treatment, and control states consistent within a screen and across related screens.
- Respect device insets and the existing adaptive layouts; page backgrounds should extend consistently behind system and navigation areas.
- Make selected, disabled, focused, loading, and error states distinguishable without relying on color alone.

## Implementation guidance

- `lib/theme/piggy_app_theme.dart` contains shared palette and typography values; use these rather than defining screen-specific equivalents.
- `lib/main.dart` currently builds an inline `ThemeData`, while `PiggyAppTheme.buildLightTheme()` defines a different primary color and scaffold background. Treat the values in this guide as the target direction, and reconcile those theme definitions centrally as screens are migrated; avoid adding more competing theme configurations.
- `liquid_glass_widgets` is already used by the app, including the floating navigation. Reuse the established approach for appropriate glass elements rather than applying blur indiscriminately.
- When updating an existing screen, remove accidental local background overrides and use the shared canvas and surfaces. Keep intentional semantic colors, such as income and expense, intact.

## Applying the guide

Use this guide as the review checklist for new UI and incremental cleanup of existing pages. Adding this document does not automatically change the current screens; visual consistency requires migrating page-level styles to the shared theme over time.