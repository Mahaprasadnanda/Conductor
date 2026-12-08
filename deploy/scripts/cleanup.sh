#!/usr/bin/env bash
set -Eeuo pipefail
ACTIVE="$(cat /opt/conductor/active-color)"
if [[ "$ACTIVE" == blue ]]; then OLD=green; else OLD=blue; fi
docker image prune -f
echo "Active slot: $ACTIVE. Inactive slot $OLD retained for rollback."
