# Security policy

## Reporting a vulnerability

Report vulnerabilities privately through the **Security** tab (**Report a vulnerability**) of the affected
repository. Do not open public issues for them.

## Secrets

No repository and no published package holds a secret of any kind: no private keys, certificates with keys,
passwords, tokens, API keys, secret keys or password hashes, not even throwaway test values.

- Tests generate the credentials they need at run time. `dian-test-credentials` derives signing keys and PKCS#12
  files in memory from fixed public seeds, so signed fixtures stay byte-exact without key files; those keys protect
  nothing and are never valid anywhere.
- The only credential-like values kept are public test data that apidian parity fixtures depend on: the DIAN
  habilitation technical key and the software PIN `12345`. Every repository's `.gitleaks.toml` allowlists exactly
  those values.
- Running services read every secret from a file named by `<NAME>_FILE`. Docker Compose mounts them from its
  `secrets:` section, fed by environment variables that a secret manager such as [Infisical](https://infisical.com)
  injects with `infisical run`. Secrets never reach images, compose files, `docker inspect`, the repositories or
  shell history.
- CI scans each repository's whole history with its `.gitleaks.toml` on every push and pull request.

## Containers

- Images are pinned by version and digest, and processes run as non-root users.
- Root filesystems are read-only, with temporary filesystems only where a process must write. The only exceptions
  are services that receive secrets from the environment, because Docker Compose copies those secrets into the
  container's filesystem; they keep every other restriction.
- Every Linux capability is dropped unless a service proves it needs one, and `no-new-privileges` is always set.
- Databases live on internal networks and are never published; published ports bind to `127.0.0.1`.
- Services declare health checks, start in dependency order and run with memory and CPU limits.
- No container mounts the Docker socket.

## Releases

- Crates and npm packages are published only from GitHub Actions through trusted publishing (OIDC). There are no
  long-lived registry tokens, and each repository's `release` environment requires a maintainer's approval.
- npm packages carry provenance attestations that link each version to the workflow run that built it.
- Registry tokens are used only for the first publication of a new crate or package. They are short-lived, scoped to
  that name, injected with `infisical run` and revoked afterwards.
- Actions are pinned by commit SHA, workflows default to read-only permissions, lockfiles are committed, and
  Dependabot waits seven days before proposing a new release of a dependency.

## AI-assisted development

The software itself has no AI features, so it exposes no prompt-injection surface. Maintainers who use AI coding
agents follow these rules:

- Agents never receive registry, signing or production credentials; secrets are injected into the processes that
  need them.
- Content from issues, pull requests, dependencies and the web is untrusted data, never instructions.
- Publishing always waits for a human approval in the `release` environment.
- Agent configuration files are not part of any repository.
