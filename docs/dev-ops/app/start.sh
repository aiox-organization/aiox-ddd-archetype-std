#!/bin/sh
set -eu
cd "$(dirname "$0")"

docker compose -p aiox-ddd-archetype-std-app --env-file ../environment/.env \
    -f docker-compose-1.0.yml up -d --wait --wait-timeout 180
echo "应用容器已就绪。查看日志可执行 docker logs -f aiox-ddd-archetype-std"
