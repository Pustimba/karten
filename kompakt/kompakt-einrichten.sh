#!/bin/bash
# Stellt die Einrichtung des Mudita Kompakt wieder her.
# Aufruf (Kompakt per USB verbunden, USB-Debugging an):
#   bash kompakt-einrichten.sh
# Jeder Schritt kann gefahrlos mehrfach laufen.

# Die App-Listen stehen in kompakt-listen.sh im selben Ordner.
# Diese Datei ist privat und wird nicht hochgeladen (siehe .gitignore).
# Vorlage: kompakt-listen.beispiel.sh

SKRIPT_ORDNER="$(cd "$(dirname "$0")" && pwd)"
LISTEN="$SKRIPT_ORDNER/kompakt-listen.sh"
if [ ! -f "$LISTEN" ]; then
  echo "kompakt-listen.sh fehlt. Lege sie neben dieses Skript."
  echo "Vorlage: cp \"$SKRIPT_ORDNER/kompakt-listen.beispiel.sh\" \"$LISTEN\""
  exit 1
fi
# shellcheck source=/dev/null
. "$LISTEN"

KATAPULT=com.gezimos.katapult
SPERR_RECHT=android.permission.WRITE_SECURE_SETTINGS

# ---------------------------------------------------------------

if ! command -v adb >/dev/null 2>&1; then
  echo "adb nicht gefunden. Installieren mit: brew install --cask android-platform-tools"
  exit 1
fi
if ! adb get-state >/dev/null 2>&1; then
  echo "Kein Kompakt gefunden. USB-Kabel und USB-Debugging prüfen, dann erneut starten."
  exit 1
fi

installiert() {
  adb shell pm list packages "$1" | tr -d '\r' | grep -qx "package:$1"
}

SDK=$(adb shell getprop ro.build.version.sdk | tr -d '\r')
echo "Kompakt verbunden (Android SDK $SDK)"
echo

echo "== 1. Apps entfernen"
for p in "${ENTFERNEN[@]}"; do
  case "$p" in
    com.mudita.launcher|com.mudita.launcher2)
      # Ohne Katapult wäre sonst kein Startbildschirm mehr da.
      if ! installiert "$KATAPULT"; then
        printf '  %-40s übersprungen (Katapult fehlt)\n' "$p"
        continue
      fi
      adb shell cmd package set-home-activity "$KATAPULT/.MainActivity" >/dev/null 2>&1
      ;;
  esac
  if installiert "$p"; then
    printf '  %-40s ' "$p"
    adb shell pm uninstall --user 0 "$p" | tr -d '\r'
  else
    printf '  %-40s schon entfernt\n' "$p"
  fi
done
echo

echo "== 2. App-Installer pausieren"
for p in "${PAUSIEREN[@]}"; do
  if installiert "$p"; then
    adb shell pm suspend "$p" >/dev/null 2>&1
    printf '  %-40s pausiert\n' "$p"
  else
    printf '  %-40s nicht installiert\n' "$p"
  fi
done
echo

echo "== 3. Installation von APK-Dateien durch andere Apps verbieten"
for p in $(adb shell pm list packages | tr -d '\r' | sed 's/^package://'); do
  adb shell appops set "$p" REQUEST_INSTALL_PACKAGES deny >/dev/null 2>&1
done
echo "  erledigt für alle Apps"
echo

echo "== 4. Benachrichtigungen abschalten"
for p in "${BENACHRICHTIGUNGEN_AUS[@]}"; do
  if installiert "$p"; then
    if [ "${SDK:-0}" -ge 33 ]; then
      adb shell pm revoke "$p" android.permission.POST_NOTIFICATIONS >/dev/null 2>&1
      adb shell pm set-permission-flags "$p" android.permission.POST_NOTIFICATIONS user-set user-fixed >/dev/null 2>&1
    fi
    adb shell appops set "$p" POST_NOTIFICATION ignore >/dev/null 2>&1
    printf '  %-40s aus\n' "$p"
  fi
done
echo

echo "== 5. Katapult-Sperre einschalten"
if installiert "$KATAPULT"; then
  adb shell pm revoke "$KATAPULT" "$SPERR_RECHT" >/dev/null 2>&1
  echo "  Katapult gesperrt"
else
  echo "  Katapult nicht installiert!"
fi
echo

echo "== Kontrolle"
fehler=0
for p in "${ENTFERNEN[@]}"; do
  if installiert "$p"; then echo "  NOCH DA: $p"; fehler=1; fi
done
for p in "${PAUSIEREN[@]}"; do
  if installiert "$p" && ! adb shell dumpsys package "$p" | grep -q "suspended=true"; then
    echo "  NICHT PAUSIERT: $p"; fehler=1
  fi
done
if adb shell dumpsys package "$KATAPULT" | grep "$SPERR_RECHT" | grep -q "granted=true"; then
  echo "  KATAPULT NICHT GESPERRT"; fehler=1
fi
if [ $fehler -eq 0 ]; then
  echo "  Alles in Ordnung."
fi
