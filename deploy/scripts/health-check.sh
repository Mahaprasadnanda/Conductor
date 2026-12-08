#!/usr/bin/env bash
set -Eeuo pipefail
COLOR="${1:?blue or green required}"
case "$COLOR" in blue) BACKEND_PORT=8100; FRONTEND_PORT=3100 ;; green) BACKEND_PORT=8200; FRONTEND_PORT=3200 ;; *) exit 2 ;; esac
for attempt in $(seq 1 30); do
  if curl --fail --silent "http://127.0.0.1:$BACKEND_PORT/health" >/dev/null && curl --fail --silent "http://127.0.0.1:$FRONTEND_PORT/" >/dev/null; then exit 0; fi
  sleep 5
done
echo "Health check timed out for $COLOR" >&2
exit 1
