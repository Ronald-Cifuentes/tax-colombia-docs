# Administration API contract

The React administration UI (frontend repository) talks to the server only over HTTP. Most screens of apidian were Blade
views rendered by session controllers (`routes/web.php`); this document turns every one of them into a JSON
endpoint under `/admin-api`, derived from the controller that rendered the original page. The UI also calls a
few existing apidian endpoints under `/api` directly; they are listed at the end with the exact shapes the UI
relies on.

## Conventions

| Topic | Rule |
|---|---|
| Base URL | `VITE_API_BASE_URL` (for example `http://localhost:8080`). Paths below are relative to it. |
| Format | Requests and responses are `application/json; charset=utf-8` unless a section says `multipart/form-data` or a file. Field names keep apidian's snake_case. |
| Headers | The UI always sends `Accept: application/json` and `X-Requested-With: XMLHttpRequest`. The server rejects state-changing requests without `X-Requested-With` (`403`), which together with `SameSite=Lax` cookies and a CORS allow-list protects the cookie session against cross-site requests. |
| Administrator session | `POST /admin-api/session` sets an `httpOnly`, `Secure`, `SameSite=Lax` session cookie. Every `/admin-api` endpoint except the portal ones and `/admin-api/session` requires it. The UI sends `credentials: include`. |
| Portal sessions | Owner, company (seller) and acquirer (customer) portals have their own cookie scoped to the party, created by the portal `session` endpoints below. |
| Company token | Calls to `/api/ubl2.1/...` carry `Authorization: Bearer <api_token>` of the company being configured, exactly as apidian expects. |
| Pagination | Paginated lists answer `{ "data": [...], "current_page": 1, "last_page": 3, "total": 42 }` (Laravel paginator keys). `page` is a 1-based query parameter. |
| Dates | `YYYY-MM-DD`; date-times `YYYY-MM-DD HH:MM:SS` in Colombian time, as stored by apidian. |

### Errors

| Status | Body | Meaning |
|---|---|---|
| `401` | `{ "message": "Unauthenticated." }` | Missing or expired session. Portal pages return to their login page. |
| `403` | `{ "message": "No tienes permiso para crear empresas." }` | Authenticated but not allowed. Portal checks add `"title"`. |
| `404` | `{ "message": "...", "title": "..." }` | Unknown resource. `title` is present on portal endpoints, mirroring `customerloginmensaje`. |
| `422` | `{ "message": "The given data was invalid.", "errors": { "field": ["message"] } }` | Laravel validation errors, shown under each field. |
| `500` | `{ "message": "Server Error" }` | Unexpected failure. |

## Administrator session

Port of `Auth\LoginController`.

| Method | Path | Request | Response |
|---|---|---|---|
| `GET` | `/admin-api/session` | — | `200 { "user": User }` or `401` |
| `POST` | `/admin-api/session` | `{ "email": "admin@example.com", "password": "<password>", "remember": true }` | `200 { "user": User }`, `422` with `errors.email` on wrong credentials |
| `DELETE` | `/admin-api/session` | — | `204` |

```json
{ "user": { "id": 1, "name": "Admin", "email": "admin@example.com", "api_token": "…", "is_platform_admin": true } }
```

`is_platform_admin` drives `ConfigurationController::configuration_admin` (create companies) and the
"Copiar Token" menu entry, which apidian hides for user id `1`.

## Catalogs

Port of `ConfigurationController::tables`.

`GET /admin-api/catalogs?names=type_documents,departments,municipalities`

`names` accepts any of `type_document_identifications`, `type_organizations`, `type_regimes`,
`type_liabilities`, `type_documents`, `departments`, `municipalities`. The answer has one key per requested name:

```json
{
  "type_documents": [{ "id": 1, "name": "Factura de Venta Nacional", "code": "01" }],
  "municipalities": [{ "id": 820, "name": "Bogotá, D.C.", "code": "11001", "department_id": 31 }]
}
```

Departments are restricted to Colombia (`country_id = 46`) and municipalities to those departments, as apidian does.

## Companies

### List — `GET /admin-api/companies`

Port of `HomeController::index` (`home.blade.php`).

```json
{
  "can_create_companies": true,
  "companies": [
    {
      "id": 1,
      "identification_number": "900123456",
      "dv": "8",
      "total_documents": 21,
      "user": { "name": "ORACLE TEST SAS", "email": "oracle@example.com", "api_token": "…" },
      "type_document_identification_id": 6,
      "type_regime_id": 1,
      "type_liability_id": 14,
      "municipality_id": 820,
      "merchant_registration": "0000000-00",
      "address": "CALLE 1 # 2-3",
      "phone": "3001234567",
      "certificate": { "name": "firma.p12", "expiration_date": "2027-01-01" }
    }
  ]
}
```

