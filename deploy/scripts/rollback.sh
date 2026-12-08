#!/usr/bin/env bash
set -Eeuo pipefail
APP_DIR=/opt/conductor
STATE_FILE="$APP_DIR/active-color"
NGINX_CONF=/etc/nginx/conf.d/conductor-upstream.conf
ACTIVE="$(cat "$STATE_FILE")"
if [[ "$ACTIVE" == blue ]]; then PREVIOUS=green; PORT=3200; else PREVIOUS=blue; PORT=3100; fi
curl --fail --silent "http://127.0.0.1:$PORT/" >/dev/null || { echo "Previous slot $PREVIOUS is unhealthy; refusing rollback." >&2; exit 1; }
cat > "$NGINX_CONF" <<EOF
upstream conductor_frontend {
    server 127.0.0.1:$PORT;
}
EOF
nginx -t
systemctl reload nginx
echo "$PREVIOUS" > "$STATE_FILE"
echo "Rolled traffic back to $PREVIOUS"
