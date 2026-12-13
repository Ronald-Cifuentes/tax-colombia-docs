# ADR-0019: apidian Administration Port

- **Status:** Accepted
- **Date:** 2026-12-11
- **Supersedes:** the multi-locale parts of ADR-0002 and ADR-0015, and the light/dark theme switch
  of ADR-0005
- **References:** `../docs/admin-api.md`, `../docs/ARCHITECTURE.md`, apidian (MIT, Facturalatam)

## Context

The template now hosts `dian-admin`, a 1:1 port of the administration screens of apidian
(`routes/web.php`, Blade views, the Vue `formadmin` wizard and the Laravel log viewer). apidian
renders those screens on the server, while this application talks to the Rust server only over HTTP.

## Decision

1. **Capabilities name the apidian business areas:** `authentication`, `companies`,
   `company-registration`, `catalogs`, `email-settings`, `resolutions`, `electronic-documents`,
   `radian-events`, `production-enablement`, `taxes`, `api-documentation`, `logs`, `portals` and
   `i18n`. Supporting boundaries are `api-client`, `layouts`, `local-state`, `notifications`,
   `design-system`, `accessibility`, `browser` and `storage`. The template capabilities apidian does
   not use (currency, exchange rates, geo-detection, greeting, preferences, region, theme) were
   removed.
2. **One HTTP boundary.** Every request goes through `api-client` (`request`, `requestFile`,
   `useRemoteData`). Blade-only pages became the `/admin-api` endpoints of `docs/admin-api.md`;
   apidian's own `/api` endpoints are called unchanged.
3. **Wire format at the boundary.** apidian's JSON keeps snake_case names. Adapters read payloads
   through typed interfaces and build bodies with `toWire()`, which renames camelCase keys, so the
   `camelcase` rule stays on for application code.
4. **Cookie sessions.** The administrator and the three portals use `httpOnly` cookies; requests
   carry `X-Requested-With: XMLHttpRequest`. The company `api_token` is only sent as a bearer token
   to `/api/ubl2.1/...`.
5. **Spanish only, sliced per module.** apidian ships Spanish screens, so there is one locale. Each
   module owns `texts.json` with one namespace; `i18n` provides `createTranslator` and the shared
   `common` slice, and each module's `texts.ts` composes them into a typed `translate`, so texts
   load with their lazy route. `src/i18n/texts.spec.ts` checks namespaces, empty texts, placeholders
   and unused keys.
6. **One theme.** apidian has no theme switch. `themes/_light.scss` holds every token, still sourced
   from `_palette.scss`; the design-system fitness function checks literal colours in every
   stylesheet.
7. **Look.** Admin screens follow Porto with the `theme-black` skin (Inter, slate palette); portals
   that used `layouts.backtemplate` follow Bootstrap 3 with Raleway; the log viewer follows
   Bootstrap 4. All of it is recreated with tokens; no Porto, Bootstrap or Element UI file is
   copied. Breakpoints use Bootstrap 4 widths (576/768/992/1200) so layouts switch where apidian's
   do.
8. **Routing** uses `wouter` (2 KB) with the same paths as `routes/web.php`; pages are lazy chunks
   per capability.
9. **Signals.** Local component state uses `useSignal`; every write goes through `setSignal` of the
   `local-state` supporting boundary, so components never assign `.value` themselves and no file
   needs a lint pragma.
10. **Bulk upload** parses Excel in the browser with SheetJS (`xlsx` 0.20.3 from the SheetJS CDN,
    Apache 2.0), loaded with a dynamic `import()` only when a file is chosen, as apidian did with
    its CDN copy.
11. **Native elements and current platform APIs.** Status text that is phrasing content uses
    `<output>`; alerts with block content are polite live regions (`aria-live`) and errors keep
    `role="alert"`. Modals render a `<dialog open>` that keeps the focus trap, Escape key and scroll
    lock; progress bars are `<progress>`; menus and tab lists handle arrow keys on their focusable
    items. Copying uses only the asynchronous Clipboard API and reports a failure instead of falling
    back to the deprecated `document.execCommand('copy')`, so copying needs a secure context (HTTPS
    or localhost). Unhandled promise rejections reach the user through the notification stack; the
    browser still logs them.
12. **No dead code.** `pnpm knip` (pinned devDependency) replaces depcheck and reports unused files,
    exports, types and dependencies. `knip.config.ts` resolves Sass `@use`/`@forward` (partials and
    `_index.scss`) through a `scss` compiler and treats `e2e/` as its own workspace, so the parity
    harness entries come from `e2e/package.json` scripts.

## Consequences

- `docs/admin-api.md` is the binding interface for the server team; a new screen starts there.
- Bundle budgets follow Revision 13 of `docs/performance/budgets.md`: lazy route chunks, the startup
  shared chunks and the on-demand SheetJS chunk each have their own limit; the main bundle limit is
  unchanged.
- Deliberate differences from apidian are listed at the end of `docs/admin-api.md`.
