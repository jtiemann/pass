#!/bin/sh
# POSIX shell; only Docker with Compose is required on the host.
set -eu
umask 077
pass_root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
cd "$pass_root"
mode=start
case "${1:-}" in
  '') ;;
  --configure-only) mode=configure ;;
  --https) mode=https ;;
  --help) echo 'Usage: sh scripts/install.sh [--configure-only | --https]'; exit 0 ;;
  *) echo 'Unknown option. Use --help.' >&2; exit 2 ;;
esac
[ "$#" -le 1 ] || { echo 'Use only one option.' >&2; exit 2; }
command -v docker >/dev/null 2>&1 || { echo 'Install Docker Engine/Desktop and Docker Compose first.' >&2; exit 1; }
docker compose version >/dev/null
docker info >/dev/null

if [ ! -e .env ]; then
  # Capture, never display secrets. This container has no network or host mounts.
  pass_values=$(docker run --rm --network none elixir:1.18.3-otp-27-slim elixir -e \
    'for n <- [32, 64, 32, 4], do: IO.puts(Base.encode16(:crypto.strong_rand_bytes(n), case: :lower))')
  pass_db=$(printf '%s\n' "$pass_values" | sed -n '1p')
  pass_secret=$(printf '%s\n' "$pass_values" | sed -n '2p')
  pass_key_hex=$(printf '%s\n' "$pass_values" | sed -n '3p')
  pass_project=$(printf '%s\n' "$pass_values" | sed -n '4p')
  # Compose receives the exact 32-byte key as base64; no host crypto utilities needed.
  pass_key=$(docker run --rm --network none -e PASS_INSTALL_KEY_HEX="$pass_key_hex" elixir:1.18.3-otp-27-slim \
    elixir -e 'IO.puts(Base.encode64(Base.decode16!(System.fetch_env!("PASS_INSTALL_KEY_HEX"), case: :lower)))')
  [ "${#pass_db}" -eq 64 ] && [ "${#pass_secret}" -eq 128 ] && [ "${#pass_key}" -eq 44 ] && [ "${#pass_project}" -eq 8 ] || { echo 'Secret generation failed; no configuration written.' >&2; exit 1; }
  # Noclobber makes concurrent installers fail instead of replacing existing keys.
  (set -C; cat > .env <<EOF
COMPOSE_PROJECT_NAME=pass-$pass_project
PASS_DB_PASSWORD=$pass_db
SECRET_KEY_BASE=$pass_secret
PASS_CLOAK_KEY=$pass_key
PASS_PUBLIC_URL=http://localhost:4000
PHX_HOST=localhost
PASS_HTTP_PORT=4000
PASS_MAILBOX_PORT=8025
PASS_MAILER=mailpit
PASS_MAIL_FROM=pass@localhost.test
RESEND_API_KEY=
EOF
  )
  unset pass_values pass_db pass_secret pass_key_hex pass_key pass_project
  echo 'Created private .env. Back it up separately; it contains the only vault encryption key.'
else
  echo 'Keeping existing .env and encryption keys.'
fi
docker compose config --quiet
[ "$mode" != configure ] || exit 0

if [ "$mode" = https ]; then
  # Validate the selected production config and owner before opening public ports.
  docker compose build app
  docker compose up -d --wait db
  docker compose run --rm --no-deps app check-owner
  docker compose --profile https up -d --build --wait --wait-timeout 180
  echo 'HTTPS services started. Verify certificate, email, passkeys and backups using INSTALL.md.'
else
  docker compose up -d --build --wait --wait-timeout 180
  echo 'Pass is ready. Open PASS_PUBLIC_URL from .env (default http://localhost:4000).'
  echo 'Local confirmation/login emails: http://localhost:8025 (or PASS_MAILBOX_PORT).'
  echo 'The owner must register and confirm their own account. See INSTALL.md.'
fi
