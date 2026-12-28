#!/bin/sh
set -eu
cd "$(dirname "$0")"

exec docker compose -p aiox-ddd-archetype-std-app --env-file ../environment/.env \
    -f docker-compose-1.0.yml stop
