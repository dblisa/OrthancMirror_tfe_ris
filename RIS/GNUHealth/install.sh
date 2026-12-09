#!/usr/bin/env bash
set -Eeuo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT_DIR"

export COMPOSE_PROJECT_NAME="${COMPOSE_PROJECT_NAME:-gnuhealth-ris}"
export GNUHEALTH_PORT="${GNUHEALTH_PORT:-8001}"

echo "======================================"
echo " Installation de GNU Health"
echo " Projet Docker : $COMPOSE_PROJECT_NAME"
echo " Port web       : $GNUHEALTH_PORT"
echo "======================================"

command -v docker >/dev/null 2>&1 || { echo "ERREUR : Docker n'est pas installé."; exit 1; }
docker info >/dev/null 2>&1 || { echo "ERREUR : démarre Docker Desktop puis relance."; exit 1; }
docker compose version >/dev/null 2>&1 || { echo "ERREUR : Docker Compose est indisponible."; exit 1; }
command -v openssl >/dev/null 2>&1 || { echo "ERREUR : openssl est nécessaire."; exit 1; }

# Ajoute uniquement les variables absentes : les secrets déjà présents sont conservés.
touch .env
chmod 600 .env
ensure_env() {
    local key="$1"
    local value="$2"
    if ! grep -q "^${key}=" .env; then
        printf '%s=%s\n' "$key" "$value" >> .env
    fi
}
ensure_env POSTGRES_PASSWORD "$(openssl rand -hex 32)"
ensure_env GNUHEALTH_ADMIN_PASSWORD "$(openssl rand -hex 24)"
ensure_env GNUHEALTH_ADMIN_EMAIL "admin@localhost"
ensure_env GNUHEALTH_DB_NAME "gnuhealth"
ensure_env POSTGRES_BOOTSTRAP_DB "bris_test"
ensure_env GNUHEALTH_PORT "8001"

echo "Vérification de Docker Compose..."
docker compose config -q

echo "Construction et démarrage des conteneurs..."
docker compose up -d --build

echo "Installation initiale (sans écraser une installation existante)..."
docker compose exec -T gnuhealth bash /usr/local/bin/setup-gnuhealth.sh

echo "Redémarrage du conteneur pour lancer GNU Health..."
docker compose restart gnuhealth

echo "Vérification de l'interface web..."
for i in $(seq 1 30); do
    if curl -fsS "http://localhost:${GNUHEALTH_PORT}/" >/dev/null 2>&1; then
        break
    fi
    sleep 2
done
if ! curl -fsS "http://localhost:${GNUHEALTH_PORT}/" >/dev/null 2>&1; then
    echo "ERREUR : interface web indisponible. Derniers logs :"
    docker compose logs --tail=80 gnuhealth
    exit 1
fi

echo ""
echo "======================================"
echo " Installation terminée"
echo "======================================"
echo "Interface : http://localhost:${GNUHEALTH_PORT}"
echo "Base      : gnuhealth"
echo "Utilisateur initial : admin"
echo "Mot de passe : valeur GNUHEALTH_ADMIN_PASSWORD dans .env"
