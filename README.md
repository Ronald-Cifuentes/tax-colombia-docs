# Tax Colombia documentation

Documentation of [Tax Colombia](content/index.md), the Rust port of apidian for Colombian DIAN electronic invoicing:
architecture, the administration API contract, the analysis of apidian and the security policy.

## Run

```sh
docker compose up -d
```

The site is served by an unprivileged nginx at http://127.0.0.1:8000.

## Test

```sh
docker compose run --rm test
```

The test builds the site with [Zensical](https://zensical.org) in strict mode, offline and read-only, so a broken
internal link, a missing page or an invalid anchor fails the run. CI runs the same command and scans the history for
secrets with `.gitleaks.toml`.

## Write

Pages live in `content/`; `mkdocs.yml` lists them in `nav`. The theme's inline bootstrap scripts change with every
release, so the site's Content-Security-Policy allows inline scripts; everything else is limited to the site itself,
the pages hold no user input and the site sets no cookies.

## License

MIT. See `LICENSE`.
