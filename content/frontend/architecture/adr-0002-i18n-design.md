# ADR-0002: Internationalization (i18n) Design

- **Status:** Amended by ADR-0015
- **Date:** 2026-06-29

## Context

The boilerplate requires internationalization with:

- Compile-time type safety for translation keys (no runtime key errors)
- Hexagonal architecture: i18n as a port/adapter
- Locale resolution: persisted -> navigator -> default
- `<html lang>` synchronization
- Persistence via localStorage

## Decision

Implement i18n as a first-class domain with clear port/adapter separation using
`@preact/signals-react` for reactive state.

### File Structure

```
src/i18n/
  ports/
    Translator.ts
  adapters/
    I18nProvider.tsx
  signals/
    locale-signal.ts
    side-effects.ts
  config/
    locales.ts
    index.ts
  data/
    en.json
    es.json
    ja.json
    zh.json
  loader/
    translation-loader.ts
    index.ts
  hooks/
    useTranslation.ts
    useTranslation.spec.ts
  types/
    Locale.ts
    TranslationKeys.ts
    index.ts
  index.ts
```

## Contracts (TypeScript Interfaces)

### 1. Locale Types (`src/i18n/types/Locale.ts`)

```typescript
export type SupportedLocale = 'en' | 'es' | 'ja' | 'zh'

export interface LocaleMetadata {
  readonly code: SupportedLocale
  readonly nativeName: string
  readonly englishName: string
  readonly direction: 'ltr' | 'rtl'
}
```

### 2. Translator Port (`src/i18n/ports/Translator.ts`)

```typescript
import type { SupportedLocale } from '../types/Locale'
import type { TranslationKey } from '../types/TranslationKeys'

export interface Translator {
  t: (key: TranslationKey) => string
  locale: SupportedLocale
  setLocale: (locale: SupportedLocale) => void
  supportedLocales: readonly SupportedLocale[]
}
```

### 3. Signal-Based Implementation

The original design sketch below used React Context with useState/useEffect. The shipped
implementation uses `@preact/signals-react` for reactive state. See `src/i18n/signals/` for the
actual implementation.

Original design sketch (React Context approach):

```typescript
const I18nContext = createContext<Translator | null>(null)

export const I18nProvider: FC<I18nProviderProps> = ({ children, initialLocale }) => {
  const [locale, setLocaleState] = useState<SupportedLocale>(() =>
    resolveInitialLocale(initialLocale)
  )

  useEffect(() => {
    syncHtmlLang(locale)
  }, [locale])

  const setLocale = useCallback((newLocale: SupportedLocale): void => {
    setLocaleState(newLocale)
    persistLocale(newLocale)
  }, [])

  return <I18nContext.Provider value={contextValue}>{children}</I18nContext.Provider>
}
```

## Locale Resolution Order

1. **Persisted preference** - `localStorage.getItem('app-locale')`
2. **Browser language** - `navigator.language` (first segment, e.g., 'en' from 'en-US')
3. **Default locale** - `'en'`

## Translation Data

Per ADR-0015, translations are stored as JSON data resources in `src/i18n/data/`:

- `en.json`, `es.json` - eagerly loaded
- `ja.json`, `zh.json` - lazily loaded chunks

A typed loader in `src/i18n/loader/` validates and provides translations.

## Consequences

### Positive

- **Compile-time safety:** Adding a translation key to `TranslationDictionary` forces all locale
  files to implement it
- **No runtime key errors:** TypeScript prevents invalid keys at compile time
- **Testable:** `I18nProvider` accepts `initialLocale` prop for deterministic tests
- **Mockable:** Tests can provide a mock `Translator` implementation
- **Reactive:** Signals-based state enables fine-grained updates

### Negative

- No ICU message format, pluralization, or interpolation (can be added later if needed)
- Manual sync required when adding new locales

### Neutral

- Translation data is JSON for SonarQube duplication compliance (per ADR-0015)

## References

- ADR-0001: Architecture Style
- ADR-0015: Translation Data Resources
