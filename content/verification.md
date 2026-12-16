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

One row per item of the project's feature checklist. Engine tests live in tax-colombia-packages, server tests in
tax-colombia-backend.

| Checklist item | Where | Evidence |
|---|---|---|
| Direct DIAN connection | `dian-transmission`, `dian-engine` | `every_operation_becomes_a_signed_post_to_its_environment` (`dian-engine`); the live request in [Connection to DIAN](#connection-to-dian) |
| UBL XML generation | `dian` | the 18 apidian reference documents above (`crates/dian/tests/documents/apidian_*.rs`). The documents are not validated against the OASIS UBL 2.1 schemas: annex 1.9 requires elements that OASIS UBL 2.1 lacks, such as `cac:WithholdingTaxTotal` in credit notes (rule CAS02, OASIS issue [UBL-18](https://issues.oasis-open.org/browse/UBL-18)), and documents rendered by apidian break the OASIS element order in places that DIAN accepts. DIAN's own schema package was not available for this check |
| XAdES-EPES signature | `dian-signature` | `signed_invoice_matches_the_xmlsec_verified_golden_and_verifies`, `modified_signed_properties_break_their_digest`; `xmlsec1_verifies_the_signed_goldens_and_rejects_a_changed_document` runs xmlsec1, an independent implementation, on the signed invoice and payroll; `invoices_signed_by_apidian_verify_as_xmlsec1_verifies_them` (`dian-wasm`) shows that the engine and xmlsec1 both accept the invoice that apidian signed and both reject it once it is changed |
| CUFE/CUDE | `dian` | `sha384_matches_the_cufe_example_of_the_dian_annex`, `credit_notes_reproduce_the_cude_example_of_the_annex`; `national_invoice_matches_apidian` gets the CUFE of the invoice that apidian signed with its own test certificate (fixture `event-034/attached-document.xml`) |
| Electronic invoice | `dian`, `POST /api/ubl2.1/invoice` | `national_invoice_matches_apidian`; server `accepted_invoices_are_signed_sent_attached_printed_mailed_and_announced` |
| Export invoice, exports | `dian`, `invoice-export` | `export_invoice_matches_apidian`; server `export_invoices_without_a_declared_rate_print_the_current_dollar_rate` |
| Contingency invoice | `dian` | `dian_contingency_invoice_matches_apidian_and_keeps_the_cufe_of_the_annex`, `contingency_transcription_matches_apidian`, `contingency_transcriptions_hash_the_software_pin_as_in_the_annex`. The type 04 code deliberately differs from apidian's: annex 1.9 keeps the invoice numbering for type 04 (section 12.2), so its CUFE uses the technical key, while apidian hashes the software PIN, which the annex reserves for type 03 (section 11.1.4, note 2) |
| Credit note, debit note | `dian`, `credit-note`, `debit-note` | `credit_note_matches_apidian`, `debit_note_matches_apidian` |
| Electronic POS, other equivalent documents | `dian`, `l10n_co_apidian_pos` | server `every_equivalent_document_type_is_issued_on_eqdoc`, `equivalent_documents_use_their_own_software_and_environment`; `equivalent_adjustment_notes_reference_the_equivalent_document` |
| Support document and its adjustments | `dian`, `support-document`, `sd-credit-note` | `support_documents_reproduce_the_cuds_example_of_the_annex`, `support_document_adjustment_note_matches_apidian` |
| Electronic payroll and its adjustments | `dian-payroll`, `payroll` | server `payroll_documents_are_signed_sent_and_recorded`; `a_replacement_wraps_a_whole_payroll_in_reemplazar`, `replacement_and_deletion_notes_satisfy_the_dian_schema` |
| RADIAN events, basic RADIAN events | `dian`, `send-event` | `receipt_acknowledgement_matches_apidian`, `claim_with_rejection_reason_matches_apidian`, `express_acceptance_matches_apidian`, `tacit_acceptance_matches_apidian`; server `accepted_events_are_printed_and_mailed_with_their_attached_document` finds the event files under apidian's names: `EV-`, `EVS-` (XML and ZIP), `ReqEV-` and `RptaEV-` followed by code, NIT, prefix and number, and the PDF `EVS-` followed by NIT, number and code |
| Circulation of títulos valor | `dian`, `dian-server` | events 035 to 051 in `crates/dian/tests/documents/radian_events.rs`, such as `aval_reports_the_guarantor_participation_and_the_guaranteed_parties_to_the_dian`, `complete_property_endorsement_identifies_endorser_endorsee_and_debtor` and `title_value_payment_reports_the_paid_amount_its_date_and_the_balance`, checked against the structures and CUDE compositions of the RADIAN annex (apidian stops at event 034); server `title_value_events_are_sent_to_the_dian` |
| PDF generation | `dian-pdf` | `every_template_matches_the_pdf_rendered_by_apidian` |
| QR code | `dian`, `dian-payroll`, `dian-pdf` | `invoice_cufe_and_qr_match_the_ones_apidian_computed`, `qr_points_to_the_dian_catalog_search`; `every_quick_response_code_decodes_to_the_text_of_its_document` reads the QR code printed in each PDF template with the rqrr decoder |
| AttachedDocument | `dian` | `attached_document_wraps_the_signed_invoice_and_its_validation` |
| Email delivery | `dian-server` | `accepted_invoices_are_signed_sent_attached_printed_mailed_and_announced`, `accepted_events_are_printed_and_mailed_with_their_attached_document`: subjects and ZIP containers of annex 1.9 sections 9.1 and 9.2, opened and checked for the event |
| Available on npm | `dian-engine`, `dian-pdf` | published on npmjs.com; smoke tests of the packed tarballs on Node.js 22, 24 and 26, Bun, Deno, workerd, Chromium and TypeScript |
| Framework independent | every crate and npm package | no web framework dependency; the same engine runs in those runtimes and in a NestJS point of sale; the Odoo addons use it through the server's HTTP API |
| Mandates | `dian`, `invoice-mandate` | `mandate_invoice_matches_apidian`, `mandates_over_every_invoice_use_the_constant_reference_of_the_annex_example` |
| AIU invoicing | `dian`, `invoice-aiu` | `aiu_invoice_matches_apidian` |
| RIPS and health sector | `dian`, `dian-pdf` | `health_invoices_carry_the_collection_between_dian_and_signature_extensions`, `invoice_rips_identify_the_obligated_issuer_and_the_invoice`; server `health_invoices_and_notes_carry_their_rips`. The health extension follows Resolución 948 de 2026. The server produces the RIPS JSON but does not submit it to the Ministry of Health's validator, which returns the CUV; the provider does that with its SISPRO credentials. apidian's public source only stores a `url_fevrips` setting |
| Multi-company management | `dian-server` | `document_summaries_are_limited_to_the_own_company` |
| DIAN purchase extraction | `dian-server` | `purchases_are_loaded_extracted_received_and_listed`, `rut_documents_are_read_with_the_configured_pdftotext`. Received documents come in by CUFE through `GetXmlByDocumentKey` (`load-document-by-cufe`, as in apidian), from the supplier's AttachedDocument (`process-seller-document-reception`), or from the report exported from DIAN's portal; DIAN's web service has no operation that lists received documents |
| Webhooks | `dian-server`, `dian-db` migration 2 | `webhooks_are_limited_and_require_https_on_public_deployments`, `webhook_secrets_are_sealed_and_imported_plaintext_still_signs` |
| Source code available | five public repositories, MIT | this documentation links them |
| Self-hosting | every repository | `docker compose up` in each one; `cargo install dian-server --locked` builds the server |

## Connection to DIAN

On 2026-12-14 a `GetStatus` request built and signed by the published `dian-engine`, with a self-signed certificate,
reached DIAN's habilitación service. DIAN rejected it with the fault code `s:Client`. An unsigned request fails earlier,
with `s:Sender` and "An error occurred when verifying security for the message". DIAN gives no reason for the first
fault, so it is an inference that the signed message passes the WS-Security check and is refused afterwards, as fits a
certificate that DIAN does not know. Acceptance of real documents needs a certificate from an authorized certification
authority and the company's enablement in DIAN, so no test can show it without them.
