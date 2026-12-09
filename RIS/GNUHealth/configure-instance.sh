#!/usr/bin/env bash
set -Eeuo pipefail

HIS_BASE="/opt/gnuhealth/his-50"
CONFIG="$HIS_BASE/etc/trytond.conf"

if [ ! -f "$CONFIG" ]; then
    echo "ERREUR : $CONFIG introuvable."
    exit 1
fi

: "${POSTGRES_PASSWORD:?La variable POSTGRES_PASSWORD est absente.}"

python3 - "$CONFIG" <<'PY'
import os
import re
import sys
from pathlib import Path
from urllib.parse import quote

config = Path(sys.argv[1])
content = config.read_text()
password = quote(os.environ["POSTGRES_PASSWORD"], safe="")
uri = f"uri = postgresql://gnuhealth:{password}@database:5432/"

pattern = r"(?ms)^(\[database\]\s*\n)(.*?)(?=^\[|\Z)"
match = re.search(pattern, content)
if not match:
    raise SystemExit("Section [database] introuvable dans trytond.conf.")

section = match.group(2)
if re.search(r"(?m)^uri\s*=", section):
    section = re.sub(r"(?m)^uri\s*=.*$", uri, section)
else:
    section = uri + "\n" + section

content = content[:match.start(2)] + section + content[match.end(2):]
config.write_text(content)

# .pgpass reste utile aux outils PostgreSQL en ligne de commande.
raw_password = os.environ["POSTGRES_PASSWORD"]
escaped = raw_password.replace("\\", "\\\\").replace(":", "\\:")
pgpass = Path.home() / ".pgpass"
pgpass.write_text(f"database:5432:*:gnuhealth:{escaped}\n")
pgpass.chmod(0o600)

print("URI Tryton et .pgpass configurés.")
PY