`certificate` is `null` when none is stored.

### Update — `PUT /admin-api/companies/{id}`

Port of `HomeController::update`. Body (all required, validated as in apidian):

```json
{
  "identification_number": "900123456", "dv": "8", "type_document_identification_id": "6",
  "type_regime_id": "1", "type_liability_id": "14", "municipality_id": "820",
  "merchant_registration": "0000000-00", "phone": "3001234567", "address": "CALLE 1 # 2-3"
}
```

Answers `200 { "success": true, "message": "Empresa actualizada exitosamente" }` or `422`.

### Records — `GET /admin-api/companies/records`

Port of `ConfigurationController::records` (Vue "Lista de Empresa"): `{ "data": [{ "key": 1,
"identification_number": "900123456", "name": "…", "email": "…", "created_at": "2026-12-11", "token": "…" }] }`.
Users without company have `identification_number: null`; the UI skips them.

### Profile — `GET /admin-api/companies/{nit}`

Data the production, resolution and document screens need about one company (port of the variables
`ProductionController::index` passes to its views):

```json
{
  "id": 1, "identification_number": "900123456", "dv": "8", "name": "ORACLE TEST SAS",
  "email": "oracle@example.com", "api_token": "…",
  "environments": {
    "invoice": { "environment_id": 2, "software_url": "https://vpfe-hab.dian.gov.co/WcfDianCustomerServices.svc",
                 "software": { "identifier": "…", "pin": "12345" } },
    "support": { "environment_id": 2, "software_url": "…", "software": null },
    "event": { "environment_id": 2, "software_url": "…", "software": null }
  }
}
```

`environment_id` is `1` (production) or `2` (habilitation): `type_environment_id`, `payroll_type_environment_id`
… of the company per family; `software_url` is the URL of the software of that family.

### RUT extraction — `POST /admin-api/companies/rut`

Port of `ConfigurationController::extractRut`. `multipart/form-data` with field `rut` (PDF).

- `200 { "success": true, "fields": { "nit": "900123456", "dv": "8", "business_name": "…", "department_id": 31, "municipality_id": 820, "type_regime_id": 2, … } }`
- `200 { "success": false, "message": "…" }` when the PDF cannot be parsed (apidian answers 200 too).
- `400 { "success": false, "message": "El archivo debe ser un PDF válido." }`

## Mail settings

Port of `CompanyUserController::emailIndex` / `emailStore`.

`GET /admin-api/companies/{id}/mail-settings`

```json
{
  "company": { "name": "ORACLE TEST SAS", "email": "oracle@example.com", "identification_number": "900123456", "dv": "8" },
  "settings": { "mail_host": "smtp.mailtrap.io", "mail_port": 2525, "mail_username": null, "mail_encryption": "tls",
                "mail_from_address": null, "mail_from_name": null, "has_custom_config": false }
}
```

`PUT /admin-api/companies/{id}/mail-settings` with `mail_host`, `mail_port`, `mail_username`, `mail_password`
(may be empty when `has_custom_config` is true to keep the stored one), `mail_encryption` (`tls`/`ssl`),
`mail_from_address`, `mail_from_name`. Answers `200 { "message": "…" }` or `422`.

## Taxes

Port of `TaxController::records`: `GET /admin-api/taxes` → `[{ "id": 1, "name": "IVA", "description": "Impuesto de Valor Agregado", "code": "01" }]`.

## Resolutions

Port of `ResolutionController`.

| Method | Path | Notes |
|---|---|---|
| `GET` | `/admin-api/companies/{nit}/resolutions?type_document_ids=1,4&page=1` | `type_document_ids` optional; paginated |
| `POST` | `/admin-api/companies/{nit}/resolutions` | body `ResolutionInput`; `201 { "success": true, "message": "Resolución creada exitosamente." }` |
| `PUT` | `/admin-api/companies/{nit}/resolutions/{id}` | body `ResolutionInput` without `prefix` (read-only in edit) |
| `PATCH` | `/admin-api/companies/{nit}/resolutions/{id}/environment` | copies the company environment to a resolution without one |

Resolution item:

