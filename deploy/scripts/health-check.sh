#!/usr/bin/env bash
set -Eeuo pipefail
if [ "$#" -ne 1 ]; then echo "Usage: health-check.sh blue|green" >&2; exit 2; fi
COLOR="$1"
case "$COLOR" in
  blue) BACKEND_PORT=8100; FRONTEND_PORT=3100 ;;
  green) BACKEND_PORT=8200; FRONTEND_PORT=3200 ;;
  *) echo "Usage: health-check.sh blue|green" >&2; exit 2 ;;
esac
for attempt in $(seq 1 30); do
  if curl --fail --silent "http://127.0.0.1:$BACKEND_PORT/api/v1/health" \
       | grep -Eq '"status"[[:space:]]*:[[:space:]]*"ok"' \
     && curl --fail --silent "http://127.0.0.1:$FRONTEND_PORT/" >/dev/null; then
    exit 0
  fi
  sleep 5
done
echo "Backend (including PostgreSQL/Redis) or frontend health check failed for $COLOR" >&2
exit 1
