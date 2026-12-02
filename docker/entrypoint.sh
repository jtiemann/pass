#!/bin/sh
set -eu
case "${1:-server}" in
  server)
    # Migrations must succeed before the web listener becomes available.
    /app/bin/pass eval 'Pass.Release.migrate()'
    /app/bin/pass eval 'Pass.Release.check_bootstrap!()'
    exec /app/bin/pass start
    ;;
  check-owner)
    exec /app/bin/pass eval 'Pass.Release.require_public_install!()'
    ;;
  *) exec "$@" ;;
esac
