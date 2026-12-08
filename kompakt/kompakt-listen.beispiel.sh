# Vorlage für die App-Listen von kompakt-einrichten.sh
# Kopieren nach kompakt-listen.sh und anpassen. Die Kopie bleibt privat.

# Apps, die entfernt werden (kommen evtl. nach Mudita-Updates zurück)
ENTFERNEN=(
  com.mudita.chess
  com.mudita.meditation
)

# App-Installer: werden pausiert (ausgegraut, nur per ADB wieder nutzbar)
PAUSIEREN=(
  com.aurora.store
)

# Apps, deren Benachrichtigungen abgeschaltet werden.
# Alles, was hier nicht steht, behält seine Benachrichtigungen.
BENACHRICHTIGUNGEN_AUS=(
  com.mudita.camera
  com.mudita.weather
)
