# Mudita Kompakt: Einrichtung und Katapult mit ADB-Sperre

## Inhalt

| Datei | Zweck |
|---|---|
| `katapult-adblock.patch` | Änderungen an [Katapult](https://github.com/gezimos/Katapult) v1.7 (Commit `6b184e0`) |
| `kompakt-einrichten.sh` | Stellt die Einrichtung des Kompakt per ADB wieder her |
| `kompakt-listen.beispiel.sh` | Vorlage für die App-Listen des Skripts |

Der Signaturschlüssel (`katapult-adblock.jks`) und sein Passwort gehören **nicht** hierher. Sie liegen getrennt an einem sicheren Ort.

Die eigentlichen App-Listen stehen in `kompakt-listen.sh` neben dem Skript. Diese Datei ist privat und per `.gitignore` vom Hochladen ausgeschlossen. Neu anlegen aus der Vorlage:

```bash
cp kompakt/kompakt-listen.beispiel.sh kompakt/kompakt-listen.sh
```

## Was der Patch ändert

- **ADB-Sperre:** Einstellungen, Menü und App-Menüs öffnen sich nur, solange Katapult die Berechtigung `WRITE_SECURE_SETTINGS` hat. Diese lässt sich nur per ADB erteilen oder entziehen.
- **Langes Drücken bei Sperre:** setzt die Benachrichtigungszahl der App zurück (beim Telefon die verpassten Anrufe).
- **Statusleisten-Uhr:** wird nur auf dem Startbildschirm verdeckt (und auf dem Bildschirmschoner mit Uhr). Die Abdeckung bleibt über die Bildschirmsperre hinweg liegen, damit die Uhr beim Entsperren nicht aufblitzt. Bei Anrufen bleibt die Uhr sichtbar.

## Sperre bedienen

Entsperren:

```bash
adb shell pm grant com.gezimos.katapult android.permission.WRITE_SECURE_SETTINGS
```

Sperren:

```bash
adb shell pm revoke com.gezimos.katapult android.permission.WRITE_SECURE_SETTINGS
```

## Neue Katapult-Version mit Patch bauen

```bash
git clone https://github.com/gezimos/Katapult.git
cd Katapult
git apply ../kompakt/katapult-adblock.patch
```

Danach mit dem eigenen Schlüssel signiert bauen (Umgebungsvariablen `KEYSTORE_FILE`, `KEYSTORE_PASSWORD`, `KEY_ALIAS`, `KEY_PASSWORD`):

```bash
./gradlew assembleRelease
```

Nur mit demselben Schlüssel lässt sich die neue Version über die installierte spielen, ohne dass Einstellungen verloren gehen.

## Lizenz

Katapult steht unter der GPL-3.0. Der Patch ist eine Änderung daran und steht unter derselben Lizenz.
