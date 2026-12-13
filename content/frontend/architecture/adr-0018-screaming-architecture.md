# ADR-0018: Screaming Architecture — Capabilities as Top-Level Boundaries

- **Status:** Accepted
- **Date:** 2026-08-20
- **Supersedes the structural decisions in:** ADR-0017 (its fitness-function approach is retained
  and extended)

## Context

`logs/SCREAMING_ARCHITECTURE.md` §18 defines the repository tree as an architectural test:

> If framework, library, and platform names were hidden, could a competent engineer determine what
> product this repository implements and what its major capabilities are?

Applying that test to the previous tree produced three failures.

### 1. Two top-level "features" named after UI chrome, implementing one capability

`features/navbar/` and `features/mobile-menu/` were separate top-level boundaries. Measured, they
consumed the **identical** four domains — `i18n`, `region`, `currency`, `theme` — and each rendered
a control for the same four settings. They were not two capabilities; they were two
**presentations** of one capability: _the user reviews and changes their preferences_.

The consequence was the shotgun surgery §19 describes: adding a fifth preference required editing
two unrelated top-level folders. Neither folder name states a business capability — a navigation bar
is a presentation mechanism (§1, §2).

### 2. `shared/` — a boundary §7 names explicitly

`shared/` held seven unrelated responsibilities: `a11y`, `bootstrap`, `browser`, `components`, `ds`,
`persistence`, `test`. §7 permits such a boundary only when it "represents a coherent, explicitly
defined responsibility", and requires decomposition when "its responsibility cannot be described
without enumerating unrelated features". It could not.

### 3. A UI library inside domain policy

`theme/config/themes.ts` imported `react-icons`. The theme capability's policy — which preferences
exist, how they cycle, where they persist — depended on an icon library (§5, §6, §10).

## Decision

**Every top-level directory under `src/` is either a business capability, a named supporting
boundary, or the composition root. There is no generic parent.**

```text
src/
  app/               composition root: providers, shell, error boundary, bootstrap
  currency/          which currency the user sees prices in
  exchange-rates/    what money is worth, sourced from BanRep and Banxico
  geo-detection/     inferring the user's initial preferences from GPS, IP or device language
  greeting/          the localized greeting and converted price the product shows
  i18n/              which language the product speaks
  preferences/       reviewing and changing preferences (desktop bar and mobile menu)
  region/            which country's conventions format dates
  theme/             light, dark or system appearance
  accessibility/     announcement channels and focus resolution
  browser/           adapters over browser APIs: scroll lock, escape, media queries, motion
  design-system/     primitives and the ITCSS token/style layer
  storage/           guarded localStorage access
  architecture/      fitness functions and the source graph they run on
  testing/           cross-capability integration specs and shared test state reset
```

`features/` and `shared/` no longer exist. Capabilities sit at one uniform depth, so the tree
answers §12's questions — what capabilities exist, who owns a behavior, what is shared, where
external systems enter — without opening a file.

### Consequent moves

| From                                         | To                                  | Reason                                                   |
| -------------------------------------------- | ----------------------------------- | -------------------------------------------------------- |
| `features/navbar` + `features/mobile-menu`   | `preferences`                       | One capability, two presentations (§1, §19)              |
| `features/greeting`                          | `greeting`                          | Uniform capability depth (§12)                           |
| `shared/a11y`                                | `accessibility`                     | Named responsibility, not a generic parent (§7)          |
| `shared/browser`                             | `browser`                           | Platform adapters at the edge (§11)                      |
| `shared/persistence`                         | `storage`                           | Named responsibility (§7)                                |
| `shared/components` + `shared/ds`            | `design-system`                     | One design system, one public API (§7)                   |
| `shared/bootstrap`                           | `app/bootstrap`                     | Process startup belongs to the composition root          |
| `shared/test/arch`                           | `architecture`                      | Fitness functions are a first-class concern              |
| `shared/test/{act-utils,integration}`        | `testing`                           | Cross-capability test support                            |
| `PREFERENCE_ICONS` / `PREFERENCE_LABEL_KEYS` | `preferences/theme-presentation.ts` | Icons and labels are presentation, not theme policy (§5) |

`Button` and `Link` were deleted: unused by any production code, referenced by no document, and
costing 2.5 KB of CSS once the `design-system` barrel made them reachable (§13, §24).

## §15 Mandatory Principle Applicability Review

