#!/bin/sh
# Disposable fixture services only; does not read .env or touch an installed vault.
set -eu
cd "$(dirname "$0")/.."
pass_project="pass-installer-smoke-$$"
dc() { docker compose --env-file .env.example -p "$pass_project" -f compose.yml -f docker/compose.smoke.yml "$@"; }
cleanup() {
  pass_status=$?
  if [ "$pass_status" -ne 0 ]; then dc logs --tail 60 app >&2 || true; fi
  dc down --volumes --remove-orphans >/dev/null 2>&1 || true
}
trap cleanup EXIT HUP INT TERM
dc config --quiet
dc up -d --build --wait --wait-timeout 180
dc exec -T app curl --fail --silent --output /dev/null http://127.0.0.1:4000/health
if dc run --rm --no-deps -e PASS_PUBLIC_URL=https://vault.example.test -e PHX_HOST=vault.example.test -e PASS_MAILER=resend -e RESEND_API_KEY=synthetic-test-key app check-owner >/dev/null 2>&1; then
  echo 'Public startup must refuse an unclaimed vault.' >&2; exit 1
fi
dc exec -T app sh -c 'cat > /tmp/pass-installer-smoke.exs' < docker/smoke.exs
dc exec -T app /app/bin/pass rpc 'Code.require_file("/tmp/pass-installer-smoke.exs"); Pass.InstallerSmoke.seed()'
dc exec -T app curl --fail --silent http://mailpit:8025/api/v1/messages | grep -Eq '"total"[[:space:]]*:[[:space:]]*1[,}]'
dc exec -T app /app/bin/pass eval 'Pass.Release.require_owner!()'
dc run --rm --no-deps -e PASS_PUBLIC_URL=https://vault.example.test -e PHX_HOST=vault.example.test -e PASS_MAILER=resend -e RESEND_API_KEY=synthetic-test-key app check-owner
dc exec -T db pg_dump -U pass -d pass_prod -Fc -f /tmp/pass-installer-smoke.dump
dc restart app
dc up -d --wait --wait-timeout 180
dc exec -T app sh -c 'cat > /tmp/pass-installer-smoke.exs' < docker/smoke.exs
dc exec -T app /app/bin/pass rpc 'Code.require_file("/tmp/pass-installer-smoke.exs"); Pass.InstallerSmoke.verify()'
# Restore into a separate scratch database, never overwriting the running vault.
dc exec -T db createdb -U pass pass_restore_smoke
dc exec -T db pg_restore -U pass -d pass_restore_smoke --no-owner /tmp/pass-installer-smoke.dump
dc exec -T db psql -U pass -d pass_restore_smoke -Atc "SELECT count(*) FROM documents" | { read -r count; [ "$count" = 1 ]; }
dc run --rm --no-deps -T -e PHX_SERVER=false -e DATABASE_URL=ecto://pass:synthetic-smoke-password@db/pass_restore_smoke app /app/bin/pass eval 'Application.ensure_all_started(:pass); Code.eval_string(IO.read(:stdio, :eof)); Pass.InstallerSmoke.verify()' < docker/smoke.exs
echo 'Docker smoke passed: migration, readiness, email delivery, encryption, persistent restart and database restore.'
