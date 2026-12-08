#!/usr/bin/env bash
set -Eeuo pipefail

BASE="/opt/gnuhealth"
HIS_DIR="$BASE/his-50"

export GNUHEALTH_HIS_BASE="$HIS_DIR"
export PGHOST="${PGHOST:-database}"
export PGPORT="${PGPORT:-5432}"
export PGUSER="${PGUSER:-gnuhealth}"
export PGPASSWORD="${POSTGRES_PASSWORD:?POSTGRES_PASSWORD manquant}"
export GNUHEALTH_DB_NAME="${GNUHEALTH_DB_NAME:-gnuhealth}"
export GNUHEALTH_ADMIN_EMAIL="${GNUHEALTH_ADMIN_EMAIL:-admin@localhost}"
export GNUHEALTH_ADMIN_PASSWORD="${GNUHEALTH_ADMIN_PASSWORD:?Mot de passe administrateur manquant}"

if [ -f "$BASE/.gnuhealth-installed" ]; then
    echo "GNU Health est déjà installé : aucune réinitialisation effectuée."
    exit 0
fi

echo "Attente de PostgreSQL..."
until pg_isready -h "$PGHOST" -p "$PGPORT" -U "$PGUSER"; do
    sleep 2
done
echo "PostgreSQL est prêt."

/home/gnuhealth/bootstrap-venv/bin/python <<'PY'
import os
import re
import subprocess
from pathlib import Path
from types import SimpleNamespace

from gnuhealth_control.ghcontrol import Server, Instance

base = Path("/opt/gnuhealth")
his = base / "his-50"
db = os.environ["GNUHEALTH_DB_NAME"]
email = os.environ["GNUHEALTH_ADMIN_EMAIL"]
admin_password = os.environ["GNUHEALTH_ADMIN_PASSWORD"]

if not re.fullmatch(r"[A-Za-z0-9_]+", db):
    raise SystemExit("GNUHEALTH_DB_NAME ne doit contenir que lettres, chiffres et underscores.")

args = SimpleNamespace(
    basedir=str(base),
    release=None,
    pre=False,
    test=False,
    ignore_bashrc=True,
    update_config=False,
)

base.mkdir(parents=True, exist_ok=True)
his.mkdir(parents=True, exist_ok=True)
for folder in ("etc", "log", "local", "attach", "backup", "sao"):
    (his / folder).mkdir(parents=True, exist_ok=True)

server = Server(None, args)

if not (his / "venv").exists():
    print("Création de l'environnement Python GNU Health...")
    if server.setup_virtualenv() != 0:
        raise SystemExit("Échec de création du virtualenv GNU Health.")

print("Installation du cœur GNU Health...")
if server.install_core() != 0:
    raise SystemExit("Échec de l'installation GNU Health.")

if not (his / "venv/bin/trytond").exists():
    raise SystemExit("trytond introuvable après installation. Consulte les journaux GNU Health.")

print("Génération de la configuration Tryton...")
if server.gnuhealthrc() != 0:
    raise SystemExit("Échec de gnuhealthrc.")
if server.trytond_cfg() != 0:
    raise SystemExit("Échec de trytond.conf.")

config = his / "etc/trytond.conf"
if not config.exists():
    raise SystemExit("trytond.conf n'a pas été créé.")

# Configuration de l'URI PostgreSQL avec le mot de passe encodé.
subprocess.run(["bash", "/usr/local/bin/configure-instance.sh"], check=True)

# Téléchargement et installation de SAO (interface web Tryton).
sao_dir = his / "sao"
archive = Path("/tmp/tryton-sao-last.tgz")
sao_package = None

for candidate in sao_dir.rglob("index.html"):
    if (candidate.parent / "package.json").exists():
        sao_package = candidate.parent
        break

if sao_package is None:
    print("Téléchargement de SAO...")
    subprocess.run(
        ["curl", "-fL", "https://downloads.tryton.org/7.0/tryton-sao-last.tgz", "-o", str(archive)],
        check=True,
    )
    subprocess.run(["tar", "-xzf", str(archive), "-C", str(sao_dir)], check=True)
    archive.unlink(missing_ok=True)

    for candidate in sao_dir.rglob("index.html"):
        if (candidate.parent / "package.json").exists():
            sao_package = candidate.parent
            break

if sao_package is None:
    raise SystemExit("Impossible de trouver index.html et package.json après extraction de SAO.")

print(f"Installation des dépendances SAO dans {sao_package}...")
subprocess.run(
    ["npm", "install", "--production", "--legacy-peer-deps"],
    cwd=str(sao_package),
    check=True,
)

# Configure le chemin web exact de SAO et l'écoute sur toutes les interfaces.
content = config.read_text()
web_pattern = r"(?ms)^(\[web\]\s*\n)(.*?)(?=^\[|\Z)"
web_match = re.search(web_pattern, content)
if not web_match:
    content = content.rstrip() + "\n\n[web]\n"
    web_pattern = r"(?ms)^(\[web\]\s*\n)(.*?)(?=^\[|\Z)"
    web_match = re.search(web_pattern, content)

web_section = web_match.group(2)
settings = {
    "root": str(sao_package),
    "listen": "0.0.0.0:8000",
}
for key, value in settings.items():
    line = f"{key} = {value}"
    if re.search(rf"(?m)^{re.escape(key)}\s*=", web_section):
        web_section = re.sub(rf"(?m)^{re.escape(key)}\s*=.*$", line, web_section)
    else:
        web_section += ("\n" if web_section and not web_section.endswith("\n") else "") + line + "\n"

content = content[:web_match.start(2)] + web_section + content[web_match.end(2):]
config.write_text(content)

os.environ["TRYTOND_CONFIG"] = str(config)
os.environ["TRYTOND_LOGGING_CONFIG"] = str(his / "etc/server_log.conf")
os.environ["PATH"] = f"{his}/venv/bin:" + os.environ["PATH"]

# Création de la base applicative si elle n'existe pas.
print(f"Vérification de la base {db}...")
exists = subprocess.run(
    ["psql", "-d", "postgres", "-tAc",
     "SELECT 1 FROM pg_database WHERE datname = %s" % ("'" + db.replace("'", "''") + "'")],
    capture_output=True, text=True, check=True
).stdout.strip() == "1"

if not exists:
    subprocess.run(["createdb", db], check=True)

instance = Instance(None, args)
tasks = [
    ("initialisation de l'instance", lambda: instance.create_instance([db, email, admin_password])),
    ("installation du module Health", lambda: instance.install_health_package([db])),
    ("import des pays", lambda: instance.import_countries([db])),
    ("import des devises", lambda: instance.import_currencies([db])),
]

for name, task in tasks:
    print(f"Étape : {name}...")
    result = task()
    if result != 0:
        raise SystemExit(f"Échec : {name}. Consulte les journaux dans {his}/log.")

(base / ".gnuhealth-installed").touch()
print("Installation GNU Health et SAO terminée.")
PY
