# Performance Budgets

**Last Updated:** 2026-12-14 **Revision:** 16 **Status:** Current

---

## SLO Definitions

This document defines performance budgets for the `dian-admin` frontend application.

### Primary SLO

| Metric            | Target     | Rationale                                                                            |
| ----------------- | ---------- | ------------------------------------------------------------------------------------ |
| App Interactivity | < 500ms    | User perceives app as instant                                                        |
| JS Bundle (gzip)  | <= 76.8 KB | Target for the first load; not met yet (87,985 B), the gate holds it at 89 KB        |
| JS Bundle (raw)   | <= 290 KB  | First load: entry chunk plus the chunks `index.html` modulepreloads                  |
| CSS Bundle (gzip) | <= 10 KB   | Reasonable CSS overhead for mobile                                                   |
| Build Time        | < 5s       | Fast CI/CD feedback loop                                                             |

### Per-Endpoint/Action Budgets

| Action                         | p50 Target | p95 Target | p99 Target | Load Condition                     |
| ------------------------------ | ---------- | ---------- | ---------- | ---------------------------------- |
| Initial page load (index.html) | < 50ms     | < 100ms    | < 200ms    | Local preview, warm cache          |
| JS bundle fetch                | < 100ms    | < 200ms    | < 300ms    | Local preview, no network throttle |
| CSS bundle fetch               | < 20ms     | < 50ms     | < 100ms    | Local preview                      |
| Language switch (runtime)      | < 5ms      | < 10ms     | < 20ms     | In-memory operation                |

### Excluded from Primary SLO

The following are not subject to the < 500ms budget:

- Requests to the administration API and to DIAN (document lists, events, enablement steps)
- Bulk Excel upload: SheetJS is fetched on demand when a file is chosen

---

## Resource Budgets

### JavaScript

The first load is the entry chunk plus every chunk that `index.html` modulepreloads. Since Vite 8.4,
Rolldown keeps the modules shared by the entry and the lazy routes inside the entry chunk, so almost
all of it is the entry; the budget covers the sum and holds whatever split the bundler picks.

| Chunk                         | Max Raw | Max Gzip | Measured (2026-12-11)       | Notes                                                            |
| ----------------------------- | ------- | -------- | --------------------------- | ---------------------------------------------------------------- |
| First load (total)            | 290 KB  | 89 KB    | 286,826 B / 87,985 B        | React, signals, shell, common texts, api-client, design system   |
| Lazy route chunk (each)       | 46 KB   | 13.5 KB  | largest 41,632 B / 12,200 B | One chunk per capability, with its own text slice                |
| SheetJS (`xlsx-*.js`)         | 400 KB  | 132 KB   | 363,364 B / 120,271 B       | On demand only, when a bulk upload file is chosen                |

Measured lazy route chunks: company-registration 41,632 B, electronic-documents 39,933 B, portals
22,888 B, production-enablement 20,590 B, companies 19,304 B, radian-events 13,882 B, resolutions
13,242 B; the rest are under 10 KB. chunks under 400 B.

### CSS

| Chunk             | Max Raw | Max Gzip | Measured           | Notes                                    |
| ----------------- | ------- | -------- | ------------------ | ---------------------------------------- |
| Main CSS          | 30 KB   | 6.5 KB   | 8,858 B / 2,856 B  | Tokens, reset, typography                |
| Startup CSS (all) | n/a     | 10 KB    | 40,287 B / 9,818 B | Main + design system + layouts + notices |

### Fonts

| Asset                 | Max Transfer | Notes                                                          |
| --------------------- | ------------ | -------------------------------------------------------------- |
| Inter woff2 (latin)   | 48 KB        | 47.1 KB; preloaded; administration screens                     |
| Raleway woff2 (latin) | 43 KB        | 42.1 KB; fetched only by the portal screens that use it (swap) |

### Translations

| Locale | Raw Size           | Impact                                                         |
| ------ | ------------------ | -------------------------------------------------------------- |
| es     | 1 slice per module | `common` (startup) plus one slice inside each lazy route chunk |

---

## Infrastructure SLOs

### Server Response (nginx production)

| Metric                | Target             |
| --------------------- | ------------------ |
| TTFB (index.html)     | < 10ms             |
| TTFB (hashed assets)  | < 5ms              |
| Gzip compression      | Enabled (level 6)  |
| Cache (hashed assets) | 1 year, immutable  |
| Cache (index.html)    | no-cache, no-store |

### Connection/Concurrency

| Metric             | Config  |
| ------------------ | ------- |
| Worker connections | 1024    |
| Keepalive timeout  | 65s     |
| TCP nodelay        | Enabled |

---

## Budget Enforcement