| §   | Principle                          | Classification | Note                                                                             |
| --- | ---------------------------------- | -------------- | -------------------------------------------------------------------------------- |
| 1   | Scream business capabilities       | APPLICABLE     | Top level is capabilities + named supporting boundaries                          |
| 2   | Capability before technology       | APPLICABLE     | No technical bucket at top level                                                 |
| 3   | Vertical feature ownership         | APPLICABLE     | `preferences` owns its state, UI, focus trap, announcements wiring               |
| 4   | KMP source sets                    | NOT APPLICABLE | Single-target web app; no Kotlin, no multiplatform source sets                   |
| 5   | Dependency direction               | APPLICABLE     | Enforced; `react-icons` removed from `theme` policy                              |
| 6   | No framework-centric architecture  | CONFLICTING    | See conflict 1                                                                   |
| 7   | No generic dumping grounds         | APPLICABLE     | `shared/` dissolved; forbidden names asserted by test                            |
| 8   | Feature isolation                  | APPLICABLE     | Barrel-only imports and acyclicity asserted                                      |
| 9   | Public APIs express domain meaning | APPLICABLE     | `preferences`, `exchange-rates`, `geo-detection`, `greeting`                     |
| 10  | Use cases discoverable             | APPLICABLE     | Each capability owns its rules; UI holds none exclusively                        |
| 11  | Infrastructure at the edges        | APPLICABLE     | `browser`, `storage`, and each capability's `adapters/`                          |
| 12  | Architecture visible in the tree   | APPLICABLE     | Uniform capability depth                                                         |
| 13  | Principles govern, patterns do not | APPLICABLE     | See conflict 2                                                                   |
| 14  | Conflicts resolved explicitly      | APPLICABLE     | Two conflicts recorded below                                                     |
| 15  | Applicability review               | APPLICABLE     | This table                                                                       |
| 16  | Enforcement automated              | APPLICABLE     | `src/architecture/screaming-architecture.spec.ts`                                |
| 17  | Fitness tests                      | APPLICABLE     | Graph, boundaries, direction, domain independence                                |
| 18  | Tree is a test                     | APPLICABLE     | Declared-boundary assertion fails on any new top-level directory                 |
| 19  | Change locality                    | APPLICABLE     | Adding a preference is now one boundary                                          |
| 20  | Shared code earns its status       | APPLICABLE     | Four supporting boundaries, each with a stated responsibility                    |
| 21  | Platform differences honest        | NOT APPLICABLE | One platform: the browser                                                        |
| 22  | Tests follow ownership             | APPLICABLE     | Specs colocated; cross-capability specs in `testing/`                            |
| 23  | Exceptions require evidence        | APPLICABLE     | Register below                                                                   |
| 24  | Evidence proportional to cost      | APPLICABLE     | Domain names (`i18n`, `theme`, `region`, `currency`) deliberately left unchanged |
| 25  | Definition of done                 | APPLICABLE     | Checklist satisfied; see Verification                                            |
| 26  | Final acceptance test              | APPLICABLE     | All four levels evidenced                                                        |

## §14 Explicit Conflict Resolutions

### Conflict 1 — §6 (no framework-centric architecture) vs §13 (patterns must not dictate structure)

1. **Principles in conflict:** §5/§6 say business rules must not depend on framework types. §13/§5
   say dependency inversion must not become "an interface for every class".
2. **Drivers:** Every capability's state is `@preact/signals-react`. Replacing it would touch all of
   them.
3. **Alternatives:** (a) wrap signals behind a per-capability state port; (b) accept signals as the
   application's chosen state mechanism.
4. **Selected trade-off:** (b).
5. **Why it dominates:** Signals are the app's uniform state mechanism, not a leaked vendor model.
   Wrapping them would add an indirection per capability protecting a variation nobody has requested
   — exactly the speculative abstraction §13 and §24 forbid. The genuine leak (an icon library in
   theme policy) was removed, which is what §5 actually targets.
6. **Consequences:** A future state-library migration touches every capability's `signals/`
   directory. Signals are confined to `signals/`, so the blast radius is enumerable.
7. **Reversible:** Yes — introducing ports later is additive.

### Conflict 2 — §3/§20 (shared code must earn its status) vs DRY

1. **Principles in conflict:** §3 and §20 warn against sharing because code "looks similar"; DRY
   warns against duplicated knowledge.
2. **Drivers:** `preferences` renders three near-identical selector controls and three
   near-identical mobile sections.
