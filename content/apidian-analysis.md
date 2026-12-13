# apidian analysis

Snapshot analysed: github.com/facturalatam/apidian at commit `da4ed764` (2026-08-14, Community edition, MIT),
with its signing/SOAP dependency `ubl21dian/torresoftware` (LGPL, used only as behavioural evidence through the
running application, never as source).

## Method

- REA `analyze_javascript_application` over the shipped JavaScript (`resources/js/app.js`, `public/js/app.js`):
  the Vue bundle calls only two endpoints directly, `/api/ubl2.1/invoice` and `/configuration/extract-rut`; every
  other screen is server-rendered Blade.
- REA `capture_browser_scenario` against the original application running in Docker (PHP 8.2, MariaDB 11.5):
  the live UI is a minimal sidebar layout (Empresas, Documentación, Logs); the Porto theme in `public/porto-light`
  is not what the screens load.
- The same running application rendered reference XML, CUFE values and PDFs for the parity tests in
  `crates/dian/tests/fixtures/apidian` in the packages repository.

## Security findings in apidian that the port does not reproduce

- `api_token` is `sha256(NIT)` and the company user password is the NIT, so anyone who knows a public NIT can
  compute the token.
- `PUT /api/ubl2.1/config/certificate` echoes the certificate password in its response.
- Legacy PKCS#12 certificates are sent over plain HTTP to an external "certificate modernizer" service.
- Several locked dependency ranges carry published advisories (Laravel 10, dompdf 2, Carbon 2).

## HTTP API (123 routes)

