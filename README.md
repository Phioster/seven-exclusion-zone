# SEVEN: EXCLUSION ZONE

Überlebensspiel fürs Handy, hochkant, mit einem Finger. Ein Tipp auf „Weiter“ ist ein Schritt in die Sperrzone, und der Zufall entscheidet, was passiert.

- Entwurf: `docs/superpowers/specs/2026-11-30-schritt-survival-design.md`
- Welt: `docs/welt/sektionen.md`
- Grafik-Stimmung: `docs/grafik/stimmung.md`
- Baupläne: `docs/superpowers/plans/`

## Stand

Version 0.3.8: Gegenstände lassen sich halten und ziehen (zwischen Rucksack, Lager, Beute, Ausrüstung und Schnellfächern, auch zum Umsortieren); ein Tipp auf einen Gegenstand im Lager zeigt seine Werte und Aktionen, Essen, Trinken und Medizin lassen sich direkt aus dem Lager benutzen.

Version 0.3.7: nach einem Fund kommt im nächsten Schritt kein weiterer; Waffen, Kleidung und Taschen zeigen ihre Werte (Schaden, Treffer, Schutz, Plätze) im Rucksack und beim Händler; der Rucksack zeigt Schnellfächer und Zustand; ein einfacher Verband und Schlaf machen aus einer starken Blutung eine leichte, Hunde verursachen keine starke Blutung mehr, Druckverbände gibt es ab Level 1.

Version 0.3.6: Wertefarben nach Erwartung (Strahlung gelb, Wärme feuerrot, Energie grün), Startbildschirm mit Titelschild und dem Logo wieder in der Schablonenschrift Saira Stencil One (SIL Open Font License, siehe `assets/schrift/OFL-Saira.txt`), Medaillen für alle 35 Perks in der Liste und im Detailfenster.

Version 0.3.5 (Abschnitt 3b „Oberfläche“): alle Bildschirme aus genietetem Rostblech (Bilder aus `tools/oberflaeche.py`), Pixelschrift Jersey 10 für alle Texte (SIL Open Font License, siehe `assets/schrift/OFL.txt`), Werte mit Sinnbildern und Segmentbalken, Bühne im Blechrahmen mit Ortsschild, Hauptknopf mit Warnstreifen, sechs Schnellfächer für Essen, Trinken und Medizin im Raid und im Kampf (Spielstand-Version 3).

Version 0.3.1: Händler mit eigener Figur, App-Symbol mit heller Sieben und einfarbiger Ebene für Design-Symbole, Nebel gleitet stufenlos, lange Namen brechen nicht mehr im Wort um.

Version 0.3.0 (Abschnitt 3 „Bild“): Bühne im Raid mit Schauplatzbild, Figur, Gegnern, Licht nach Uhrzeit und Wetter; Kampf auf der Bühne mit Zielwahl durch Antippen; Rucksack, Beute und Lager als Raster; Händler als Karten; Charakter-Erstellung mit Figur und Tasche; Bilder für alle 21 Schauplätze, 10 Gegner, 85 Gegenstände und 8 Startpakete; Schablonenschrift und App-Symbol. Die Bilder wurden mit PixelLab erzeugt und von Hand nachbearbeitet; die damalige Überschriften-Schrift Saira Stencil One wurde in 0.3.5 durch Jersey 10 ersetzt.

Version 0.2.0 (Abschnitt 2 „Fortschritt“): Level mit neuer Kurve, 35 Perks in sechs Kategorien (29 wirksam, 6 warten auf Werkbank und Funkstation), Erfahrung für Heimkehr und „erstes Mal“, Bargeld und drei Händler in der Basis, Sektionen 06 Kaltwasser und 05 Stellwerk mit eigenen Schauplätzen, Gegnern, Beute und Ereignissen, Raidfund-Markierung an Gegenständen.

Version 0.1.0 (Abschnitt 1 „Kern“): drei Charakterplätze, acht Startpakete, normaler und harter Modus, Sektion 07 Kaiserfeld mit sechs Schauplätzen, alle Ereignisarten, rundenbasierter Kampf mit abgesichertem Auto-Kampf, Überlebenswerte, Rucksack mit Plätzen und Gewicht, Rückweg, Tod, Kellerunterschlupf mit Lager und Schlafen, Speichern nach jeder Aktion.

## Aufbau

- `core/` – alle Spielregeln als reine Klassen, ohne Bildschirm testbar.
- `data/` – alle Inhalte als JSON (Gegenstände, Gegner, Sektion, Schauplätze, Ereignisse, Beute, Texte, Pakete).
- `scenes/` – Bildschirme, im Code aufgebaut.
- `autoload/` – Datenbank, Speichern, Einstellungen.
- `tests/` – kopfloser Testläufer (`tests/run_tests.gd`), inklusive Simulations-Bot.

## Arbeitsweise

Auf dem Handy wird weder getestet noch gebaut.

- `bash tools/ct.sh` – Tests im Codespace (Name in `tools/.codespace`).
- `bash tools/install.sh` – APK über GitHub Actions bauen, lokal signieren, per `adb install -r` installieren. Die App wird nicht gestartet.
- Der Signier-Schlüssel liegt nur lokal in `~/.sevenzone-release/` und darf nie ins Repo.
- Vor jedem Push müssen die Tests grün sein.

Spielstände tragen eine Versionsnummer; ändert sich das Format, kommt eine Migration in `core/spielstand.gd` dazu.
