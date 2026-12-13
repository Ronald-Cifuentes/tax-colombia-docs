# ADR-0004: Testing and Quality Strategy

- **Status:** Accepted
- **Date:** 2026-06-29

## Context

The application requires:

- 100% unit, integration, and e2e coverage
- TDD/BDD with Given/When/Then style
- SDD: features traceable to specs
- SOLID verification
- Jest for unit/integration, Playwright for e2e

## Decision

Implement a comprehensive testing strategy across three layers with behavioral specifications.

## Testing Pyramid

```
         /\
        /  \      E2E (Playwright)
       /----\     - User journeys
      /      \    - Cross-feature integration
     /--------\   Integration (Jest + RTL)
    /          \  - Provider + component interaction
   /------------\ Unit (Jest)
  /              \ - Pure functions
 /----------------\ - Isolated components
```

## Test Structure

### Unit Tests

Location: Co-located with source files (`*.spec.ts` / `*.spec.tsx`)

```
src/
  i18n/
    config/
      locales.spec.ts
    hooks/
      useTranslation.spec.ts
  features/
    greeting/
      components/
        Greeting/
          Greeting.spec.tsx
    navbar/
      components/
        LanguageDropdown/
          LanguageDropdown.spec.tsx
```

### Integration Tests

Location: `src/testing/integration/`

### E2E Tests

Location: `e2e/` (project root)

```
e2e/
  journeys/
    language-selection.spec.ts
    locale-persistence.spec.ts
    accessibility.spec.ts
    mobile-menu.spec.ts
    navbar-controls.spec.ts
  helpers/
  package.json
  playwright.config.cjs
```

The e2e suite has its own `package.json` and `playwright.config.cjs` for isolated dependency
management.

## BDD Specifications (Given/When/Then)

### Example: Dropdown Unit Test

```typescript
describe('LanguageDropdown', () => {
  const renderWithProviders = (props = {}) =>
    render(
      <I18nProvider initialLocale="en">
        <LanguageDropdown {...props} />
      </I18nProvider>
    )

  describe('Given the dropdown is rendered', () => {
    it('Then it displays the trigger button with icon', () => {
      renderWithProviders()
      expect(screen.getByRole('button')).toBeInTheDocument()
    })
  })

  describe('Given the user opens the dropdown', () => {
    it('When a locale is selected, Then the locale changes', async () => {
      const user = userEvent.setup()
      renderWithProviders()

      await user.click(screen.getByRole('button'))
      await user.click(screen.getByRole('option', { name: /espanol/i }))

      expect(screen.getByRole('button')).toHaveAttribute('aria-label', /espanol/i)
    })
  })
})
```

## Coverage Configuration

### Jest Config (`jest.config.ts`)

```typescript
import type { Config } from 'jest'

const config: Config = {
  preset: 'ts-jest',
  testEnvironment: 'jsdom',
  setupFilesAfterEnv: ['<rootDir>/jest-setup.ts'],
  moduleNameMapper: {
    '\\.module\\.scss$': 'identity-obj-proxy',
    '\\.scss$': '<rootDir>/src/testing/__mocks__/styleMock.ts',
  },
  collectCoverageFrom: [
    'src/**/*.{ts,tsx}',
    '!src/**/*.d.ts',
    '!src/**/index.ts',
    '!src/main.tsx',
    '!src/vite-env.d.ts',
  ],
  coverageThreshold: {
    global: {
      branches: 100,
      functions: 100,
      lines: 100,
      statements: 100,
    },
  },
  testMatch: ['**/*.spec.{ts,tsx}'],
  moduleFileExtensions: ['ts', 'tsx', 'js', 'jsx', 'json'],
}

export default config
```

### Test Utilities

Test utilities live in `src/testing/`:

- `act-utils.ts` - Wrapped signal mutation helpers for avoiding act() warnings
- `act-guard.spec.ts` - Guard mechanism self-tests

## SOLID Verification

| Principle                     | Verification Method                                                                                       |
| ----------------------------- | --------------------------------------------------------------------------------------------------------- |
| **S** - Single Responsibility | Code review: each file has one purpose; if a test requires multiple mocks, the unit may be doing too much |
| **O** - Open/Closed           | Adding new locales requires only new translation files, no core changes                                   |
| **L** - Liskov Substitution   | Test that mock Translator works identically to real I18nProvider                                          |
| **I** - Interface Segregation | Translator port has only `t`, `locale`, `setLocale`, `supportedLocales` - no unused methods               |
| **D** - Dependency Inversion  | Components import ports (types), not adapters; verify via import linting                                  |

### Architecture Tests

Architecture rules are verified in `src/architecture/`:

- `architecture.spec.ts` - Module exports, dependency direction
- `design-system.spec.ts` - Token usage, SCSS layer compliance

## Playwright Configuration

```javascript
const config = {
  testDir: './journeys',
  fullyParallel: true,
  forbidOnly: !!process.env.CI,
  retries: process.env.CI ? 2 : 0,
  workers: process.env.CI ? 1 : undefined,
  reporter: [['html', { outputFolder: 'playwright-report' }]],
  use: {
    baseURL: 'http://localhost:4173',
    trace: 'on-first-retry',
  },
  projects: [
    {
      name: 'chromium',
      use: { viewport: { width: 1280, height: 720 } },
    },
  ],
  webServer: {
    command: './node_modules/.bin/vite build && ./node_modules/.bin/vite preview --port 4173',
    url: 'http://localhost:4173',
    reuseExistingServer: !process.env.CI,
    cwd: '..',
  },
}

module.exports = config
```

Individual e2e specs set viewports as needed (375px for mobile, 768px for tablet, etc.).

## Consequences

### Positive

- 100% coverage enforced at config level (build fails if not met)
- BDD style makes tests readable and spec-traceable
- Architecture tests prevent layer violations
- E2E covers real user journeys

### Negative

- High coverage target may slow development initially
- Architecture tests require maintenance as structure evolves

### Neutral

- Tests are co-located with source (easier navigation, but more files per folder)

## References

- ADR-0001: Architecture to verify
