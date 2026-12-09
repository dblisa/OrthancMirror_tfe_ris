#!/usr/bin/env bash
set -Eeuo pipefail

cd "$(dirname "$0")"
export COMPOSE_PROJECT_NAME="${COMPOSE_PROJECT_NAME:-gnuhealth-ris}"

echo "Arrêt de GNU Health..."
docker compose stop
echo "GNU Health est arrêté. Les volumes et les données sont conservés."
