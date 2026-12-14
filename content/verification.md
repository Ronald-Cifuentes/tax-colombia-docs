# Verification

How each part of the scope is proven. Unless a line says otherwise, the evidence is a test that runs in CI through
`docker compose run --rm test` in the repository named.

## Parity with apidian

- **HTTP API.** `tests/api/apidian_routes.rs` in tax-colombia-backend calls each of the 123 routes listed in the
  [apidian analysis](apidian-analysis.md), plus each route again without its optional parameter: 134 requests. The test
  fails when the router answers `405` or an empty `404`, so dropping a route breaks CI. On 2026-12-14 the same requests
  against `docker compose up` got 115 `401` (no token), 7 `403`, 6 `200`, 4 `422` and 2 `404` from a handler, with a
  body.
- **Documents.** The `dian` crate compares its output with 18 documents that the running apidian rendered
  (`crates/dian/tests/documents/apidian_*.rs` in tax-colombia-packages): invoices (basic, AIU, mandate, export,
  contingency 03 and 04, delivery, transport), credit and debit notes, the support document and its adjustment note,
  RADIAN events 030 to 034, and the AttachedDocument. `crates/dian-pdf/tests/visual_parity.rs` compares every PDF
  template with the PDF that apidian printed.
- **Screens.** 35 of apidian's 55 `GET` web routes have the same path in the frontend router
  (`src/app/AppRoutes.tsx`), and `/companies/:nit/production/:family` serves the invoice, support and event production
  pages. The other 17 are not screens:
    - The JSON and file routes behind the Blade screens are [Administration API](admin-api.md) endpoints:
      `configuration/tables`, `configuration/records`, `tax/records`, `documents/records`, `documents/downloadxml`,
      `documents/downloadpdf` and `company/{company}/document/{cufe}`.
    - `invoice/xml/{filename}` and `invoice/pdf/{filename}` repeat the API routes `/api/invoice/...`, which the server
      answers. `/listings` (declared twice) and `/portal` list catalog names; `/api/ubl2.1/listing` and
      `/admin-api/catalogs` serve the same catalogs.
    - `/taxes` and `/listconfigurations` point at methods that apidian's `HomeController` does not define.
    - `/qr`, `/pdf` and `/laravel-send-email` are leftovers: a fixed QR from 2014, a tutorial PDF, and an anonymous test
      mail to a fixed address. They are not ported.
- **Forms.** apidian's 20 `POST`, `PUT` and `PATCH` web routes became JSON endpoints of the Administration API,
  documented controller by controller; company creation uses `POST /api/ubl2.1/config/{nit}/{dv}`.

## Scope

| Scope item | Where | Evidence |
|---|---|---|
| CUFE, CUDE, CUDS | `dian` | `sha384_matches_the_cufe_example_of_the_dian_annex`, `credit_notes_reproduce_the_cude_example_of_the_annex`, `support_documents_reproduce_the_cuds_example_of_the_annex` (`crates/dian/src/unique_code/tests.rs`) |
| CUNE | `dian-payroll` | `cune_hashes_the_annex_fields_in_the_annex_order` |
| XAdES-EPES | `dian-signature` | `signed_invoice_matches_the_xmlsec_verified_golden_and_verifies`, `modified_signed_properties_break_their_digest` |
| QR | `dian`, `dian-payroll` | `invoice_cufe_and_qr_match_the_ones_apidian_computed`, `qr_points_to_the_dian_catalog_search` |
| Invoices and notes | `dian`, `POST /api/ubl2.1/invoice`, `credit-note`, `debit-note` | `credit_note_matches_apidian`, `debit_note_matches_apidian`; backend `accepted_invoices_are_signed_sent_attached_printed_mailed_and_announced` |
| AIU, mandates, exports | `dian`, `invoice-aiu`, `invoice-mandate`, `invoice-export` | `aiu_invoice_matches_apidian`, `export_invoice_matches_apidian`, `mandates_over_every_invoice_use_the_constant_reference_of_the_annex_example`; backend `export_invoices_without_a_declared_rate_print_the_current_dollar_rate` |
| POS and other equivalent documents | `dian`, `l10n_co_apidian_pos` | backend `every_equivalent_document_type_is_issued_on_eqdoc`, `equivalent_documents_use_their_own_software_and_environment`; the Odoo addon tests |
| Support documents | `dian`, `support-document`, `sd-credit-note` | `support_document_adjustment_note_matches_apidian`; backend lifecycle tests |
| Payroll | `dian-payroll`, `payroll` | backend `payroll_documents_are_signed_sent_and_recorded` |
| RADIAN events | `dian`, `send-event` | `express_acceptance_matches_apidian`, `tacit_acceptance_matches_apidian`; backend `title_value_events_are_sent_to_the_dian` |
| AttachedDocument | `dian` | `attached_document_wraps_the_signed_invoice_and_its_validation` |
| Health sector and RIPS | `dian`, `dian-pdf` | backend `health_invoices_and_notes_carry_their_rips` |
| PDF | `dian-pdf` | `every_template_matches_the_pdf_rendered_by_apidian` |
| Mail | `dian-server` | `accepted_invoices_are_signed_sent_attached_printed_mailed_and_announced` |
| Multi-company | `dian-server` | `document_summaries_are_limited_to_the_own_company` |
| Purchase documents received in DIAN | `dian-server` | `purchases_are_loaded_extracted_received_and_listed`, `rut_documents_are_read_with_the_configured_pdftotext` |
| Webhooks | `dian-server`, `dian-db` migration 2 | `webhooks_are_limited_and_require_https_on_public_deployments`, `webhook_secrets_are_sealed_and_imported_plaintext_still_signs` |
| npm | `dian-engine`, `dian-pdf` | smoke tests of the packed tarballs on Node.js 22, 24 and 26, Bun, Deno, workerd, Chromium and TypeScript |
| Source available, self-hosting | MIT on public repositories | every repository runs with `docker compose up`; `cargo install dian-server --locked` builds the server |

## Connection to DIAN

On 2026-12-14 a `GetStatus` request built and signed by the published `dian-engine`, with a self-signed certificate,
reached DIAN's habilitación service. DIAN rejected it with the fault code `s:Client`. An unsigned request fails earlier,
with `s:Sender` and "An error occurred when verifying security for the message". So the signed message gets past DIAN's
WS-Security check and is refused afterwards, as expected for a certificate that DIAN does not know. Acceptance of real
documents needs a certificate from an authorized certification authority and the company's enablement in DIAN, so no
test can show it without them.
