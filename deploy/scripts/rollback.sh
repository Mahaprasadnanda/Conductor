#!/usr/bin/env bash
set -Eeuo pipefail
STATE_FILE="/opt/conductor/active-color"
NGINX_CONF="/etc/nginx/conf.d/conductor-upstream.conf"
TMP_CONF="/etc/nginx/conf.d/conductor-upstream.conf.tmp"
ACTIVE="$(cat "$STATE_FILE")"
if [[ "$ACTIVE" == blue ]]; then PREVIOUS=green; else PREVIOUS=blue; fi
if ! /usr/local/sbin/conductor-health-check "$PREVIOUS"; then
  echo "Previous slot $PREVIOUS is unhealthy; refusing unsafe rollback." >&2
  exit 1
fi
if [[ "$PREVIOUS" == blue ]]; then PORT=3100; else PORT=3200; fi
cat > "$TMP_CONF" <<EOF
upstream conductor_frontend {
    server 127.0.0.1:$PORT;
}
EOF
mv "$TMP_CONF" "$NGINX_CONF"
nginx -t
systemctl reload nginx
echo "$PREVIOUS" > "$STATE_FILE"
echo "Rolled traffic back to $PREVIOUS"