Budgets are enforced by `scripts/check-budgets.sh` (`pnpm budgets`, after `pnpm build`).

| Check                       | Hard Limit   | Warning Threshold (90%) | Enforcement              |
| --------------------------- | ------------ | ----------------------- | ------------------------ |
| First load raw              | 290 KB       | N/A                     | Fails if the sum exceeds |
| First load gzip             | 89 KB        | N/A                     | Fails if the sum exceeds |
| Lazy route chunk raw / gzip | 46 / 13.5 KB | N/A                     | Fails if any exceeds     |
| SheetJS chunk raw / gzip    | 400 / 132 KB | N/A                     | Fails if exceeded        |

The script adds the entry chunk to the chunks named by the `modulepreload` links of `dist/index.html`, measures
raw sizes with `stat` and gzip sizes with `gzip -6 -c`, and exits non-zero on any violation.

---

## Monitoring and Alerts

### Recommended Dashboards

1. **Bundle Size Trend** - Track JS/CSS sizes over commits
2. **Build Time Trend** - Track CI build duration
3. **E2E Interactivity** - Track measured app-interactive times from Playwright

### Operational Thresholds

When approaching limits, investigate code growth sources before raising limits. Options:

- Move new code to lazy route chunks
- Tree-shake unused imports
- Deduplicate domain constants
- Consider lazy-loading new features

---

## Profiling Checklist

For any performance investigation:

- [ ] CPU flamegraph during build
- [ ] Bundle composition analysis (vite-bundle-visualizer)
- [ ] React DevTools Profiler for runtime
- [ ] Network waterfall in browser DevTools
- [ ] Lighthouse audit (Performance score > 90)

---

## Revision 12 note — why the gzip limit moved while the raw limit did not

The 2026-08-20 readability/maintainability/testability remediation removed substantial duplication:
four identical announcement publishers, three near-identical navbar dropdowns, three near-identical
mobile-menu sections, six copies of the same guarded-localStorage block, a duplicated
currency-symbol map, and a duplicated focus/scroll handler.

Measured effect on the main chunk:

| Build              | raw       | gzip -6  | ratio   |
| ------------------ | --------- | -------- | ------- |
| before (`615a27e`) | 241,297 B | 75,916 B | 31.462% |
| after              | 241,261 B | 76,242 B | 31.601% |

The bundle got **smaller uncompressed and larger compressed**. That is the expected consequence of
removing repetition: DEFLATE encodes duplicated token sequences almost for free, so copy-paste is
nearly weightless after compression, while the deduplicated equivalent is not. A gzip limit pinned
to the measured floor therefore penalises DRY refactoring and rewards duplication.

The raw limit is unchanged and still passes with ~1.1% headroom; the raw figure improved. The gzip
limit moves to 76.8 KB, restoring roughly the same proportional headroom the raw budget carries.

If this trade is unacceptable, the lever is to re-introduce duplication or lazily load the `es`
locale (~0.6 KB gzip, currently eager alongside `en`); both were deliberately rejected during the
remediation — the first because it contradicts the codebase's quality mandate, the second because it
degrades first paint for Spanish users purely to satisfy a metric.

---

## Revision 13 note — route chunks replace locale chunks

The template budgeted 3 KB lazy chunks for its CJK locales and geo-detection module. `dian-admin`
has no such chunks: every capability is a lazy route chunk (up to 35.9 KB raw), SheetJS is a 363 KB
on-demand vendor chunk, and the modules shared by the entry and the routes (React, signals, the
Spanish strings, api-client, design system, layouts) are emitted as modulepreloaded startup chunks.
Each class now has its own limit set about 10% above the measured size. The main (entry) bundle
limit is unchanged.

The initial load is therefore the entry chunk plus the startup shared chunks: 315,471 B raw and
about 99.6 KB gzip. The largest single lever left is splitting `es.json` (43 KB) per capability so
each route chunk carries its own strings.

---

## Revision 14 note — texts travel with their routes

The Spanish texts were one 43 KB file inside the startup shared chunk. Each module now owns its
slice (`<module>/texts.json`), composed with the shared `common` slice by `createTranslator`, so
only `common`, navigation and login texts load at startup. The startup shared chunks dropped from
121,402 B / 39,540 B to 93,667 B / 30,805 B and their budget is lowered to that measure; the route
chunks grew by their own texts (largest 41,632 B / 12,200 B). The first load is now 288,562 B raw
and 91,251 B gzip, still above the 76.8 KB target, which the entry chunk alone meets.

---

## Revision 16 note — one first-load budget