| Method | Path | apidian handler |
|---|---|---|
| POST | `/api/ubl2.1/config/{nit}/{dv?}` | Api\ConfigurationController@store |
| POST | `/api/ubl2.1/config/delete/{nit}/{email}` | Api\ConfigurationController@destroyCompany |
| GET | `/api/ubl2.1/listing` | Api\ListingController@all |
| PUT | `/api/ubl2.1/plan` | Api\ConfigurationController@storePlan |
| GET | `/api/ubl2.1/plan/query/{id?}` | Api\ConfigurationController@queryPlan |
| GET | `/api/ubl2.1/plan/queryusersbyplan/{id}` | Api\ConfigurationController@queryUsersByPlan |
| PUT | `/api/ubl2.1/administrator` | Api\ConfigurationController@storeAdministrator |
| GET | `/api/ubl2.1/administrator/query/{nit?}` | Api\ConfigurationController@queryAdministrator |
| GET | `/api/ubl2.1/administrator/queryusersbyadmin/{nit}` | Api\ConfigurationController@queryUsersByAdministrator |
| POST | `/api/ubl2.1/signdocument` | Api\SignDocumentController@signdocument |
| POST | `/api/ubl2.1/senddocument` | Api\SendDocumentController@senddocument |
| POST | `/api/ubl2.1/statusdocument` | Api\StatusDocumentController@statusdocument |
| POST | `/api/ubl2.1/statuszip` | Api\StatusZipController@statuszip |
| GET | `/api/ubl2.1/currencies` | Api\TrmController@getAllCurrencies |
| GET | `/api/ubl2.1/trm` | Api\TrmController@getHtmlTrm |
| GET | `/api/reload-pdf/{identification}/{file}/{cufe}` | Api\DownloadController@reloadPdf |
| GET | `/api/templates` | Api\ConfigurationController@getTemplates |
| PUT | `/api/templates` | Api\ConfigurationController@updateTemplate |
| POST | `/api/process-seller-document-reception` | Api\RadianEventController@processSellerDocumentReception |
| POST | `/api/load-document-by-cufe` | Api\RadianEventController@loadDocumentByCufe |
| GET | `/api/customer/{document}/{nit}` | Api\CustomerController@getAcquirer |
| GET | `/api/table/health_type_document_identifications` | Api\ConfigurationController@table_health_type_document_identifications |
| GET | `/api/table/resolutions/{identification_number?}/{type_id?}` | Api\ConfigurationController@table_resolutions |
| GET | `/api/table/municipality-code-by-facturador/{codefacturador}` | Api\MunicipalityController@codeByFacturador |
| POST | `/api/table/municipality-codes-by-facturador` | Api\MunicipalityController@codesByFacturador |
| GET | `/api/table/payment-methods` | Api\PaymentController@getPaymentMethods |
| GET | `/api/table/payment-forms` | Api\PaymentController@getPaymentForms |
| POST | `/api/table/payment-methods` | Api\PaymentController@store |
| PUT | `/api/table/payment-methods/{id}` | Api\PaymentController@update |
| DELETE | `/api/table/payment-methods/{id}` | Api\PaymentController@destroy |
| DELETE | `/api/table/payment-methods` | Api\PaymentController@destroyByFields |
| GET | `/api/table/items` | Api\ItemController@records |
| PUT | `/api/whatsapp-config` | Api\WhatsappConfigController@store |
| GET | `/api/whatsapp-config` | Api\WhatsappConfigController@show |
| POST | `/api/whatsapp-config/send-message` | Api\WhatsappConfigController@sendMessage |
| POST | `/api/whatsapp-config/send-message-pdf` | Api\WhatsappConfigController@sendMessageWithPDF |
| POST | `/api/ubl2.1/xml/document/{trackId}/{GuardarEn?}` | Api\XmlDocumentController@document |
| GET | `/api/ubl2.1/emailconfig` | Api\ConfigurationController@emailconfig |
| GET | `/api/ubl2.1/plan/infoplanuser` | Api\ConfigurationController@infoPlanUser |
| POST | `/api/ubl2.1/join-pdfs` | Api\MiscelaneousController@joinPDFs |
| GET | `/api/ubl2.1/name-by-nit/{nit}` | Api\MiscelaneousController@nameByNit |
| GET | `/api/ubl2.1/SearchCompany/{nit}` | Api\MiscelaneousController@SearchCompany |
| PUT | `/api/ubl2.1/register-update-customer` | Api\ConfigurationController@RegCustomer |
| PUT | `/api/ubl2.1/certificate-end-date` | Api\ConfigurationController@CertificateEndDate |
| GET | `/api/ubl2.1/check-openssl-config` | Api\ConfigurationController@checkOpenSSLConfig |
| PUT | `/api/ubl2.1/config/software` | Api\ConfigurationController@storeSoftware |
| PUT | `/api/ubl2.1/config/softwaresupportdocument` | Api\ConfigurationController@storeSoftware |
| PUT | `/api/ubl2.1/config/certificate` | Api\ConfigurationController@storeCertificate |
| PUT | `/api/ubl2.1/config/resolution` | Api\ConfigurationController@storeResolution |
| PUT | `/api/ubl2.1/config/environment` | Api\ConfigurationController@storeEnvironment |
| PUT | `/api/ubl2.1/config/logo` | Api\ConfigurationController@storeLogo |
| PUT | `/api/ubl2.1/config/generateddocuments` | Api\ConfigurationController@storeInitialDocument |
| POST | `/api/ubl2.1/delete/company/{nit}/{dv}` | Api\ConfigurationController@deleteCompany |
| POST | `/api/ubl2.1/next-consecutive` | Api\MiscelaneousController@NextConsecutive |
| POST | `/api/ubl2.1/regeneratepdf` | Api\RegeneratePDFController@document_request |
| POST | `/api/ubl2.1/regeneratepdf/{prefix}/{number}/{cufe}` | Api\RegeneratePDFController@document_url |
| GET | `/api/ubl2.1/certificates-listing` | Api\ConfigurationController@certificates_listing |
| GET | `/api/ubl2.1/certificates-listing/{company_identification_number}` | Api\ConfigurationController@certificates_listing |
| POST | `/api/ubl2.1/invoice/preeliminar-view` | Api\InvoiceController@preeliminarview |
| POST | `/api/ubl2.1/invoice/{testSetId}` | Api\InvoiceController@testSetStore |
| POST | `/api/ubl2.1/invoice` | Api\InvoiceController@store |
| GET | `/api/ubl2.1/invoice/current_number/{type}/{prefix?}/{ignore_state_document_id?}` | Api\InvoiceController@currentNumber |
| GET | `/api/ubl2.1/invoice/state_document/{type}/{number}` | Api\InvoiceController@changestateDocument |
| POST | `/api/ubl2.1/invoice-export/{testSetId}` | Api\InvoiceExportController@testSetStore |
| POST | `/api/ubl2.1/invoice-export` | Api\InvoiceExportController@store |
| POST | `/api/ubl2.1/invoice-contingency/{testSetId}` | Api\InvoiceContingencyController@testSetStore |
| POST | `/api/ubl2.1/invoice-contingency` | Api\InvoiceContingencyController@store |
| POST | `/api/ubl2.1/invoice-contingency-4/send_pendings/{prefix?}/{number?}` | Api\InvoiceContingencyController@send_pendings |
| POST | `/api/ubl2.1/invoice-contingency-4` | Api\InvoiceContingencyController@store_type_4 |
| POST | `/api/ubl2.1/invoice-aiu/{testSetId}` | Api\InvoiceAIUController@testSetStore |
| POST | `/api/ubl2.1/invoice-aiu` | Api\InvoiceAIUController@store |
| POST | `/api/ubl2.1/invoice-mandate/{testSetId}` | Api\InvoiceMandateController@testSetStore |
| POST | `/api/ubl2.1/invoice-mandate` | Api\InvoiceMandateController@store |
| POST | `/api/ubl2.1/invoice-transport/{testSetId}` | Api\InvoiceTransportController@testSetStore |
| POST | `/api/ubl2.1/invoice-transport` | Api\InvoiceTransportController@store |
| POST | `/api/ubl2.1/credit-note/{testSetId}` | Api\CreditNoteController@testSetStore |
| POST | `/api/ubl2.1/credit-note` | Api\CreditNoteController@store |
| POST | `/api/ubl2.1/debit-note/{testSetId}` | Api\DebitNoteController@testSetStore |
| POST | `/api/ubl2.1/debit-note` | Api\DebitNoteController@store |
| POST | `/api/ubl2.1/support-document/{testSetId}` | Api\SupportDocumentController@testSetStore |
| POST | `/api/ubl2.1/support-document` | Api\SupportDocumentController@store |
| POST | `/api/ubl2.1/sd-credit-note/{testSetId}` | Api\sdCreditNoteController@testSetStore |
| POST | `/api/ubl2.1/sd-credit-note` | Api\sdCreditNoteController@store |
| POST | `/api/ubl2.1/add-to-batch/invoice/{batch}` | Api\BatchController@addinvoice |
| POST | `/api/ubl2.1/add-to-batch/invoice-aiu/{batch}` | Api\BatchController@addinvoiceaiu |
| POST | `/api/ubl2.1/add-to-batch/invoice-mandate/{batch}` | Api\BatchController@addinvoicemandate |
| POST | `/api/ubl2.1/add-to-batch/invoice-export/{batch}` | Api\BatchController@addinvoiceexport |
| POST | `/api/ubl2.1/add-to-batch/invoice-contingency/{batch}` | Api\BatchController@addinvoicecontingency |
| POST | `/api/ubl2.1/add-to-batch/credit-note/{batch}` | Api\BatchController@addcreditnote |
| POST | `/api/ubl2.1/add-to-batch/debit-note/{batch}` | Api\BatchController@adddebitnote |
| POST | `/api/ubl2.1/send-batch/{batch}` | Api\BatchController@sendbatch |
| POST | `/api/ubl2.1/status/zip/{trackId}/{GuardarEn?}` | Api\StateController@zip |
| POST | `/api/ubl2.1/status/document/{trackId}/{GuardarEn?}` | Api\StateController@document |
| POST | `/api/ubl2.1/status/events-document/{trackId}` | Api\StateController@events_document |
| POST | `/api/ubl2.1/numbering-range` | Api\NumberingRangeController@NumberingRange |
| POST | `/api/ubl2.1/send-email` | Api\SendEmailController@SendEmail |
| POST | `/api/ubl2.1/send-email/external` | Api\SendEmailController@sendExternalDocument |
| POST | `/api/ubl2.1/send_mail` | EmailController@send |
| POST | `/api/ubl2.1/send-event` | Api\SendEventController@sendevent |
| POST | `/api/ubl2.1/query-events-prefix-number/{prefix}/{number}` | Api\SendEventController@queryeventsprefixnumber |
| POST | `/api/ubl2.1/send-event-data` | Api\SendEventController@sendeventdata |
| POST | `/api/ubl2.1/query-events-uuid/{uuid}` | Api\SendEventController@queryeventsuuid |
| POST | `/api/ubl2.1/query-events-cufe-dian/{cufe}/{ambiente}` | Api\SendEventController@queryeventscufedian |
| GET | `/api/ubl2.1/download/{identification}/{file}/{type_response?}` | Api\DownloadController@publicDownload |
| GET | `/api/invoice/xml/{filename}` | closure |
| GET | `/api/invoice/pdf/{filename}` | closure |
| GET | `/api/invoice/{identification}/{filename}` | closure |
| GET | `/api/receivedfile/{identification}/{filename}` | closure |
| GET | `/api/information/{nit}` | ResumeController@information |
| GET | `/api/information/{nit}/{desde}` | ResumeController@information |
| GET | `/api/information/{nit}/{desde}/{hasta}` | ResumeController@information |
| GET | `/api/information/{nit}/page/{page}/page` | ResumeController@information_by_page |
| GET | `/api/total_documents/{nit}` | ResumeController@information_totals |
| GET | `/api/total_documents/{nit}/{desde}` | ResumeController@information_totals |
| GET | `/api/total_documents/{nit}/{desde}/{hasta}` | ResumeController@information_totals |
| POST | `/api/change-customer-password/{customer_idnumber}/{show_view}` | CustomerLoginController@RetrievePassword |
| POST | `/api/send-email-customer` | Api\SendEmailController@SendEmailCustomer |
| POST | `/api/send-email-customer/{ShowView}` | Api\SendEmailController@SendEmailCustomer |
| POST | `/api/add-customers-documentos-xml/{nit}` | Api\AddCostumersDocumentsXML@Organize |
| POST | `/api/accept-reject-document` | AcceptRejectDocumentController@ExecuteAcceptRejectDocument |
| POST | `/api/download-file` | AcceptRejectDocumentController@DownloadFile |
| GET | `/api/download/{identification}/{file}/{type_response?}` |  |
| GET | `/api/view/{identification}/{file}` | closure |

