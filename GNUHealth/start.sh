#!/usr/bin/env bash
set -Eeuo pipefail

cd "$(dirname "$0")"
export COMPOSE_PROJECT_NAME="${COMPOSE_PROJECT_NAME:-gnuhealth-ris}"
export GNUHEALTH_PORT="${GNUHEALTH_PORT:-8001}"

echo "Démarrage de GNU Health..."
docker compose up -d

docker compose exec -T gnuhealth bash -lc '
if [ ! -f /opt/gnuhealth/.gnuhealth-installed ]; then
    echo "GNU Health nest pas encore installé. Lance ./install.sh."
    exit 1
fi
'

# Le CMD du conteneur lance le serveur au démarrage si le marqueur existe.
# Un restart permet aussi de relancer proprement un serveur qui serait arrêté.
docker compose restart gnuhealth

for i in $(seq 1 30); do
    if curl -fsS "http://localhost:${GNUHEALTH_PORT}/" >/dev/null 2>&1; then
        echo "GNU Health est démarré : http://localhost:${GNUHEALTH_PORT}"
        exit 0
    fi
    sleep 2
done

echo "Erreur : le serveur ne répond pas. Derniers logs :"
docker compose logs --tail=80 gnuhealth
exit 1
