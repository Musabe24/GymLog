# Wartung und Übergabe

Diese Anleitung bezieht sich auf den Quellstand dieses Branches. Für die Bedienung siehe [README](../README.md), für die Installation [iPhone-Test und Signierung](iphone-test.md).

## Was wo liegt

- `App/` enthält die SwiftUI-App. Die Xcode-Projektdatei wird aus [project.yml](../project.yml) erzeugt; Anwendungsziel iOS 17 oder neuer.
- [GymLogCore](../Sources/GymLogCore/Training.swift) hält Training, Übungen und Datenhaltung getrennt von der Oberfläche. Der Core ist ein Swift-6-Paket; seine Tests brauchen kein iPhone und keine Apple-Anmeldung.
- Übungen werden nach Art und bereinigtem Namen erkannt. Der letzte passende Trainingseintrag ist eine Vorlage, keine automatische Gewichtssteigerung. Kraft-Fortschritt bedeutet höchstes Gewicht der Einheit, Laufband-Fortschritt Gesamtdistanz. Einzelwerte werden nicht durch diese Aggregation ersetzt.

## Änderungen prüfen

1. Im Projektstamm `swift test` ausführen. Bei Änderung an Datenhaltung oder Trainingslogik zusätzlich prüfen: aktives Training nach Neustart, keine leeren Abschlüsse, Kraft und Laufband getrennt, letzter passender Satz bleibt verfügbar.
2. Auf macOS `xcodegen generate` und das Schema **GymLog** im Simulator bauen. GitHub Actions führt auf Pull Requests Tests und Simulator-Build aus; Details stehen in [ios.yml](../.github/workflows/ios.yml).
3. Für einen Gerätetest den Ablauf und die Dateneingaben aus der [Testanleitung](iphone-test.md#kurzer-test-auf-dem-gerat) verwenden. Ein grüner Simulator-Build sagt nichts über Signierung und Installation am Gerät aus. Manuell ausgelöste unsignierte IPA und Simulator-ZIP sind unterschiedliche Artefakte. Die Workflow-Artefakte haben eine Aufbewahrung von sieben Tagen.

## Daten erhalten

Der Trainingsverlauf liegt im lokalen App-Speicher in `Application Support/GymLog/training-v1.json`; die App schreibt atomar und hat kein Backend. Die App für ein Update nicht vorher löschen. Gleiche App-Identität beibehalten, sonst ist der bisherige App-Speicher nicht automatisch verfügbar. Die JSON-Datei ist ein Implementierungsdetail und kein zugesichertes Exportformat. Bei Änderungen am Datenschema alte Daten als Testfall laden und beschädigte Dateien niemals still mit einem leeren Verlauf überschreiben.

## Offene Abnahme

Eine erfolgreiche Installation auf einem echten iPhone ist in dieser Übergabe nicht dokumentiert. Vor einer Gerätefreigabe den kompletten Ablauf testen, einschließlich eines In-place-Updates bei gespeichertem Training. Für Fehlerberichte reichen synthetische Trainingswerte; keine echten Verlaufsdateien oder Apple-Zugangsdaten ins Repo.
