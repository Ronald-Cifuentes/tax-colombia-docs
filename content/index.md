# Tax Colombia

Colombian DIAN electronic invoicing in Rust: a 1:1 port of [apidian](https://github.com/facturalatam/apidian)
(Facturalatam, MIT) split into independent repositories that any system can reuse: a Rust engine on crates.io, the
same engine compiled to WebAssembly on npm, a self-hostable HTTP API compatible with apidian's API and database, a
React administration UI and a free Odoo addon.

## What it covers

- Direct DIAN connection through its SOAP web services (habilitación and producción), with WS-Security.
- UBL 2.1 XML, XAdES-EPES signatures, CUFE, CUDE, CUDS and CUNE, QR codes and AttachedDocument.
- Sales invoices (national, export, contingency 03 and 04, AIU, mandates, transport), credit and debit notes.
- Support documents and their adjustment notes.
- Electronic equivalent documents: POS tickets and every other type of the DIAN annex, with their adjustment notes.
- Electronic payroll and payroll adjustments (replace and delete).
- RADIAN events 030–051, including the circulation of the invoice as a título valor.
- Health sector invoices (Resolución 0948 de 2026) and RIPS.
- PDF graphic representations reproducing apidian's templates, and email delivery.
- Multi-company management, webhooks, extraction of purchase documents received in DIAN, self-hosting.

## Repositories

Every repository runs with `docker compose up` and runs all its quality gates with `docker compose run --rm test`,
without the others. Its README explains configuration and secrets.

| Repository | Use it to |
|---|---|
| [tax-colombia-packages](https://github.com/Ronald-Cifuentes/tax-colombia-packages) | Add the engine to any system: `cargo add dian` (Rust) or `npm install dian-engine` (Node.js, Deno, Bun, browsers and Workers); install the Odoo 20 addons |
| [tax-colombia-db](https://github.com/Ronald-Cifuentes/tax-colombia-db) | Create the apidian-compatible MariaDB schema (`dian-db`) |
| [tax-colombia-backend](https://github.com/Ronald-Cifuentes/tax-colombia-backend) | Self-host the apidian-compatible HTTP API (`dian-server`) |
| [tax-colombia-frontend](https://github.com/Ronald-Cifuentes/tax-colombia-frontend) | Administer companies, documents, resolutions and portals |
| [tax-colombia-docs](https://github.com/Ronald-Cifuentes/tax-colombia-docs) | Read this documentation |

## Full stack

Start the API from the backend repository, then the administration UI from the frontend repository with its
`API_ORIGIN` pointing at that API. The UI proxies the API through its own origin, so browsers only ever talk to the
UI's address. Both READMEs list the exact commands and the secrets each one needs; secrets always come from a secret
manager such as [Infisical](https://infisical.com), never from files or shell history.

## Further reading

- [Architecture](architecture.md): repository boundaries, conventions and every deliberate difference from apidian.
- [Administration API](admin-api.md): the contract between the UI and the API.
- [apidian analysis](apidian-analysis.md): how the original was analysed and the security problems not reproduced.
- [Security](security.md): secrets, releases, containers and AI-assisted development.
- [Frontend architecture](frontend/SCREAMING_ARCHITECTURE.md): the UI's structure, standards and decisions.

## License

MIT in every repository. The fonts embedded by `dian-pdf` keep their Bitstream Vera license.
