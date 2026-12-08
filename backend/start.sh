#!/bin/sh
set -e

if [ -n "$GRAFANA_CLOUD_REMOTE_WRITE_URL" ]; then
    echo "Starting Grafana Alloy..."
    export ALLOY_DISABLE_REPORTING=true
    export GOMEMLIMIT=100MiB
    alloy run /app/config.alloy > /dev/null 2>&1 &
fi

# In production blue/green, Jenkins executes migrations once via the migrate service.
# Keep local development behavior unchanged unless RUN_MIGRATIONS=false is set.
if [ "$RUN_MIGRATIONS:-true" = "true" ]; then
    echo "Running Database Migrations..."
    alembic upgrade head
else
    echo "Skipping automatic migrations (RUN_MIGRATIONS=false)."
fi

echo "Starting Uvicorn..."
exec uvicorn app.main:app --host 0.0.0.0 --port 8000
