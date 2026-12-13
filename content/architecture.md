# Architecture

Tax Colombia is a Rust port of [apidian](https://github.com/facturalatam/apidian) (MIT, Facturalatam), the
Colombian DIAN electronic invoicing API, split into five independent repositories. Each one has a single
responsibility, builds, tests and runs with Docker Compose alone, and reaches the others only through published
packages or HTTP.

## Repositories

| Repository | Responsibility | Contents |
|---|---|---|
| [tax-colombia-packages](https://github.com/Ronald-Cifuentes/tax-colombia-packages) | Reusable packages | Rust crates `dian`, `dian-signature`, `dian-transmission`, `dian-payroll`, `dian-pdf`, `dian-test-credentials`; npm packages `dian-engine` and `dian-pdf` (the engine compiled to WebAssembly by `dian-wasm`); Odoo 20 addons `l10n_co_apidian` and `l10n_co_apidian_pos` |
| [tax-colombia-db](https://github.com/Ronald-Cifuentes/tax-colombia-db) | Database schema | Crate `dian-db` with the apidian-compatible migrations, and the MariaDB service |
| [tax-colombia-backend](https://github.com/Ronald-Cifuentes/tax-colombia-backend) | HTTP API | Crate `dian-server`: apidian-compatible API with persistence, mail and webhooks |
| [tax-colombia-frontend](https://github.com/Ronald-Cifuentes/tax-colombia-frontend) | Administration UI | React application served by nginx, which also proxies the API so both share one origin |
| [tax-colombia-docs](https://github.com/Ronald-Cifuentes/tax-colombia-docs) | Documentation | This site |

Dependencies point inward. The engine crates perform no IO and depend on nothing else in the system. `dian-db`
depends on nothing from the system; `dian-server` depends on the engine crates and `dian-db` through crates.io.
The UI and the Odoo addons talk to the API over HTTP. Consumers such as a point of sale depend on the published
packages, never the reverse.

## Engine conventions

- Modules are named after DIAN concepts (`parties`, `taxes`, `payments`, `invoice`…), never `utils` or `helpers`.
- Request structures keep apidian's JSON field names; lenient field types live in `fields`.
- Rendering writes UBL through `ubl::XmlWriter`; values pass through `ubl::single_line` wherever apidian strips
  line breaks, and amounts use `ubl::Amount`, which reproduces PHP `number_format` rounding and PHP truthiness.
- Catalog data comes from the apidian database after all migrations and lives in `crates/dian/src/catalog/data` of
  the packages repository.
- No comments, no dead code, no `unsafe`. Clippy `all` and `pedantic` are errors.

## Tests and parity

- Unit tests live in `src/<module>/tests.rs`; public-API tests live in each crate's `tests` folder.
- Every non-test line is covered, and each repository has its own SonarQube project that must stay at zero issues.
- `crates/dian/tests/fixtures/apidian` (packages repository) holds requests and the XML that apidian itself rendered
  for them. Parity tests compare element trees with trimmed text, so formatting whitespace from Blade templates is
  ignored.
- Test credentials never live in files: `dian-test-credentials` derives keystores in memory from fixed seeds, so
  signed fixtures stay byte-exact.

## Deliberate differences from apidian

- API tokens are random secrets, not `sha256(nit)`, and certificate passwords are never echoed in responses.
- Legacy PKCS#12 certificates are read locally; nothing is sent to an external "certificate modernizer" service.
- Text values are trimmed, so the whitespace Blade adds around some values does not reach DIAN.
- Division by zero in allowance percentages yields `0.00` instead of an HTTP 500.
- Customer country and municipality names are resolved for every document, not only the national invoice endpoint.
- `cac:Delivery/cbc:ActualDeliveryDate` keeps the requested date; apidian loses it in a mass assignment and always writes today.
- The support document seller's address line is the seller's address, not the issuer's `establishment_address`.
- The tipo 04 invoice CUFE hashes the numbering range's technical key, as the annex requires; apidian hashes the software PIN.
- The support document CUDS always uses the annex CUDS formula; apidian switches to the CUFE formula when the range has a technical key.
- Events reference the invoice's own `InvoiceTypeCode`; apidian reads it as a `type_documents` id, so a tipo 04 invoice became `91`.
- The resend suffix of an event ID is the last digit of the issue time instead of a random digit.
- The tacit acceptance note names the buyer from the invoice XML instead of the customers table.
- Received invoices are parsed as XML without re-escaping ampersands, so names with `&` are not escaped twice.
- Equivalent-document adjustment notes (types 25/26) carry the `DiscrepancyResponse` the annex requires, from the annex concept lists; apidian omits it.
- Both equivalent-document adjustment notes reference the corrected document's type code, and default their `CustomizationID` to it (`321` for games).
- Health documents follow MinSalud Res. 0948/2026 and Documento Técnico 2 v001 instead of the 2021 Enterprise template: one `Collection` per document (every `users_info` entry must agree), no `COPAGO`/`CUOTA_MODERADORA`/`PAGOS_COMPARTIDOS`/`ANTICIPO` names, an optional `FACTURA_SIN_CONTRATO` from the new `health_invoice_without_contract_id`, and `Resolución 0948:2026` as the act.
- The health extension sits between the DIAN extension and the signature slot (DT2 order), so the signer's slot is the third `ExtensionContent`; SS-Recaudo invoices carry no health extension.
- Health invoices write the `conceptoRecaudo` code as `schemeID` of every `PrepaidPayment`, including the `prepaid_payments` list, where apidian copies `idpayment`.
- Health credit and debit notes write one `InvoicePeriod` (the health period, else `invoice_period`); apidian writes both when both are sent.
- Health catalogs hold the current SISPRO rows: payment modalities 1–4 (05 is disabled), coverages 1–20 and the nine reasons for invoicing without contract.
- Events accept an optional `number` for the event `cbc:ID`, because the ID apidian derives repeats for repeated events such as partial payments.
- Equivalent documents without `type_operation_id` default to the first operation code their annex table lists; POS defaults to `10` for every invoice operation.
- Payroll documents render the `Reintegro` earning and deduction.
- Payroll `DevengadosTotal` and `DeduccionesTotal` must equal the sum of their concepts within ±2.00 (annex rules NIE187 and NIE188); larger differences are rejected.
- Payroll adjustments of type `Eliminar` write `NumeroSecuenciaXML` without `CodigoTrabajador`.
- Payroll documents omit optional groups that have no values.
- The unnumbered invoice template's SON line for ICA documents with allowances rounds to cents and names the currency; apidian passes `idcurrency` to `round()` as the precision (in half-down mode), so the amount in words depended on the currency id.
- Invoice templates 2 and 8 keep the height of the HTML `<title>` line but do not print the title text that mPDF writes at the top of the page.
- Receipts without a logo leave the logo space empty instead of showing mPDF's broken-image box.
- Templates print the health sections of their Blade views whenever the document carries health fields; apidian's Community build always passes `$healthfields = NULL`, so these sections have no oracle reference.
- The health users table prints "Cobertura" (the `health_coverages` name) where apidian Enterprise printed "Tipo Usuario", because MinSalud Res. 0948/2026 has no user type.
- At 375 px the administration screens fit the viewport and keep the menu button; apidian's pages overflow horizontally, so their left and right edges are cut off (see `e2e/visual-parity/reference/*-375.png` in the frontend repository).
- Copy buttons use only the Clipboard API, which browsers allow on HTTPS and localhost; the deprecated `document.execCommand('copy')` fallback is gone.