```json
{
  "id": 7, "type_document_id": 1, "type_document": { "name": "Factura de Venta Nacional", "code": "01" },
  "prefix": "SETP", "resolution": "18760000001", "resolution_date": "2019-01-19",
  "technical_key": "fc8eac422eba16e22ffd8c6f94b3f40a6e38162c", "from": 990000000, "to": 995000000,
  "date_from": "2019-01-19", "date_to": "2030-01-19", "type_environment_id": 2
}
```

`ResolutionInput`: `type_document_id`, `prefix`, `resolution`, `resolution_date`, `technical_key`, `from`, `to`,
`date_from`, `date_to` (strings from the form). Codes `91`–`94` (simplified resolutions) only require type,
prefix and range, as in apidian.

## Issued documents

Port of `HomeController::company`, `ProductionController::index` list partials and `DocumentController`.

`GET /admin-api/companies/{nit}/documents?scope=invoice&search_field=number&search=990&search_to=&page=1`

- `scope`: `invoice` (types 1–5), `support` (11, 13) or `all`.
- `search_field`: `number`, `prefix`, `client`, `date` (then `search` is the start and `search_to` the end),
  `type` (type id), `state` (`si`/`no`), `ambient` (`hab`/`prod`).

```json
{
  "data": [{
    "id": 300, "identification_number": "900123456", "prefix": "SETP", "number": "990000204",
    "date_issue": "2026-12-11 12:37:50", "ambient_id": 2, "state_document_id": 1,
    "type_document": { "id": 1, "name": "Factura de Venta Nacional" },
    "client": { "name": "CLIENTE DEMO S.A.S.", "identification_number": "900765432", "dv": "6", "type_document_identification_name": "NIT" },
    "total_tax": "19950.00", "subtotal": "105000.00", "total": "114950.00",
    "xml": "FES-SETP990000204.xml", "pdf": "FES-SETP990000204.pdf", "cufe": "…",
    "response_dian": { "Envelope": { … } }, "request_api": { … }
  }],
  "current_page": 1, "last_page": 2, "total": 21
}
```

| Method | Path | Port of | Response |
|---|---|---|---|
| `GET` | `/admin-api/companies/{nit}/documents/{cufe}/xml` | `HomeController::getXml` | DIAN `GetStatus` answer as JSON |
| `POST` | `/admin-api/documents/{id}/state` | `DocumentController::changeState` | `200 { "success": true }` |
| `GET` | `/admin-api/documents/records` | `DocumentController::records` | `{ "data": [{ "key", "number", "client", "currency", "date", "sale", "total_discount", "total_tax", "subtotal", "total", "xml", "pdf" }] }` |
| `GET` | `/admin-api/documents/download/{xml\|pdf}/{file}` | `DocumentController::downloadxml/downloadpdf` | the file |

## Received documents (RADIAN)

Port of `HomeController::events` and `partials/events/table`.

`GET /admin-api/companies/{nit}/received-documents?search_field=number&search=&search_to=&page=1`
(`search_field`: `number`, `prefix`, `nit`, `name`, `date`).

```json
{
  "data": [{
    "id": 1, "type_document_id": 1, "type_document_name": "Factura de Venta Nacional",
    "date_issue": "2026-12-10 09:30:00", "identification_number": "900765432", "dv": "6",
    "name_seller": "CLIENTE DEMO S.A.S.", "prefix": "FEPV", "number": "FEPV1234",
    "total_tax": "19000.00", "total": "119000.00", "xml": "attached.xml", "pdf": "document.pdf",
    "cufe": "…", "acu_recibo": 0, "rec_bienes": 0, "aceptacion": 0, "rechazo": 0
  }],
  "current_page": 1, "last_page": 1, "total": 1
}
```

Events are sent with apidian's `POST /api/accept-reject-document` (see below).

## Production enablement

Port of `ProductionController`.

| Method | Path | Body | Response |
|---|---|---|---|
| `PUT` | `/admin-api/companies/{nit}/software/{invoice\|support}` | `{ "id": "…", "pin": "12345" }` | `{ "message": "…" }` (`storeSoftware`) |
| `PUT` | `/admin-api/companies/{nit}/environments/{invoice\|support\|event}` | `{ "environment_id": 1 }` | `{ "message": "…" }` (`updateEnvironment`) |
| `POST` | `/admin-api/companies/{nit}/production/process` | `{ "test_set_id": "…", "step": 1, "type": "invoice", "zipkey": null }` | step 1 `{ "success": true, "zipkey": "…" }`; steps 2–3 `{ "success": true }`; failure `{ "error": "…" }` (`process`) |
| `POST` | `/admin-api/companies/{nit}/production/numbering-ranges` | `{ "type": "invoice" }` | the DIAN `GetNumberingRange` answer wrapped as `{ "ResponseDian": { "Envelope": { … } } }` (`consultarResoluciones`) |

