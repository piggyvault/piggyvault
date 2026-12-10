# Stage 1 — Roadmap and agent briefs

## Goal

Provide a versioned, delegatable implementation contract for the liquid-glass modernization, including the 2026 Flutter decision, confirmed design choices, sequential dependencies, coding conventions and stage acceptance gates.

## Prerequisites

- The app has been inspected sufficiently to identify the current root, theme, shell, screen and test entry points.
- The product direction is confirmed: chrome-only glass, light/dark mode, same cross-platform look, `go_router`, and in-app `Piggy*` wrappers.

## Files to create or update

- `docs/modernization/README.md` — verdict, decisions, dependencies and definition of done.
- `docs/modernization/00-conventions.md` — shared implementation rules.
- `docs/modernization/01-roadmap-and-briefs.md` through `07-cleanup-polish.md` — this brief and six implementation briefs.
- `design.md` — the target token/component visual source of truth.

## Work steps

1. Record the Flutter-in-2026 verdict and the confirmed architecture/design decisions without making unsupported platform claims.
2. Set out in-scope/out-of-scope boundaries, stage order and dependency graph; identify where parallel screen work is safe.
3. Define conventions for `material_ui`, token use, `Piggy*` components, glass boundaries, accessibility and tests.
4. Write a self-contained implementation brief for each stage, including goal, prerequisites, source files, steps, acceptance criteria, verification and out-of-scope items.
5. Update `design.md` to reference `PiggyTokens`, themes, shared components and chrome-only glass as the visual contract.
6. Check all internal links, stage numbering, source paths and validation commands for consistency.

## Acceptance criteria

- The overview gives a clear Flutter verdict and captures all confirmed user decisions.
- Seven numbered briefs exist: this documentation stage plus six subsequent implementation stages.
- Each implementation brief is actionable without requiring an agent to infer the shared conventions or acceptance gates.
- The stage dependency graph does not direct agents to run dependent work early.
- `design.md` and the modernization docs agree on the source of truth and glass boundaries.

## Verification

```sh
git diff --check
```

Review every Markdown link and ensure each referenced source path exists or is explicitly identified as a path to verify before implementation. This documentation-only stage does not require Flutter tests or builds.

## Out of scope

Application-code changes, dependency installation, screen migration, or claiming implementation work is complete merely because it is planned.