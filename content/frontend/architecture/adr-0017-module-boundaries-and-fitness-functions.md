# ADR-0017: Module Boundaries Enforced by Fitness Functions

- **Status:** Accepted
- **Date:** 2026-08-20

## Context

The codebase already grouped code by capability (`i18n/`, `theme/`, `region/`, `currency/`,
`exchange-rates/`, `geo-detection/`, `features/*`, `shared/*`), and each capability already exposed
an `index.ts` barrel. Nothing enforced any of it.

An audit against the engineering standard found that the intended structure had eroded in ways no
test could detect:

- `src/app` — the composition root — imported `preferences` and `greeting`, inverting the dependency
  direction: the stable shared layer depended on the most volatile layer.
- Consumers routinely bypassed barrels and imported module internals directly
  (`../../region/signals/region-signal`, `../../i18n/config/locales`, …), so a module's public
  surface was whatever anyone happened to import.
- `preferences` reached into `preferences/signals/announcement-signal`, a cross-feature dependency
  on another feature's private state.
- `useFocusTrap` resolved its focus-restoration target with
  `document.querySelectorAll('[data-testid="app-navbar-language-trigger"], …')`, making production
  focus management depend on test identifiers belonging to a different feature.
- The two files named "architecture tests" (`architecture.spec.ts`, `design-system.spec.ts`)
  asserted only that imported symbols were defined and that two components were not the same object.
  They passed regardless of the structure, and duplicated type-guard assertions that already lived
  in each domain's own spec.

Architecture that is not verified is a description, not a constraint (Standard §0.12, §32.15,
§32.16).

## Decision

**Define the module graph explicitly and verify it with fitness functions that fail the build.**

### Module unit

A module is one of:

| Pattern                            | Example                                   |
| ---------------------------------- | ----------------------------------------- |
| `src/app`                          | composition root                          |
| `src/<domain>`                     | `src/i18n`, `src/theme`                   |
| `src/features/<feature>`           | `src/preferences`                         |
| `src/shared/<area>`                | `src/accessibility`                       |
| `src/design-system/primitives/<C>` | `src/design-system/primitives/IconButton` |

Every module exposes exactly one public entry point: its `index.ts`.

### Rules

1. **Every module has a barrel.** `src/testing` is the single exception — it is test support, not a
   runtime module.
2. **No production import reaches past another module's barrel.** Internals are internal.
3. **Domain modules depend on neither features, nor the composition root, nor shared components.**
4. **Shared modules depend on neither features nor the composition root.**
5. **Only the composition root (`src/app`) may depend on features** — features may compose one
   another through barrels.
6. **The module dependency graph is acyclic.**
7. **Production code never selects elements by `data-testid`.**
8. **Source files carry no comments** beyond the machine pragmas ADR-0016 allows.

### Where the rules live

`src/architecture/source-graph.ts` parses the source tree and resolves every relative import to its
owning module. `src/architecture/screaming-architecture.spec.ts` asserts the eight rules against
that graph. `src/architecture/design-system.spec.ts` asserts the design-system contract: identical
token names in both themes, no theme-invariant value duplicated across themes, colour literals only
in the palette, namespaced and unique storage keys, and complete locale/region/currency catalogues.

### Structural changes made to satisfy the rules

- `src/app` → `src/app` (composition root, may depend on features).
- `ErrorBoundary` became a pure presentational component taking `title`, `reloadLabel` and an
  injected `onReload`; the i18n wiring moved to `src/app/AppErrorBoundary.tsx`.
- Announcement channels moved from `preferences/signals/announcement-signal.ts` to
  `src/accessibility`, built once by `createAnnouncementChannel()` instead of four copies.
- `useFocusTrap` now takes a `resolveFocusOnRelease` callback; `Navbar` resolves the first visible
  focusable inside its own desktop-controls container. No test identifiers in production code.
- New supporting boundaries for accessibility, browser adapters, storage and design tokens. ADR-0018
  later renamed these to `accessibility/`, `browser/`, `storage/` and `design-system/` and dissolved
  the `shared/` parent.
- `src/design-system/styles/settings/breakpoints.ts` is the TypeScript source of truth for the
  breakpoint scale; a fitness test asserts it agrees with `_breakpoints.scss`.

## Consequences

### Positive

- The structure is now falsifiable: violating any rule fails `pnpm test`.
- A module's public API is its barrel, so internals can be refactored without breaking consumers.
- Removing the `data-testid` coupling means renaming a test id can no longer break production focus
  management.
- Test-support code (`src/testing`) is exempt by design, so tests stay free to reach wherever they
  need.

### Negative

- Removing duplication cost compressed bundle size: the main chunk shrank uncompressed (241 297 ->
  241 271 B) but grew gzipped (75 916 -> 76 252 B), because DEFLATE encodes repeated token sequences
  almost for free. The gzip budget moved 76 000 -> 76 800 B; see `docs/performance/budgets.md`
  Revision 12.

- Adding a module means adding a barrel; the fitness test will say so.
- Cross-module access requires exporting through the barrel, which is a deliberate act.
- The source-graph parser is a regex over import statements, not a TypeScript program. It sees
  static relative imports and dynamic `import('...')` calls; it does not resolve path aliases.

## References

- docs/architecture/adr-0001-architecture-style.md
- docs/architecture/adr-0016-zero-comment-policy.md
- ../docs/admin-api.md
- logs/Standard.md §32.15, §32.16, §45, §54, §72