3. **Alternatives:** (a) keep the duplication; (b) extract `SettingDropdown` /
   `MobileMenuSettingSection` **inside** `preferences`; (c) extract into a supporting boundary.
4. **Selected trade-off:** (b).
5. **Why it dominates:** The three selectors have the same semantics and change for the same reason
   (a preference is added or its announcement contract changes), satisfying §20's tests. Keeping the
   abstraction inside the owning capability avoids the false coupling §3 warns about.
6. **Consequences:** `preferences` owns a small internal abstraction; no other boundary depends on
   it.
7. **Reversible:** Yes — inlining is local.

## §23 Architectural Exception Register

### EX-01 — Test-support boundaries have no public barrel

- **Scope:** `src/architecture`, `src/testing`
- **Rule violated:** §1/§7 expectation that every top-level boundary exposes a public entry point
- **Reason:** Neither ships in the bundle; both are consumed only by the test runner, which resolves
  files directly. A barrel would be an unused public API.
- **Evidence:** `TEST_SUPPORT` in `source-graph.ts` excludes them from `isProduction`; no production
  file imports either boundary — asserted by the dependency-direction tests.
- **Trade-off:** Slightly less uniform tree, for no unused API surface.
- **Risk:** Low. Production code importing them would fail the boundary tests.
- **Owner:** Architecture
- **Review condition:** If either boundary ever ships in the production bundle.

### EX-02 — `geo-detection` has adapters but no `ports/`

- **Scope:** `src/geo-detection`
- **Rule violated:** the ports/adapters symmetry the other five capabilities follow
- **Reason:** Its only consumer contract is `useGeoDetection`'s options type. A `ports/` directory
  would exist purely for symmetry — the structure §13 forbids.
- **Evidence:** `DOMAINS_WITHOUT_A_DECLARED_PORT` in the design-system fitness spec records it, so
  the exemption is visible rather than silent.
- **Trade-off:** Asymmetry, for no ceremonial indirection.
- **Risk:** Low.
- **Owner:** Architecture
- **Review condition:** If a second consumer or a second detection strategy needs the contract.

### EX-03 — `jest.config.ts` retains two comments and a stale coverage-exclusion pattern

- **Scope:** `jest.config.ts`
- **Rule violated:** ADR-0016 zero-comment policy
- **Reason:** A repository hook blocks all edits to that file, including comment-only ones.
- **Evidence:** The zero-comment fitness function scopes to `src/**`. The stale
  `!src/shared/test/**` pattern is now inert — and its inertness is beneficial: `src/architecture`
  and `src/testing` are consequently covered, which forced real tests for the fitness machinery.
- **Trade-off:** Two comments outside enforcement, in exchange for not fighting the hook.
- **Risk:** Low; cosmetic.
- **Owner:** Repository owner (hook author)
- **Review condition:** When the hook is relaxed or the file is intentionally edited.

## Verification (§26)

| Level                    | Evidence                                                                   |
| ------------------------ | -------------------------------------------------------------------------- |
| 1 — Product scream       | Top level lists capabilities; no `features/`, `shared/`, `utils/`, `core/` |
| 2 — Boundary integrity   | 0 reach-ins past barrels, 0 cycles, 0 supporting→capability edges          |
| 3 — Principle compliance | Review table above; 2 conflicts resolved; 3 exceptions registered          |
| 4 — Automated evidence   | 25 assertions in `screaming-architecture.spec.ts`, run by `pnpm test`      |

Full gate: 964 unit tests at 100% statements/branches/functions/lines, 215/215 e2e, clean types,
lint, format, dependencies, CSS, and all bundle budgets.

## Consequences

### Positive

- Adding a preference is one boundary's change instead of two.
- The declared-boundary test fails on any new top-level directory, so the tree cannot silently
  erode.
- Theme policy no longer depends on an icon library.
- 2.5 KB of CSS for unused primitives removed.

### Negative

- Every import path under `src/` changed; the diff is large and history for moved files needs
  `git log --follow`.
- `preferences` is the largest boundary (two presentations, ten components). If a third presentation
  appears, its internal organization should be revisited.

## References

- logs/SCREAMING_ARCHITECTURE.md
- docs/architecture/adr-0017-module-boundaries-and-fitness-functions.md
- docs/architecture/adr-0016-zero-comment-policy.md
- src/architecture/screaming-architecture.spec.ts