Vite 8.4 moved the modules shared by the entry and the lazy routes into the entry chunk. The entry grew from
194,996 B to 286,047 B raw and the startup shared chunks fell from 93,525 B to 779 B, but the first load fell from
288,521 B to 286,826 B raw and from 90,729 B to 87,985 B gzip, with one request less. Separate entry and startup
limits only measured where the bundler drew the line, so they are replaced by one limit on their sum, set about 1%
above the measure: 290 KB raw and 89 KB gzip, tighter than the 338 KB and 107.8 KB the two limits allowed together.
The 76.8 KB gzip target now applies to the whole first load, which does not meet it yet.

---

## Revision 15 note — React stays on 19.2

React 19.3.1 grows the entry chunk from 194,996 B to 223,613 B raw (60,326 B to 68,800 B gzip) and the startup
shared chunks from 93,525 B to 94,187 B raw, over their 94 KB limit. The growth is in React itself: the production
client of `react-dom` 19.3.1 is 625,168 B against 536,016 B in 19.2.7. The administration UI uses none of the APIs
19.3 adds, so the limits stay and Dependabot offers only React patch releases (`react`, `react-dom` and their
types). Revisit when the UI needs a 19.3 feature or 19.2 stops receiving fixes. This revision also corrects the
enforcement table, which still listed the Revision 13 limits.

---

## Revision History

| Date       | Limit Change                                                                                                                                    | Reason                                                                                                                                        |
| ---------- | ----------------------------------------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------- |
| 2026-06-29 | Initial: 200 KB raw / 65 KB gzip                                                                                                                | Baseline definition                                                                                                                           |
| 2026-07-09 | 200 -> 220 KB raw / 65 -> 70 KB gzip                                                                                                            | React 19.2.7 runtime floor makes smaller limits structurally infeasible                                                                       |
| 2026-07-09 | 220 -> 224 KB raw                                                                                                                               | Accessible dropdowns + currency domain added ~7.8 KB legitimate weight                                                                        |
| 2026-07-10 | 224 -> 228 KB raw / 70 -> 72 KB gzip                                                                                                            | Exchange-rates feature (BanRep SUAMECA + Banxico adapters, conversion logic, COP support)                                                     |
| 2026-07-10 | 228 -> 229 KB raw                                                                                                                               | Exchange-rates floor verified at 228,192 B; no further trims found                                                                            |
| 2026-07-10 | 229 -> 233 KB raw / 72 -> 74 KB gzip                                                                                                            | CJK expansion (zh/ja translations, CN/JP regions, CNY/JPY currencies via SUAMECA series 28/33)                                                |
| 2026-07-10 | 233 -> 237 KB raw / 74 -> 75.5 KB gzip                                                                                                          | Mobile fullscreen menu + self-hosted fonts (~40 KB woff2)                                                                                     |
| 2026-07-11 | 237 -> 240 KB raw; CSS row: 30 KB / 6.5 KB                                                                                                      | Menu feature actual weight exceeded estimate; CSS row corrected from stale values                                                             |
| 2026-07-11 | Chunked: main 237 KB + lazy chunks 3 KB each                                                                                                    | Code-split CJK locales + geo-detection module; single-bundle exhausted                                                                        |
| 2026-07-11 | Main 237 -> 241 KB raw / 75 -> 76 KB gzip                                                                                                       | Lazy-loading machinery (~3.2 KB) adds main weight; chunks green                                                                               |
| 2026-07-12 | 241 -> 244 KB raw                                                                                                                               | Honest headroom buffer after accumulated refactoring deltas; prevents downstream zero-headroom cap                                            |
| 2026-08-20 | gzip 76 -> 76.8 KB (raw limit unchanged)                                                                                                        | Deduplication raised entropy: raw shrank to 241,261 B (below the previous 241,297 B floor) while gzip grew to 76,242 B. See Revision 12 note. |
| 2026-12-11 | Lazy route chunk 3 -> 40 KB raw / 12 KB gzip; new startup shared chunk (133 KB / 43.5 KB) and SheetJS (400 KB / 132 KB) budgets; main unchanged | apidian port: one lazy chunk per capability, on-demand Excel parsing, Rolldown shared chunks. See Revision 13 note.                           |
| 2026-12-11 | Startup shared 133 -> 94 KB raw / 43.5 -> 31 KB gzip; lazy route 40 -> 46 KB raw / 12 -> 13.5 KB gzip; main unchanged                           | Texts split per module and loaded with their routes. See Revision 14 note.                                                                    |
| 2026-12-14 | None; enforcement table corrected to the script                                                                                                  | React 19.3 would exceed the startup shared limit; React held on 19.2. See Revision 15 note. |
| 2026-12-14 | Entry 244 KB / 76.8 KB and startup shared 94 KB / 31 KB replaced by first load 290 KB raw / 89 KB gzip                                           | Vite 8.4 merges the startup shared chunks into the entry. See Revision 16 note. |
