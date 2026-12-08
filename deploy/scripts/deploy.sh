#!/usr/bin/env bash
set -Eeuo pipefail
if [ "$#" -ne 3 ]; then echo "Usage: deploy.sh ECR_REGISTRY AWS_REGION IMAGE_TAG" >&2; exit 2; fi
ECR_REGISTRY="$1"
AWS_REGION="$2"
IMAGE_TAG="$3"
APP_DIR="/opt/conductor"
STATE_FILE="$APP_DIR/active-color"
COMPOSE_FILE="$APP_DIR/production.yml"
NGINX_CONF="/etc/nginx/conf.d/conductor-upstream.conf"
TMP_CONF="/etc/nginx/conf.d/conductor-upstream.conf.tmp"
cd "$APP_DIR"
export ECR_REGISTRY AWS_REGION IMAGE_TAG
export BACKEND_IMAGE="$ECR_REGISTRY/conductor-backend:$IMAGE_TAG"
export FRONTEND_IMAGE="$ECR_REGISTRY/conductor-frontend:$IMAGE_TAG"
aws ecr get-login-password --region "$AWS_REGION" | docker login --username AWS --password-stdin "$ECR_REGISTRY"

# First deployment starts with blue; later releases target the inactive slot.
ACTIVE="$(cat "$STATE_FILE" 2>/dev/null || echo green)"
if [[ "$ACTIVE" == blue ]]; then NEXT=green; else NEXT=blue; fi
export NEXT

docker compose --env-file .env -f "$COMPOSE_FILE" up -d postgres redis
docker compose --env-file .env -f "$COMPOSE_FILE" pull migrate "backend-$NEXT" "frontend-$NEXT"

# Apply migrations once before the candidate starts. Keep them backward-compatible.
docker compose --env-file .env -f "$COMPOSE_FILE" run --rm migrate
docker compose --env-file .env -f "$COMPOSE_FILE" up -d "backend-$NEXT" "frontend-$NEXT"

if ! /usr/local/sbin/conductor-health-check "$NEXT"; then
  docker compose --env-file .env -f "$COMPOSE_FILE" stop "backend-$NEXT" "frontend-$NEXT" || true
  echo "Candidate $NEXT failed health checks; existing $ACTIVE remains active." >&2
  exit 1
fi

OLD_UPSTREAM="$(cat "$NGINX_CONF")"
if [[ "$NEXT" == blue ]]; then PORT=3100; else PORT=3200; fi
cat > "$TMP_CONF" <<EOF
upstream conductor_frontend {
    server 127.0.0.1:$PORT;
}
EOF
mv "$TMP_CONF" "$NGINX_CONF"

if ! nginx -t; then
  printf '%s\n' "$OLD_UPSTREAM" > "$NGINX_CONF"
  nginx -t && systemctl reload nginx
  docker compose --env-file .env -f "$COMPOSE_FILE" stop "backend-$NEXT" "frontend-$NEXT" || true
  exit 1
fi
systemctl reload nginx

if ! curl --fail --silent --show-error --max-time 15 http://127.0.0.1/healthz | grep -Eq '"status"[[:space:]]*:[[:space:]]*"ok"'; then
  printf '%s\n' "$OLD_UPSTREAM" > "$NGINX_CONF"
  nginx -t && systemctl reload nginx
  docker compose --env-file .env -f "$COMPOSE_FILE" stop "backend-$NEXT" "frontend-$NEXT" || true
  echo "Post-switch smoke test failed; traffic restored to $ACTIVE." >&2
  exit 1
fi

echo "$NEXT" > "$STATE_FILE"
echo "Traffic switched to $NEXT at image tag $IMAGE_TAG; old slot $ACTIVE retained for rollback."
