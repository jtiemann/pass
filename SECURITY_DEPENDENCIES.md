# Installer dependency review — 2 December 2026

The Docker installer updates the original lockfile's affected web stack within the existing declared version ranges: Phoenix 1.8.17, LiveView 1.2.15, Bandit 1.15.0, Plug 1.20.4, Plug.Crypto 2.2.1, Phoenix.HTML 4.4.0, Postgrex 0.23.0, Ecto 3.14.3, and Swoosh 1.30.0, with their compatible transitive dependencies.

`mix hex.audit --check-unused-ignores` is part of Docker CI. Two exact advisory IDs are acknowledged in `mix.exs`, rather than disabling whole-package checks:

| Advisory | Why it does not apply to this installation |
| --- | --- |
| CVE-2026-95105 — Cloak AES-CTR has no ciphertext authentication | Pass configures only `Cloak.Ciphers.AES.GCM` in production, development, tests, and key rotation. AES-CTR is never selected. A regression test verifies authenticated encryption rejects a modified ciphertext. |
| CVE-2026-94206 — Cloak PBKDF2 ignores the requested iterations | Pass uses `Cloak.Ecto.Binary` for encrypted secrets/documents and the separate `pbkdf2_elixir` package for passwords/recovery codes. It does not use a Cloak PBKDF2 field. |

These acknowledgements are configuration-specific, not statements that the vulnerable package features are safe. Review/remove them if encryption or password-field configuration changes. Future advisories still fail the audit; `--check-unused-ignores` also flags obsolete acknowledgements. No TLS, origin, password, MFA, or encryption protection is disabled to make the image build.

Base images use published upstream tags and the Elixir dependency lockfile is checked in. Rebuild with updated base images as part of normal maintenance, rerun tests and the audit, and record the image digest when deploying. This change is not a full security audit of the original application.