## Log viewer

Port of `rap2hpoutre/laravel-log-viewer`, which apidian mounts at `/logs`.

| Method | Path | Response |
|---|---|---|
| `GET` | `/admin-api/logs?file=laravel-2026-12-11.log` | `{ "files": ["…"], "current_file": "…", "logs": [{ "context": "local", "level": "error", "level_class": "danger", "date": "2026-12-11 12:42:39", "text": "…", "stack": "…" }] }`; `logs` is `null` for files over 50 MB |
| `GET` | `/admin-api/logs/{file}/download` | the file |
| `POST` | `/admin-api/logs/{file}/clean` | `204` |
| `DELETE` | `/admin-api/logs/{file}` | `204` |

`file` is a name from `files`; the server must reject anything else (no path traversal). `level_class` is one of
`info`, `warning`, `danger`.

## Portals

Ports of `OwnerApiLoginController`, `SellerLoginController`, `CustomerLoginController` and
`AcceptRejectDocumentController`. Outcomes that apidian rendered with `customerloginmensaje` are returned as
`{ "title": "…", "message": "…" }` (also in `4xx` bodies).

Portal document item:

```json
{ "id": 1, "type_document_id": 1, "type_document_name": "Factura de Venta Nacional", "date_issue": "2026-12-11 10:15:30",
  "identification_number": "900123456", "customer": "900765432", "prefix": "SETP", "number": "990000001",
  "xml": "….xml", "pdf": "….pdf", "aceptacion": 0 }
```

Document searches take `search_field` and `search_value` with the codes of the original select
(`1`–`5`, `11`: number within that document type; owner: `6` date, `7` company NIT, `8` customer, `9` prefix;
company: `6` date, `7` customer, `8` prefix; RADIAN: `1` number, `2` seller NIT, `3` seller name, `4`–`7` event
received, `8` prefix).

| Method | Path | Body | Response |
|---|---|---|---|
| `POST` | `/admin-api/portals/owner/session` | `{ "password": "…" }` | `204` or `422 errors.password` |
| `GET` | `/admin-api/portals/owner/documents?search_field=&search_value=&page=` | — | paginated portal documents (20 per page) |
| `PUT` | `/admin-api/portals/owner/password` | `{ "password": "…", "password_confirmation": "…" }` | `{ "title", "message" }` |
| `GET` | `/admin-api/portals/sellers/{nit}` | — | `204`, or `403`/`404` `{ "title": "Error en el ingreso para empresas", "message": "…" }` |
| `POST` | `/admin-api/portals/sellers/{nit}/session` | `{ "password": "…" }` | `204` or `422` |
| `GET` | `/admin-api/portals/sellers/{nit}/documents?search_field=&search_value=&page=` | — | paginated portal documents (15 per page) |
| `GET` | `/admin-api/portals/sellers/{nit}/received-documents?search_field=&search_value=&page=` | — | paginated received documents (same item as above) |
| `POST` | `/admin-api/portals/sellers/{nit}/received-documents` | `multipart/form-data` `formFileInput` (AttachedDocument XML) | `{ "title", "message" }` |
| `PUT` | `/admin-api/portals/sellers/{nit}/password` | password + confirmation | `{ "title", "message" }` |
| `POST` | `/admin-api/portals/sellers/{nit}/password-recovery` | — | `{ "title", "message" }` (mails the new password link) |
| `POST` | `/admin-api/portals/sellers/{nit}/password-recovery/{hash}` | — | `{ "title", "message" }` |
| `GET` | `/admin-api/portals/customers/{nit}/{customer}` | — | `204` or `404 { "title", "message" }` |
| `POST` | `/admin-api/portals/customers/{nit}/{customer}/session` | `{ "password": "…" }` | `204` or `422` |
| `GET` | `/admin-api/portals/customers/{nit}/{customer}/documents` | — | `{ "data": [portal document] }` (accepted documents, not paginated) |
| `PUT` | `/admin-api/portals/customers/{nit}/{customer}/password` | password + confirmation | `{ "title", "message" }` |
| `POST` | `/admin-api/portals/customers/{customer}/password-recovery` | — | `{ "title", "message" }` |
| `POST` | `/admin-api/portals/customers/{customer}/password-recovery/{hash}` | — | `{ "title", "message" }` |

Password rules are apidian's: `password` required, minimum 5 characters, `password_confirmation` equal.

