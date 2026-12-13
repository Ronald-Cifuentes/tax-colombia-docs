# ADR-0016: Zero Comment Policy

- **Status:** Accepted
- **Date:** 2026-08-11

## Context

Code comments rot. They duplicate what the code should already communicate, hide unclear naming
behind explanatory text, and fall out of sync with the implementation they purport to describe. This
codebase enforces self-explanatory code through naming and structure.

## Decision

**No comments in source or configuration files.**

### Scope

This policy binds:

- All source files (`*.ts`, `*.tsx`, `*.js`, `*.jsx`)
- All style files (`*.scss`, `*.css`)
- All configuration files (`*.json`, `*.yaml`, `*.yml`, shell scripts)
- Code samples in documentation (to model the policy)

This policy does NOT bind:

- Documentation prose in Markdown files (explanatory text is the purpose of documentation)
- ADR narrative sections (this very document)

### Prohibited Markers

- `//`, `/* */` (JS/TS/CSS)
- `#` (shell, YAML, Python)
- `<!-- -->` (HTML/XML/Markdown in source)
- JSDoc, docstrings, TODO/FIXME/HACK/XXX annotations

### Allowed Exceptions (Machine-Required Pragmas Only)

- License headers
- Shebangs (`#!/usr/bin/env`)
- TypeScript reference directives (`/// <reference />`)
- TypeScript ignore/expect-error (`@ts-ignore`, `@ts-expect-error`, `@ts-nocheck`)
- ESLint/Prettier/Stylelint directives (`eslint-disable`, `prettier-ignore`)
- Bundler/coverage pragmas (`@vite-ignore`, `istanbul ignore`)
- CSS charset declarations (`@charset`)

### What to Do Instead

1. **Rename** - unclear variable or function? Rename it until the purpose is obvious.
2. **Extract** - complex expression? Extract a named constant or function.
3. **Document externally** - design rationale lives in ADRs (`docs/architecture/adr-*.md`); binding
   HTTP interfaces live in `../docs/admin-api.md`.

## Enforcement

- **Code review:** Reviewers reject diffs containing comments outside the allowed-exception list.
- **Verification scan:**
  ```
  rg '^\s*(//|/\*|#(?!!)|\<\!--)' --type-add 'src:*.{ts,tsx,js,jsx,scss,css}' --type src
  ```
  The pragma keep-list defines the only survivors.
- **Automated fitness function:** `src/architecture/screaming-architecture.spec.ts` scans every
  `src/**/*.ts(x)` file and fails the test suite on any comment outside the pragma keep-list. This
  runs on every `pnpm test`, so the policy is enforced by the build rather than by reviewer
  vigilance. See ADR-0017.
- **Pre-commit:** The format/lint/ts-check/knip pipeline catches the remaining issues.

## Consequences

### Positive

- Code stays the single source of truth; no stale prose to maintain.
- Forces extraction and renaming at PR time, improving long-term readability.
- Eliminates TODO/FIXME debt accumulation.

### Negative

- Design rationale must land in ADRs or `../docs/admin-api.md` at PR time or it is lost; discipline
  required.
- Onboarding engineers must consult ADRs for "why" context that would otherwise live inline.
- Slightly more extraction/renaming work during code review.

## References

- ../docs/admin-api.md
- docs/architecture/adr-0017-module-boundaries-and-fitness-functions.md
