# ADR-0015: Translation Dictionaries as JSON Data Resources

- **Status:** Accepted
- **Date:** 2026-07-20
- **Supersedes:** Extends ADR-0002 (i18n design), ADR-0011 (CJK lazy loading)

## Context

SonarQube CPD (Copy-Paste Detection) reported duplication across the four translation dictionaries.
The duplication was an artifact of CPD's literal-anonymization algorithm applied to
identically-structured TypeScript object literals whose every value differs.

The constraint was to resolve duplication through architectural refactoring, not scanner-config
exclusions. Translations are data, not code; editing them should not require touching executable
modules. This separation is self-justifying:

1. Translators and tooling (e.g., i18n management platforms) can consume JSON directly
2. JSON files are not TypeScript code, so they exit CPD analysis naturally
3. Cleaner separation of concerns

## Decision

Migrate the four translation dictionaries from TypeScript object modules to JSON data resources.

### File Structure

```
src/i18n/
  data/
    en.json
    es.json
    ja.json
    zh.json
  loader/
    locale-loader.ts
    locale-loader.spec.ts
    index.ts
  validation/
    translation-validator.ts
    translation-validator.spec.ts
    index.ts
  translations/
    index.ts
    translations.spec.ts
```

### Key Design Points

#### 1. TypeScript Types from Canonical JSON

```typescript
import canonicalTranslations from '../data/en.json'

export type TranslationDictionary = typeof canonicalTranslations

export type TranslationKey = FlattenKeys<TranslationDictionary>

type FlattenKeys<T, Prefix extends string = ''> =
  T extends Record<string, unknown>
    ? {
        [K in keyof T & string]: T[K] extends Record<string, unknown>
          ? FlattenKeys<T[K], `${Prefix}${K}.`>
          : `${Prefix}${K}`
      }[keyof T & string]
    : never
```

The `resolveJsonModule` compiler option enables JSON imports. No hand-maintained interface; adding a
key to en.json propagates automatically.

#### 2. Eager vs. Lazy Loading Semantics (PRESERVED)

Current behavior from ADR-0011:

- **Eager (inline):** `en`, `es` — bundled in main chunk
- **Lazy:** `ja`, `zh` — separate chunks loaded on demand

After migration:

- `en.json` and `es.json` are statically imported in `translations/index.ts` (eager)
- `ja.json` and `zh.json` are dynamically imported via `import()` in `loader/locale-loader.ts`
  (lazy, produces separate chunks)

Vite's bundler handles JSON imports identically to TS object exports for chunking purposes.

#### 3. Fallback Behavior (PRESERVED)

If lazy locale load fails, the `translations[locale]` entry already points to the `en` dictionary
(set at module init). On successful load, the entry is replaced with the actual dictionary.

#### 4. Runtime Error Reporting

The async loader catches load failures and logs/reports them, then falls back to `en`. No runtime
validation in the hot path.

#### 5. Validation (test-time only)

`validation/translation-validator.ts` exports validation functions for:

- **Missing keys:** keys present in canonical but absent in target locale
- **Unexpected keys:** keys present in target but absent in canonical
- **Empty translations:** string values that are empty or whitespace-only
- **Invalid nesting:** structural mismatch (object where string expected or vice versa)
- **Type mismatches:** non-string leaf values
- **Placeholder mismatches:** placeholders in canonical absent in target, or extra placeholders in
  target
- **Plural structure issues:** validator asserts no CLDR plural keys sneak in inconsistently
- **Duplicate keys:** validator warns if detected via raw-text scan
- **Unsupported namespaces:** top-level keys not in canonical

These run in Jest (spec file) and optionally in CI build step — NOT in production runtime.

#### 6. Bundle Size Impact

JSON import compiles to identical JS object literal (Vite inlines JSON via `resolveJsonModule`).
Byte-for-byte equivalence expected. The validator module is imported only in spec files (tree-shaken
from prod build).

### Namespace Domains

The eight namespaces in each locale file are:

- `common`, `greeting`, `mobileMenu`, `navbar`, `currency`, `rates`, `a11y`, `error`

These remain as the top-level keys in each JSON file.

## Consequences

### Positive

- Translations are data, not code; editing them does not touch executable modules
- JSON format is standard; integrates with i18n tooling (Phrase, Lokalise, Crowdin, etc.)
- CPD duplication drops to 0% (JSON files are not TypeScript code)
- Type safety preserved via `typeof import` derivation from canonical
- Lazy loading behavior unchanged
- Fallback behavior unchanged
- Placeholder validation catches translator errors at test time, not runtime

### Negative

- Developer must run tests (or CI) to catch translation errors; no compile-time red squiggle on
  missing keys in non-canonical locales (the canonical locale still gets compile-time checking)
- Adding a new locale requires adding the JSON file and updating the loader's dynamic import map

### Neutral

- Sonar duplication metric improves as a consequence of the architectural change, not as a goal
- `TranslationDictionary` and `TranslationKey` type names preserved (backward compatible)

## References

- ADR-0002: Internationalization Design (original i18n architecture)
- ADR-0011: CJK Locales and Lazy Loading (ja/zh chunk strategy)