## apidian endpoints called directly

| Method | Path | Auth | Used by | Body → Response |
|---|---|---|---|---|
| `POST` | `/api/ubl2.1/config/{nit}/{dv}` | operator `API_KEY` as Bearer, or the platform administrator session (cookie + `X-Requested-With`) | company wizard | company form → `{ "success": true, "message": "…", "token": "…" }` |
| `PUT` | `/api/ubl2.1/config/certificate` | Bearer | company edit, wizard | `{ "certificate": "<base64 .p12>", "password": "…" }` → `{ "success", "message" }` |
| `PUT` | `/api/ubl2.1/config/logo` | Bearer | company edit | `{ "logo": "<base64 jpg>" }` → `{ "success", "message" }` |
| `PUT` | `/api/ubl2.1/config/software` | Bearer | wizard | `{ "id", "pin", "idsupportdocument": null, "pinsupportdocument": null }` |
| `PUT` | `/api/ubl2.1/config/resolution` | Bearer | wizard | resolution (and the optional credit note resolution) |
| `GET` | `/api/ubl2.1/table/resolutions/{nit}/1` | Bearer | wizard | `{ "resolutions": [...] }` |
| `POST` | `/api/ubl2.1/invoice` | Bearer | wizard, bulk upload | invoice JSON → apidian answer (`ResponseDian`) |
| `POST` | `/api/ubl2.1/next-consecutive` | Bearer | credit note | `{ "type_document_id": 4, "prefix": "NC" }` → `{ "number": 9 }` |
| `POST` | `/api/ubl2.1/credit-note` | Bearer | credit note | credit note JSON → apidian answer |
| `POST` | `/api/accept-reject-document` | see [Event authentication](#event-authentication) | RADIAN events, accept/reject page, tacit acceptance | `multipart/form-data` (`company_idnumber`, `company_dv`, `company_name`, `customer_idnumber`, `prefix`, `docnumber`, `issuedate`, `cufe`, `eventcode`, `rejection_id`) → `{ "success", "message", "detail" }` when `Accept: application/json` |
| `POST` | `/api/send-email-customer` | none | portals | `multipart/form-data` (`company_idnumber`, `prefix`, `number`) → `{ "success", "message" }` |
| `GET` | `/api/receivedfile/{customer}/{file}` | none | RADIAN events | the file |
| `GET` | `/api/view/{nit}/{file}` | none | document list | the file (opened in a new tab) |
| `GET` | `/api/download/{nit}/{file}` | none | portals | the file (`ALLOW_PUBLIC_DOWNLOAD`) |
| `GET` | `/api/documentation` | session | Swagger page | Swagger UI (L5-Swagger) |

### Event authentication

`POST /api/accept-reject-document` acts for one company: `company_idnumber` for the tacit acceptance (`eventcode` 5)
and `customer_idnumber` for every other event. The server signs the event with that company's certificate, so it
accepts exactly one of these credentials:

| Credential | Allowed acting company |
|---|---|
| `Authorization: Bearer <api_token>` | the company that owns the token (another company answers `403`) |
| Administrator session cookie | any company for the platform administrator; otherwise only the administrator's own company |
| Owner portal session cookie | any company |
| Seller portal session cookie | the company of the seller session |
| Customer portal session cookie | the acquirer of the customer session, when it is a registered company |

Requests authenticated by a cookie must send `X-Requested-With` (otherwise `403`). Without a valid credential for the
acting company the answer is `401 { "message": "Unauthenticated." }`.

## Deliberate differences from apidian

- `POST /api/accept-reject-document` and `POST /api/ubl2.1/config/{nit}/{dv}` require authentication. apidian accepted
  them anonymously, which let anyone sign RADIAN events with a company's certificate or create companies.
- Sessions are cookie-based JSON endpoints instead of server-rendered forms; CSRF protection relies on
  `SameSite` cookies plus the `X-Requested-With` requirement instead of a hidden `_token` field.
- The owner portal sends the password in a `POST` body. apidian reversed the characters and sent their codes in a
  `GET` query string, which is not a hash and leaks the secret to logs and browser history.
- Portal document searches require the portal session; apidian's `okownersearch`, `oksellerssearch` and
  `oksellersradiansearch` answered without any password.
- The credit note references the invoice by its real prefix and number; apidian read them from fixed table
  columns (`nth-child`) and broke when the columns moved.
- Document downloads in "Lista de Documentos" use `/admin-api/documents/download/...` because the SPA cannot
  serve apidian's session-only `documents/downloadxml` web routes.
