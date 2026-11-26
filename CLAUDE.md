# GeoMania — Projektkonventionen

## Projekt
- Flutter/Dart Geografie- & Wirtschafts-Quiz, Solo-Entwicklung (Northlight Apps, Österreich)
- Package: com.northlight.geomania
- Firebase: geomania-283d0 (Firestore europe-west3), AdMob eingebunden
- iOS live, Android in Vorbereitung

## Produktrichtung
- Ausgangspunkt Geografie (Länder, Flaggen, Hauptstädte …), Erweiterung Richtung
  Wirtschaft & Finanzen in der Makroperspektive
- Themen u.a.: Unternehmen und Unternehmenswerte, Makro-Kennzahlen (EZB-Zinssatz,
  Inflation, Staatsverschuldung …), EU-Budget und dessen Verteilung
- Prinzip: große, verständliche Zusammenhänge und Größenordnungen, nicht Detailtiefe
- Immer simpel und aufgeräumt halten

## Daten
- Statische Daten (Fläche, Hauptstädte …): fest in der App, mit Quelle und Jahr als Kommentar
- Sich ändernde Daten (EZB-Zins, EU-Budget, Unternehmenswerte …): dürfen NICHT fest
  einprogrammiert veralten. Solche Werte serverseitig aktuell halten — geplanter Weg:
  regelmäßiger Abgleich aus offiziellen Quellen nach Firestore, App liest von dort.
  Vor Umsetzung mit Sebastian klären.
- Jede neue Kategorie: verlässliche Quelle + Bezugsjahr dokumentieren, auf Ausreißer
  prüfen, Auswirkung auf den Länderpool prüfen
- Unternehmens-/Marktdaten: Quelle und Lizenz noch offen — vor Umsetzung klären

## Texte
- Alles immer Deutsch UND Englisch, Übersetzungsdateien mitpflegen

## Design
- Flach, dunkle Outline, keine Gradienten (flutter_svg), Maskottchen Coiny,
  einheitliche abgestimmte Farben. Details im geomania-design-Skill.

## Debug
- Alles Debug-Mäßige hinter kDebugMode; darf im Release nie auftauchen
  (gegenprüfen: keine Debug-Texte in der Release-libapp.so)
- Cloud-Sync im Debug-Build aus

## Testen
- Auf 320 px Breite und Schriftskala 1.5 prüfen (kein Overflow)
- Am Gerät (Samsung) mit install -r — gleicher Key hält den Spielstand
- flutter analyze sauber, flutter test grün vor jedem Commit

## Commits
- Thematisch getrennt, jeder Commit einzeln im Worktree geprüft
- Erst committen, wenn Sebastian freigibt; Buildnummer nur auf Ansage hochzählen
- Attribution-Zeilen wie gehabt ans Ende der Commit-Message

## Architektur-Notizen
- Spielstand-Sync ist einbahnig: Abgeschlossen = ODER, Zähler/Rekorde = Maximum,
  Mengen = Vereinigung. Lokal ist die Wahrheit, offline spielbar.
- Eine leere Cloud darf nie lokalen Fortschritt löschen.

## Arbeitsweise
- Pro Punkt melden: was gebaut, was getestet, was am Gerät zu prüfen ist
- Große Features in Phasen, Zwischenstand zeigen
