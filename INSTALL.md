# Install Pass with Docker

This installs the original Phoenix/PostgreSQL Pass as **one private family vault per installation**. It does not use or change the Cloudflare edition. Separate installations have separate databases and keys; members within one installation share its vault.

For an AI-assisted installation, give the agent [INSTALL_LLM.md](INSTALL_LLM.md). Both guides use the same checked-in scripts.

## 1. Prerequisites

- Docker Desktop using Linux containers on Windows/macOS, or Docker Engine on Linux.
- Docker Compose **2.24.4 or newer** (`docker compose version`). Start Docker before installing.
- This source version, either extracted from its installer ZIP or cloned with Git and repository access. No host Elixir, Erlang, Node, or PostgreSQL installation is needed.
- Ports 4000 and 8025 available locally. First build downloads dependencies and takes several minutes; allow several GB of disk space.

The Docker image is built from this checkout and its lockfiles. No prebuilt Pass image or registry account is required. Linux AMD64 is the locally verified architecture; other architectures require their own build verification.

## 2. Install locally

Clone this repository and enter it. Then run one command:

**Linux / macOS / a POSIX shell**

```sh
sh scripts/install.sh
```

**Windows PowerShell**

```powershell
./scripts/install.ps1
```

The script generates `.env`, builds the production release, starts PostgreSQL and a local Mailpit inbox, applies database migrations, and waits for app readiness. It binds the app and inbox to **127.0.0.1 only**; PostgreSQL has no published host port. No sample assets, users, passwords or passkeys are created.

The generated `.env` contains a random database password, cookie-signing secret, **vault encryption key**, and unique Compose project name. It is ignored by Git and excluded from image builds. Re-running the installer preserves the file and existing database. Never delete or regenerate `.env` to fix an existing installation. Keep a separate secure backup of it.

For different local ports, first run `sh scripts/install.sh --configure-only` or `./scripts/install.ps1 -ConfigureOnly`. Edit `.env` privately:

```dotenv
PASS_PUBLIC_URL=http://localhost:4100
PHX_HOST=localhost
PASS_HTTP_PORT=4100
PASS_MAILBOX_PORT=8125
```

Then run the normal installer. These are configuration examples, not shell commands. Changing Compose project names points to different volumes; preserve the generated name for an existing vault.

## 3. Create your owner account

1. Open **http://localhost:4000** (or the configured local port). Use `localhost`, not a LAN address.
2. Click **Sign up** and register your own email. The first registrant becomes owner; subsequent registration closes.
3. Open **http://localhost:8025** to view the local confirmation email and follow its link. Mailpit catches email locally; it does not deliver messages to real inboxes. Its messages are temporary and can disappear on restart; request another login email if needed.
4. Set a password under **Settings**. Enroll your own passkey and generate recovery codes. If you plan to use a real domain, first complete section 4 and enroll the passkey on that final domain instead. Passkeys are tied to the hostname.
5. Invite family members through **Members**. In local mode their emails appear in this machine's private Mailpit inbox. For remote family access, configure HTTPS and real email below.

The installer never enrolls a security device or reads your password/recovery codes. A local mailbox can sign users in, so keep its port private. One installation remains a shared family vault; it is not a public independent-account service.

## 4. Optional: use your own HTTPS domain

**Create and confirm the first owner locally before opening public access.** The Docker entrypoint refuses public startup without a confirmed owner, including when Compose is run directly. If installing on a remote server, use an SSH tunnel to its loopback app and inbox ports for this bootstrap.

1. Choose a domain you control and point its DNS to this server. Ensure inbound ports 80/443 are available. Do not repoint an existing production site without its own migration plan.
2. Configure a verified sender and API key with Resend. The included Swoosh adapter uses the existing Req client; no new application dependency is required. Other providers can be added separately.
3. Edit only the following non-key settings in `.env`, and privately enter the API key:

```dotenv
PASS_PUBLIC_URL=https://vault.example.com
PHX_HOST=vault.example.com
PASS_MAILER=resend
PASS_MAIL_FROM=pass@your-verified-domain.example
RESEND_API_KEY=your-provider-key
```

4. Run `sh scripts/install.sh --https` or `./scripts/install.ps1 -Https`.
5. Caddy obtains/renews certificates and proxies HTTP/WebSocket requests to Pass. Verify the HTTPS URL, send yourself a login email, sign in, and enroll a passkey on this final domain. Generate and securely retain recovery codes.

The local app port remains loopback-only, and the Mailpit inbox remains local and unused for real delivery. Database and Caddy certificate state live in named volumes. For an existing reverse proxy, omit the Caddy profile and point that proxy to the loopback app port; preserve Host and WebSocket forwarding and set `X-Forwarded-Proto: https`.

