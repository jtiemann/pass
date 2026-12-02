#!/bin/sh
set -eu
umask 077
cd "$(dirname "$0")/.."
[ -f .env ] || { echo 'No installation configuration.' >&2; exit 1; }
pass_stamp=$(date -u +%Y%m%dT%H%M%SZ)-$$
pass_directory="backups/$pass_stamp"
mkdir -p "$pass_directory"
pass_temporary="/tmp/pass-backup-$pass_stamp.dump"
trap 'docker compose exec -T db rm -f "$pass_temporary" >/dev/null 2>&1 || true' EXIT HUP INT TERM
docker compose exec -T db pg_dump -U pass -d pass_prod -Fc -f "$pass_temporary"
docker compose cp "db:$pass_temporary" "$pass_directory/database.dump"
chmod 600 "$pass_directory/database.dump"
echo "Database backup saved to $pass_directory/database.dump (includes encrypted documents)."
echo 'Back up .env separately to secure storage. Read INSTALL.md before restoring.'
