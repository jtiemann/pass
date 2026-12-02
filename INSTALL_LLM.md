# Pass installation contract for an LLM or automation agent

Goal: install one original Pass family vault using the checked-in Docker scripts. Follow [INSTALL.md](INSTALL.md) for the human workflow. Do not apply instructions for the separate Cloudflare rewrite.

## Inputs and defaults

- Required: a checkout of this repository, permission to run Docker, a running Linux-container Docker daemon, and Compose 2.24.4+.
- Default mode: **local-only**, app `http://localhost:4000`, Mailpit `http://localhost:8025`.
- Public mode additionally requires an owner-confirmed account, a user-supplied domain/DNS plan, a verified sender, and an existing Resend API key supplied privately. Never invent these or change DNS on another app.
- If a Pass installation already exists, preserve its `.env`, Compose project name, database volume, and key. Do not start a new vault by changing these values.

## Deterministic procedure

1. Read this file and `INSTALL.md`. Check `docker version` and `docker compose version`. If Docker is missing, provide its official installation instructions; do not silently install software or accept terms for the user.
2. Use a private writable checkout. Check whether `.env` exists **without reading its contents into model context**.
3. Run `sh scripts/install.sh` on Linux/macOS, or `./scripts/install.ps1` in PowerShell. No administrator privileges should be needed beyond the machine's Docker access.
4. For port conflicts, run configure-only, change only `PASS_HTTP_PORT`, `PASS_MAILBOX_PORT`, and matching local `PASS_PUBLIC_URL`, then retry. Never regenerate keys.
5. Require a zero script exit status. Run the matching doctor script and `docker compose ps`. Success means the app is healthy and `/health` confirms the database is available.
6. Give the user the app and local mailbox URLs. The user must register/confirm the owner, set their own password, enroll their own passkey, and retain recovery codes. Do not create real credentials or use their email links yourself.
7. Explain that Mailpit catches messages locally; it is not real email delivery. For a remote family, follow the explicit HTTPS/provider steps in `INSTALL.md` after local owner bootstrap. `--https` / `-Https` checks the owner before opening public ports. The image also rejects public startup without one.
8. For public mode, ask the user to enter the provider key directly in `.env` or their secret-management workflow. Do not request it in chat. Verify HTTPS, actual mail delivery, and the user's passkey ceremony before reporting public use as complete.
9. Run the backup script and explain that `.env` must be escrowed separately. A database dump alone cannot decrypt credentials/documents. Recommend the documented isolated restore rehearsal.

## Safety and idempotence

- Install scripts generate cryptographically random secrets once. Existing `.env` is never overwritten, even if an install failed. Creation is exclusive and key values are not printed.
- Only Compose services for this installation may be started/stopped. Never use global Docker prune, delete unrelated containers/volumes, or run `docker compose down --volumes` against a user's vault.
- Do not run `mix ecto.reset`, regenerate `PASS_CLOAK_KEY`, clear accounts, or bypass MFA to repair an installation.
- Do not inspect or output `.env`, resolved Compose configuration, container environment values, login tokens, mail bodies, passwords, recovery codes, or decrypted financial records. Use `docker compose config --quiet` instead of `docker compose config`.
- Do not expose PostgreSQL or Mailpit publicly. Keep app HTTP loopback-only unless an explicitly configured HTTPS reverse proxy protects it.
- Never claim a successful install from files or a successful image build alone. Observe readiness and clearly distinguish automated checks from the owner's pending sign-in/MFA steps.
- Testing is optional on an end-user machine. Maintainers may use `compose.test.yml` and `scripts/smoke.sh`; these use isolated, disposable fixtures. Never point them at an existing vault.

## Completion report

Report: source revision, local/public mode, app URL, service health, whether email/passkeys were actually verified, backup location (not contents), and any remaining user steps. Do not include secrets or full logs. Failure messages should state the failing step and a safe next action without resetting data.
