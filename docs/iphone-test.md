# Auf dem iPhone testen

## GitHub Actions

Sobald das Repository auf GitHub liegt, baut **iOS build** bei einem Push auf main und bei Pull Requests auf einem macOS-Runner. Es führt Swift-Tests aus und baut eine Simulator-App. Das Simulator-Artefakt funktioniert nicht auf einem echten iPhone.

Unter **Actions → iOS build → Run workflow** lässt sich zusätzlich `device_package` anwählen. Das Artefakt **GymLog-iPhone-unsigned** enthält eine unsignierte `GymLog-unsigned.ipa`. Die kann nicht direkt auf dem iPhone installiert werden. Es werden keine Apple-IDs, Zertifikate oder Passwörter in der Pipeline benötigt.

## Gratis, offiziell: Xcode auf einem Mac

1. Repo auf einem Mac öffnen, XcodeGen ausführen, `GymLog.xcodeproj` öffnen. Das iPhone verbinden und dem Mac vertrauen.
2. In Xcode unter **Settings → Accounts** mit dem eigenen Apple Account anmelden. Beim App-Target **Signing & Capabilities → Automatically manage signing** und als **Team** das **Personal Team** auswählen.
3. Falls Apple die Beispiel-Bundle-ID ablehnt, in `project.yml` eine eigene eindeutige ID setzen und das Projekt neu generieren. Für spätere Updates dieselbe signierte Bundle-ID und dasselbe Team beibehalten.
4. Das angeschlossene iPhone als Ziel wählen, den [Entwicklermodus](https://developer.apple.com/documentation/xcode/enabling-developer-mode-on-a-device) bei Bedarf einschalten und **Run** drücken.
5. [Personal-Team-Profile laufen nach sieben Tagen ab](https://developer.apple.com/help/account/basics/about-your-developer-account/). Danach erneut per Xcode installieren, ohne die vorhandene App vorher zu löschen.

## Alternative mit Windows oder macOS

Die unsignierte Geräte-IPA lässt sich als Testkandidat lokal mit einem Drittanbieter-Werkzeug wie [Sideloadly](https://sideloadly.io/) neu signieren. Dieser Weg ist nicht mit GymLog auf einem Gerät getestet; die Apple-Anmeldung bleibt beim Nutzer. Der Fedora-HP und ein GitHub Actions Build allein liefern noch keinen verifizierten Installationsweg. Keine Apple-Zugangsdaten ins Repo, in GitHub-Secrets oder in den Chat legen.

Später kann ein bezahltes Apple Developer Program den Weg zu TestFlight und zum App Store eröffnen. Für diesen ersten Teststand ist die Mitgliedschaft nicht nötig.

## Kurzer Test auf dem Gerät

1. Training starten und bei „Beinpresse“ 40 kg × 10 sowie 45 kg × 8 eintragen.
2. Unter „Laufband“ 12,5 min, 1,4 km und 2 % Steigung erfassen.
3. App ganz schließen und erneut öffnen: Alle drei Einträge müssen noch im aktiven Training stehen. Training abschließen.
4. Neues Training starten und „Beinpresse“ wählen: Beide Sätze aus der vorherigen Einheit müssen angeboten werden. Einen übernehmen, ändern, speichern und das Training abschließen.
5. Unter „Fortschritt“ prüfen: Gewicht und Distanz stehen in getrennten Verläufen; die Beinpresse zeigt beide Trainingstage bzw. Einheiten.
