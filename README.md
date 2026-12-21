# GymLog

Ein natives Trainingstagebuch für iPhone (iOS 17+), geschrieben in SwiftUI. Auf dem HP lässt sich das Projekt im Editor bearbeiten. Weder Swift Playgrounds auf dem iPad noch ein Backend sind nötig.

## Im Gym

1. **Training starten.**
2. Unter **Satz eintragen** Übung oder Gerät benennen, Gewicht und Wiederholungen eingeben. Jeder gespeicherte Eintrag ist ein Satz. Unter **Laufband eintragen** stattdessen Dauer, Distanz und optional Steigung eintragen.
3. Beim Wiederholen einer Übung unter **Letztes Training** einen Eintrag antippen, um einen früheren Satz oder Lauf zu übernehmen. Erst **Speichern** erzeugt den neuen Eintrag.
4. Über **Training abschließen** landet die Einheit in der Historie. **Fortschritt** zeigt pro Kraftübung das höchste Gewicht und pro Laufband-Übung die Gesamtdistanz je Training. Die Einzelwerte bleiben sichtbar; mehr Gewicht ist nicht automatisch ein besserer Satz, wenn sich die Wiederholungen ändern.

Die App speichert nach jeder Änderung lokal. Ein laufendes Training bleibt nach einem Neustart erhalten. Es gibt keinen App-Login, keine App-Cloud und keine Übertragung von Trainingsdaten an GitHub. Eine falsche Eingabe lässt sich im laufenden Training per Wischen entfernen und neu erfassen. Ein benutzergesteuerter Export oder eine nachträgliche Bearbeitung abgeschlossener Trainings sind noch nicht Teil dieses Stands. Die App beim Aktualisieren nicht löschen; das entfernt den lokalen Verlauf.

## Entwickeln

- `App/`: SwiftUI-Oberfläche und App-Symbol.
- `Sources/GymLogCore/`: Trainingsmodell und lokale Speicherung, ohne Apple-UI-Abhängigkeiten.
- `Tests/`: Logik- und Speichertests; `swift test` mit Swift 6 auf Linux oder macOS.
- `project.yml`: XcodeGen-Spezifikation. Auf einem Mac: `brew install xcodegen && xcodegen generate`, dann `open GymLog.xcodeproj`. In Xcode das Schema **GymLog** und ein Zielgerät wählen.

## GitHub und Installation

Die [Build- und Signieranleitung](docs/iphone-test.md) trennt GitHub Actions, Geräte-Signierung und späteren App-Store-Vertrieb. Das Repo wird erst bei tatsächlicher Veröffentlichung öffentlich. Vorher Veröffentlichungsname, Commit-E-Mail und gewünschte Lizenz prüfen.
