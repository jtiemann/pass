#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
[ -f .env ] || { echo 'No .env. Run sh scripts/install.sh first.' >&2; exit 1; }
docker compose config --quiet
docker compose ps
docker compose exec -T app sh -c 'curl --fail --silent --output /dev/null http://127.0.0.1:4000/health'
echo 'Pass and PostgreSQL are ready. No secrets printed. Check INSTALL.md for the browser/MFA checklist.'
