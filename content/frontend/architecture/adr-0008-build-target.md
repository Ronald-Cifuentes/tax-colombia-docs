# ADR-0008: Browser Support Matrix / Vite Build Target

- **Status:** Accepted
- **Date:** 2026-07-09

## Context

During bundle optimization work, `build.target: 'esnext'` was set in `vite.config.ts` to reduce
transpilation and polyfill overhead. This decision was motivated by the React 19 runtime floor
(measured at 175.9 KB on 2026-07-09) combined with the project's required dependencies (react-icons,
signals), which made older-target transpilation impractical within bundle constraints.

## Decision

**Keep `build.target: 'esnext'`** and declare the browser support matrix explicitly:

| Browser       | Minimum supported |
| ------------- | ----------------- |
| Safari / iOS  | 15.4+             |
| Chrome / Edge | 91+               |
| Firefox       | 90+               |

## Rationale

1. This is a mobile-first, evergreen-browser SPA with no enterprise legacy-browser requirement.
2. The excluded versions are 2021-2022 era; their 2026 traffic share is negligible for this
   project's audience.
3. Transpiling to older targets adds bundle weight against an already structurally tight budget (see
   `docs/performance/budgets.md`).

## Consequences

- Any future requirement to support browsers older than the matrix above must revisit this ADR and
  re-budget the resulting bundle growth (transpilation + polyfills).
- E2E coverage runs on evergreen Chromium; the matrix is enforced by policy, not by CI matrix
  testing. If a compatibility guarantee becomes contractual, add cross-browser CI.

## References

- vite.config.ts (`build.target`)
- docs/performance/budgets.md
