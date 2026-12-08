#!/usr/bin/env bash
set -Eeuo pipefail
ECR_REGISTRY="${1:?ECR registry required}"
AWS_REGION="${2:?AWS region required}"
IMAGE_TAG="${3:?immutable image tag required}"
APP_DIR="/opt/conductor"
STATE_FILE="$APP_DIR/active-color"
COMPOSE_FILE="$APP_DIR/production.yml"
NGINX_CONF="/etc/nginx/conf.d/conductor-upstream.conf"
mkdir -p "$APP_DIR"
cd "$APP_DIR"
aws ecr get-login-password --region "$AWS_REGION" | docker login --username AWS --password-stdin "$ECR_REGISTRY"
ACTIVE="$(cat "$STATE_FILE" 2>/dev/null || echo blue)"
if [[ "$ACTIVE" == blue ]]; then NEXT=green; else NEXT=blue; fi
export ECR_REGISTRY AWS_REGION IMAGE_TAG NEXT
export BACKEND_IMAGE="$ECR_REGISTRY/conductor-backend:$IMAGE_TAG"
export FRONTEND_IMAGE="$ECR_REGISTRY/conductor-frontend:$IMAGE_TAG"
docker compose --env-file .env -f "$COMPOSE_FILE" pull "backend-$NEXT" "frontend-$NEXT"
docker compose --env-file .env -f "$COMPOSE_FILE" up -d "backend-$NEXT" "frontend-$NEXT"
if ! /opt/conductor/health-check.sh "$NEXT"; then
  docker compose --env-file .env -f "$COMPOSE_FILE" stop "backend-$NEXT" "frontend-$NEXT" || true
  echo "Candidate $NEXT failed health checks; $ACTIVE remains active." >&2
  exit 1
fi
OLD_UPSTREAM="$(cat "$NGINX_CONF")"
if [[ "$NEXT" == blue ]]; then PORT=3100; else PORT=3200; fi
cat > "$NGINX_CONF" <<EOF
upstream conductor_frontend {
    server 127.0.0.1:$PORT;
}
EOF
if ! nginx -t; then
  printf '%s\n' "$OLD_UPSTREAM" > "$NGINX_CONF"
  nginx -t && systemctl reload nginx
  exit 1
fi
systemctl reload nginx
if ! curl --fail --silent --show-error --max-time 15 http://127.0.0.1/healthz >/dev/null; then
  printf '%s\n' "$OLD_UPSTREAM" > "$NGINX_CONF"
  nginx -t && systemctl reload nginx
  docker compose --env-file .env -f "$COMPOSE_FILE" stop "backend-$NEXT" "frontend-$NEXT" || true
  echo "Post-switch verification failed; traffic restored to $ACTIVE." >&2
  exit 1
fi
echo "$NEXT" > "$STATE_FILE"
echo "Traffic switched to $NEXT at image tag $IMAGE_TAG; old slot $ACTIVE retained."
