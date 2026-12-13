# ADR-0013: Responsive Breakpoint Scale

- **Status:** Accepted
- **Date:** 2026-07-11
- **References:** ADR-0012 (Mobile Menu Breakpoint), Industry research (Tailwind, Bootstrap, MUI)

## Context

The application needed a standardized breakpoint scale aligned with industry conventions. The
original `$breakpoint-sm: 375px` was a device width, not a meaningful breakpoint for responsive
design.

### Industry Research (Verifiable References)

#### Tailwind CSS v3 Default Screens

Source: https://tailwindcss.com/docs/responsive-design

| Name | Width  |
| ---- | ------ |
| sm   | 640px  |
| md   | 768px  |
| lg   | 1024px |
| xl   | 1280px |
| 2xl  | 1536px |

#### Bootstrap 5 Breakpoints

Source: https://getbootstrap.com/docs/5.3/layout/breakpoints/

| Name | Width  |
| ---- | ------ |
| sm   | 576px  |
| md   | 768px  |
| lg   | 992px  |
| xl   | 1200px |
| xxl  | 1400px |

#### Material UI (MUI) v5 Breakpoints

Source: https://mui.com/material-ui/customization/breakpoints/

| Name | Width  |
| ---- | ------ |
| xs   | 0px    |
| sm   | 600px  |
| md   | 900px  |
| lg   | 1200px |
| xl   | 1536px |

### Analysis

1. **768px is universally agreed** as the tablet/desktop split (Tailwind, Bootstrap, MUI all agree
   within +/-32px).

2. **sm diverges**: Tailwind 640px, Bootstrap 576px, MUI 600px. The original 375px was too small
   (that's device width, not a meaningful breakpoint).

3. **Mobile-first mandate**: All frameworks use min-width queries exclusively.

## Decision

### 1. Adopt Tailwind-Aligned Scale

Tailwind's scale is the most widely adopted in modern frontend development and aligns well with
device realities.

**`_breakpoints.scss`:**

```scss
$breakpoint-sm: 640px;
$breakpoint-md: 768px;
$breakpoint-lg: 1024px;
$breakpoint-xl: 1280px;
$breakpoint-2xl: 1536px;

$breakpoints: (
  'sm': $breakpoint-sm,
  'md': $breakpoint-md,
  'lg': $breakpoint-lg,
  'xl': $breakpoint-xl,
  '2xl': $breakpoint-2xl,
);

$breakpoint-mobile-menu-switch: $breakpoint-md;
```

### 2. Hamburger/Inline Switch

**Location:** `$breakpoint-md` (768px) - per ADR-0012.

**Rationale:** 768px is the consensus tablet breakpoint. Below this, the four navbar controls do not
fit inline. Above this, sufficient horizontal space exists.

### 3. E2E Viewport Coverage

E2E tests use viewports as needed per spec:

- **375px**: Mobile tests (hamburger visible, fullscreen menu)
- **768px**: Tablet breakpoint boundary tests
- **1024px**: Desktop tests
- **1280px**: Default Playwright viewport (large desktop)
- **1440px**: Extra-wide tests

The default Playwright config uses 1280x720. Individual specs set viewports via `test.use()` or
`page.setViewportSize()` as needed.

### 4. Mobile-First Enforcement

Mobile-first is enforced by convention: all media queries use `min-width`. The design system's
responsive mixins (`@include media-md`) generate min-width queries only.

## Consequences

### Positive

- Industry-aligned breakpoint scale (Tailwind compatibility)
- Research-backed decisions documented
- Clear semantic alias for hamburger switch
- Flexible e2e viewport testing per spec

### Negative

- None (migration was non-breaking; active queries used unchanged 768px)

### Neutral

- E2E specs set viewports individually rather than via global config projects

## Implementation Notes

The `$breakpoint-sm` change from 375px to 640px had no impact because:

1. No code was using `@include media-sm`
2. 375px was the viewport test size, not a breakpoint
3. Breakpoints define enhancement thresholds, not device widths

## References

- Tailwind CSS Responsive Design: https://tailwindcss.com/docs/responsive-design
- Bootstrap 5 Breakpoints: https://getbootstrap.com/docs/5.3/layout/breakpoints/
- MUI Breakpoints: https://mui.com/material-ui/customization/breakpoints/
- ADR-0012: Responsive Navbar with Fullscreen Mobile Menu
