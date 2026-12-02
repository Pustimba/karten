#!/bin/bash
# Doppelklick: prüft, ob die Verspätungsdaten älter als eine Woche sind,
# baut sie bei Bedarf neu (db-bauen) und startet danach die App im Browser.
# Funktioniert im Projektordner und auch als Kopie auf dem Schreibtisch
# (dann wird das Projekt unter ~/karten gesucht).
MAX_ALTER_TAGE=7

DIR="$(cd "$(dirname "$0")" && pwd)"
if [ ! -f "$DIR/pyproject.toml" ]; then DIR="$HOME/karten"; fi
cd "$DIR" || { echo "Projektordner $DIR nicht gefunden."; read -r -p "Enter zum Schließen"; exit 1; }

export PATH="$HOME/.local/bin:$HOME/.cargo/bin:$PATH"
if ! command -v uv >/dev/null 2>&1; then
  echo "uv (Python-Paketmanager) fehlt und wird jetzt einmalig installiert ..."
  curl -LsSf https://astral.sh/uv/install.sh | sh || { echo "Installation fehlgeschlagen."; read -r -p "Enter zum Schließen"; exit 1; }
  export PATH="$HOME/.local/bin:$PATH"
fi

echo "Prüfe Alter der Verspätungsdaten ..."
ALTER=$(uv run --quiet python - <<'PY'
import os, datetime as dt
from pathlib import Path
import duckdb
repo = Path.cwd()
delay = Path(os.environ.get("DELAY_BAHN_DIR", repo.parent / "delay_bahn"))
db = Path(os.environ.get("ZUGBINDUNG_DB", delay / "data" / "delays.duckdb"))
try:
    con = duckdb.connect(str(db), read_only=True)
    last = con.execute("SELECT max(CAST(coalesce(arrival_planned_time, departure_planned_time) AS DATE)) FROM delays").fetchone()[0]
    print((dt.date.today() - last).days if last else -1)
except Exception:
    print(-1)
PY
)

if [ "$ALTER" = "-1" ] || [ -z "$ALTER" ]; then
  echo "Keine Datenbank gefunden. Sie wird jetzt gebaut (ca. 30 bis 60 Minuten, ca. 10 GB Speicher)."
  NEU=1
elif [ "$ALTER" -gt "$MAX_ALTER_TAGE" ]; then
  echo "Letzter Datentag ist $ALTER Tage her. Daten werden aktualisiert (kann 30 bis 60 Minuten dauern) ..."
  NEU=1
else
  echo "Daten sind aktuell (letzter Tag vor $ALTER Tagen)."
  NEU=0
fi

if [ "$NEU" = "1" ]; then
  if ! uv run --quiet zugbindung db-bauen; then
    echo
    echo "Aktualisieren ist fehlgeschlagen. Die App startet trotzdem mit den vorhandenen Daten."
  fi
fi

echo "Starte Zugbindung ..."
uv run --quiet zugbindung app || read -r -p "Es ist ein Fehler aufgetreten. Enter zum Schließen"