Production requires HTTPS, a valid key, real email configuration, and an exact WebAuthn origin. Invalid settings fail closed. Changing a hostname can invalidate existing passkeys; plan the switch while you can still log in, rather than changing the encryption key or resetting accounts.

## 5. Verify and operate

```sh
docker compose ps
sh scripts/doctor.sh
docker compose logs --tail 50 app
docker compose stop
docker compose start
```

PowerShell: use `./scripts/doctor.ps1`. The doctor checks Compose and database-backed HTTP readiness without printing secrets. `GET /health` returns only `{"status":"ok"}` or an unavailable status. Health is not proof of working email or passkeys: complete the browser checks too.

`docker compose down` stops and removes services while preserving named volumes. **Do not add `--volumes` for a real installation**: that deletes its database. Stop/start and image rebuilds retain the vault as long as its project name, volume, and encryption key stay the same.

Docker administrators can inspect container environment values, and machine administrators can read `.env`. This is server-side encryption, not end-to-end encryption. Windows setup restricts `.env` to the current user; POSIX setup uses owner-only file permissions. Keep configuration out of shared/synced folders and diagnostic uploads.

## 6. Back up and restore

Run `sh scripts/backup.sh` or `./scripts/backup.ps1`. It saves a binary-safe PostgreSQL custom-format dump under ignored `backups/<timestamp>/database.dump`, including **encrypted document bytes**, credentials, users, passkeys, and audit history. Copy it to secure storage off this machine. Back up `.env` separately, especially `PASS_CLOAK_KEY`. Treat both as sensitive; never attach them to a support request.

Test a restore into a **new, explicitly named project**, never over the running vault:

1. Make a separate checkout with the same application version. Privately restore the backed-up `.env`; keep the same encryption key.
2. Use a fresh project name such as `pass-restore-check`, and different loopback app/mail ports. Set `PASS_PUBLIC_URL` to the local test URL, `PHX_HOST=localhost`, and `PASS_MAILER=mailpit`. Do not use the real public domain or send real provider email in the rehearsal.
3. Start only its database: `docker compose -p pass-restore-check up -d --wait db`.
4. Copy the dump into that container: `docker compose -p pass-restore-check cp /absolute/path/database.dump db:/tmp/restore.dump`.
5. Restore into its empty database: `docker compose -p pass-restore-check exec -T db pg_restore -U pass -d pass_prod --no-owner /tmp/restore.dump`.
6. Start the new project: `docker compose -p pass-restore-check up -d --build --wait`.
7. Sign in, reveal a credential, and download a document. This proves that database and encryption key match. Remove the scratch installation only after verifying its project identity; preserve the real vault and backup.

For upgrades, back up first, update the source checkout to the intended reviewed version, and rerun the installer. Migrations run before the listener starts; failed migrations prevent startup. Rolling an image back does not reverse database migrations. Read [BACKUP.md](BACKUP.md) for recovery principles and plaintext export limitations.

## Troubleshooting

| Symptom | Action |
| --- | --- |
| Docker daemon unavailable | Start Docker Desktop/Engine; use Linux containers. |
| Port already allocated | Use configure-only and change local app/inbox ports as described above. |
| Build cannot download Hex/npm/GitHub packages | Check network/proxy and retry. Do not disable TLS verification. |
| Cannot write `.env` | Choose a writable private folder. Do not replace an existing key file. |
| App unhealthy | Check the last app logs for migration/configuration errors. Keep keys, volumes and project name. |
| Confirmation email absent | Local mode: check the private Mailpit inbox. Public mode: verify the Resend key and sender domain. |
| HTTPS mode refused | Confirm the owner locally, then configure the public URL, matching host, and real email provider. |
| Passkey fails | Use the configured exact origin; HTTP works only on localhost. A previous hostname's passkey may not work on a new one. |

Do not post `.env`, `docker compose config` output, container environment dumps, login-link URLs, database dumps, or recovery codes into chat. `docker compose config --quiet`, the doctor, and redacted error messages are sufficient for initial diagnosis.

## Maintainer verification

```sh
docker compose -p pass-installer-unit -f compose.test.yml up --build --abort-on-container-exit --exit-code-from test
sh scripts/smoke.sh
```

The first command runs `mix precommit` against a disposable PostgreSQL service. The smoke script uses only `.env.example`, a unique test project, fixed synthetic keys/data, and loopback ports 14200/14225. It checks release migration/readiness, email delivery, credential/document encryption, persistence after restart, and a scratch database restore, then removes only its own test services/volumes. It does not read the installation's `.env`. The same checks run in GitHub CI.
