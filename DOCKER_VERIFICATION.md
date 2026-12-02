# Docker installer verification — version 0.2.0

Verified 2 December 2026 on Windows with Docker Desktop's Linux AMD64 engine and Compose 5.5.1. No existing Cloudflare deployment or production financial records were modified.

- Built the self-contained production release using Elixir 1.18.3 / OTP 27 and Debian Bookworm. The runtime runs as UID 10001, with a read-only root filesystem, a temporary writable `/tmp`, and no added Linux capabilities.
- Ran the complete `mix precommit` workflow in the Docker test target: **261 tests, zero failures**. This includes first-owner/invite-only authentication, passkeys, roles, encrypted records, the new deployment configuration validation, and readiness endpoint.
- Ran `mix hex.audit --check-unused-ignores`: no unacknowledged findings. Two precise advisory IDs affecting unused Cloak features are documented in `SECURITY_DEPENDENCIES.md`; this is not a blanket clean-package claim.
- Ran the full Windows installer against an empty, isolated local installation. A pre-existing host service occupied port 4000; the documented configure-only workflow moved only this test installation to app port 14100 and inbox port 14125. App, database and Mailpit became healthy. Windows doctor and binary-safe backup scripts succeeded.
- Tested fresh POSIX configuration generation and repeated POSIX/Windows configure-only runs. Existing configuration hashes remained unchanged. Script syntax checks passed.
- Ran `scripts/smoke.sh` in a unique disposable Compose project using only fixed synthetic keys and records. Verified migrations, readiness, local email delivery, raw stored ciphertext, credential/document decryption, owner-bootstrap refusal before confirmation, permitted public preflight after confirmation, persistence after restart, and decryption from a separately restored scratch database. Test resources were cleaned up.
- Opened the locally installed production app in a browser. Landing and first-owner registration pages rendered successfully, with no browser console errors. No real owner account, password, passkey or recovery code was created by automation.
- Validated the optional Caddy HTTPS configuration with its pinned container image. This checks configuration, not actual public certificate issuance.

Not verified: a real public DNS/certificate issuance, live Resend delivery with a user's key, a real user-owned passkey ceremony, native macOS execution, or ARM64 builds. These require the target environment and are explicitly part of the end-user checklist in `INSTALL.md`.

The downloadable source archive is generated with `git archive` from the committed version. It contains source, lockfiles, scripts and guides, excluding `.env`, databases, generated keys, mail, dependency caches, local logs, and Git metadata. Docker builds the runtime locally; no public Pass image is published by this change.