## Web screens (75 routes)

| Method | Path | apidian handler |
|---|---|---|
| GET | `/login` | Auth\LoginController@showLoginForm |
| POST | `/login` | Auth\LoginController@login |
| POST | `/logout` | Auth\LoginController@logout |
| GET | `/ownerapilogin` | OwnerApiLoginController@ShowOwnerLoginForm |
| GET | `/okownerlogin` | OwnerApiLoginController@PasswordOwnerVerify |
| GET | `/okownersearch` | OwnerApiLoginController@OwnerSearch |
| GET | `/owner-password` | OwnerApiLoginController@OwnerPassword |
| POST | `/reset-owner-password` | OwnerApiLoginController@ResetOwnerPassword |
| GET | `/sellerlogin/{company_idnumber}` | SellerLoginController@ShowSellerLoginForm |
| GET | `/oksellerlogin/{company_idnumber}` | SellerLoginController@PasswordSellerVerify |
| GET | `/oksellerssearch/{company_idnumber}` | SellerLoginController@SellersSearch |
| POST | `/oksellersdocumentsreception/{company_idnumber}` | SellerLoginController@SellersDocumentsReceptionView |
| POST | `/sellers-document-reception/{company_idnumber}` | SellerLoginController@SellersDocumentsReception |
| GET | `/oksellersradianevents/{company_idnumber}` | SellerLoginController@SellersRadianEventsView |
| GET | `/oksellersradiansearch/{company_idnumber}` | SellerLoginController@SellersRadianSearch |
| GET | `/seller-password/{company_idnumber}` | SellerLoginController@SellerPassword |
| POST | `/reset-seller-password/{company_idnumber}` | SellerLoginController@ResetSellerPassword |
| GET | `/retrieve-password-seller/{company_idnumber}` | SellerLoginController@RetrievePasswordSeller |
| GET | `/accept-retrieve-password-seller/{company_idnumber}/{hash}` | SellerLoginController@AcceptRetrievePasswordSeller |
| GET | `/customerlogin/{company_idnumber}/{customer_idnumber}` | CustomerLoginController@ShowLoginForm |
| POST | `/okcustomerlogin/{company_idnumber}/{customer_idnumber}` | CustomerLoginController@PasswordVerify |
| GET | `/customer-password/{company_idnumber}/{customer_idnumber}` | CustomerLoginController@CustomerPassword |
| POST | `/reset-customer-password/{company_idnumber}/{customer_idnumber}` | CustomerLoginController@ResetCustomerPassword |
| GET | `/retrieve-password/{customer_idnumber}` | CustomerLoginController@RetrievePassword |
| GET | `/accept-retrieve-password/{customer_idnumber}/{hash}` | CustomerLoginController@AcceptRetrievePassword |
| GET | `/accept-reject-document/{company_idnumber}/{customer_idnumber}/{prefix}/{docnumber}/{issuedate}` | AcceptRejectDocumentController@ShowViewAcceptRejectDocument |
| GET | `/listings` | ListingController@index |
| GET | `/portal` | ListingController@index |
| GET | `/` | HomeController@index |
| GET | `/home` | HomeController@index |
| GET | `/tools` | HomeController@tools |
| GET | `/company/{company}` | HomeController@company |
| GET | `/company/{company}/document/{cufe}` | HomeController@getXml |
| GET | `/company/{company}/events` | HomeController@events |
| GET | `/documents` | HomeController@listDocuments |
| GET | `/taxes` | HomeController@listTaxes |
| GET | `/listconfigurations` | HomeController@listConfigurations |
| PUT | `/companies/{company}` | HomeController@update |
| GET | `/companies/{company}/configuration/email` | CompanyUserController@emailIndex |
| POST | `/companies/{company}/configuration/email` | CompanyUserController@emailStore |
| GET | `/companies/{company}/configuration/resolutions` | ResolutionController@index |
| POST | `/companies/{company}/configuration/resolutions` | ResolutionController@store |
| PUT | `/companies/{company}/configuration/resolutions/{resolutionId}` | ResolutionController@update |
| PATCH | `/companies/{company}/configuration/resolutions/{resolutionId}` | ResolutionController@updateEnvironment |
| GET | `/companies/{company}/production` | ProductionController@index |
| POST | `/companies/{company}/production` | ProductionController@process |
| POST | `/company/{company}/production/consult-resolutions/{type}` | ProductionController@consultarResoluciones |
| GET | `/companies/{company}/configuration/resolutions/create` | ResolutionController@create |
| GET | `/companies/{company}/production/invoice` | ProductionController@productionInvoice |
| GET | `/companies/{company}/production/support` | ProductionController@productionSupport |
| GET | `/companies/{company}/production/event` | ProductionController@productionEvent |
| PUT | `/companies/{company}/production/environment/{type}` | ProductionController@updateEnvironment |
| PUT | `/companies/{company}/production/software/{type?}` | ProductionController@storeSoftware |
| GET | `/companies/{company}/production/tabs/{type?}` | ProductionController@documentsTabs |
| GET | `/configuration` | ConfigurationController@index |
| GET | `/configuration_admin` | ConfigurationController@configuration_admin |
| POST | `/configuration` | ConfigurationController@store |
| GET | `/configuration/tables` | ConfigurationController@tables |
| POST | `/configuration/extract-rut` | ConfigurationController@extractRut |
| GET | `/configuration/records` | ConfigurationController@records |
| GET | `/tax` | TaxController@index |
| GET | `/tax/records` | TaxController@records |
| GET | `/documents` | DocumentController@index |
| GET | `/documents/records` | DocumentController@records |
| GET | `/documents/downloadxml/{xml}` | DocumentController@downloadxml |
| GET | `/documents/downloadpdf/{pdf}` | DocumentController@downloadpdf |
| POST | `/document/change-state` | DocumentController@changeState |
| GET | `/documentation` | \L5Swagger\Http\Controllers\SwaggerController@api |
| GET | `/logs` | [\Rap2hpoutre\LaravelLogViewer\LogViewerController::class,  |
| GET | `/qr` | QrController@generateQr |
| GET | `/pdf` | ListingController@generatePDF |
| GET | `/listings` | ListingController@index |
| GET | `/invoice/xml/{filename}` | closure |
| GET | `/invoice/pdf/{filename}` | closure |
| GET | `/laravel-send-email` | EmailController@sendEMail |
