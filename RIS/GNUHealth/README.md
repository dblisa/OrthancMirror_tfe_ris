# Installation GNU Health - Mémoire RIS

## Prérequis
- Docker Desktop installé et démarré
- Docker Compose v2
- macOS, Linux ou Windows avec un shell compatible Bash

## Installation initiale
Depuis ce dossier :

```bash
chmod +x install.sh start.sh stop.sh setup-gnuhealth.sh configure-instance.sh
./install.sh
```

L'installation génère automatiquement `.env` avec des secrets aléatoires. Ne partagez pas ce fichier et ne le commitez pas.

L'interface est disponible à `http://localhost:8001`.
Compte initial : `admin`.
Mot de passe initial : valeur `GNUHEALTH_ADMIN_PASSWORD` du fichier `.env`.

## Démarrer / arrêter
```bash
./start.sh
./stop.sh
```

Les volumes Docker sont conservés à l'arrêt.

## Test vierge isolé
Pour tester une installation indépendante sans réutiliser les volumes du projet normal et sans prendre le port 8001 :

```bash
COMPOSE_PROJECT_NAME=gnuhealth-ris-clean GNUHEALTH_PORT=8002 ./install.sh
```

Cela crée un projet Compose et des volumes distincts, accessibles sur `http://localhost:8002`.
Pour démarrer/arrêter ce projet de test :

```bash
COMPOSE_PROJECT_NAME=gnuhealth-ris-clean GNUHEALTH_PORT=8002 ./start.sh
COMPOSE_PROJECT_NAME=gnuhealth-ris-clean ./stop.sh
```

Ne lancez pas `docker compose down -v` sur le projet normal : cela supprimerait ses volumes.
Le projet de test peut être conservé après validation pour inspection.

## Réinstallation
`setup-gnuhealth.sh` vérifie le marqueur `/opt/gnuhealth/.gnuhealth-installed` et ne réinitialise pas une installation déjà terminée.
Pour une nouvelle installation de test, utilisez un nouveau `COMPOSE_PROJECT_NAME`.
