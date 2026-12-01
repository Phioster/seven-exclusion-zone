# Abschnitt 3b „Oberfläche“ – Entwurf

Stand: 2026-12-01. Vom Spieler gewählt: Richtung A „Rostblech“ (Probe: `docs/grafik/proben/oberflaeche_rostblech.png`),
mit größerem Ortsschild.

## Absicht

Seit Abschnitt 3 zeigt das Spiel Pixelbilder, aber Knöpfe, Flächen und Schrift sind glatte, einfarbige Rechtecke mit
einer normalen Bildschirmschrift. Der Spieler: „Die Oberfläche ist einfach zu glatt und passt nicht zum Theme des
Spiels.“ Als Vorbild nannte er Survival-Oberflächen aus genieteten, abgenutzten Platten mit vertieften Fächern,
Pixelschrift und Sinnbildern.

Ziel: Jeder Bildschirm sieht aus, als sei er aus demselben abgenutzten Stahlblech gebaut wie die Welt der Zeche.

## Ziele

1. **Ein Material überall:** graugrünes Stahlblech mit Rostflecken, heller Ober- und dunkler Unterkante, Nieten in
   den Ecken. Vertiefte „Mulden“ für Text, Fächer und Balken.
2. **Eine Pixelschrift für alles:** Jersey 10 (SIL Open Font License) ersetzt die Bildschirmschrift und die
   Schablonenschrift. Kantenglättung bleibt an (siehe „Schrift“).
3. **Sinnbilder statt Wörter bei den Werten:** Leben, Energie, Hunger, Durst, Wärme und Strahlung bekommen je ein
   kleines Pixel-Sinnbild; die Balken sind in Segmente geteilt.
4. **Hauptknopf sticht heraus:** Der wichtigste Knopf eines Bildschirms („Weiter“, „Raid starten“, „Übernehmen“)
   trägt oben und unten gelb-schwarze Warnstreifen.
5. **Ortsschild größer** als in der ersten Probe (Wunsch des Spielers): Schriftgröße 50 auf einem eigenen Blech, das
   unten aus dem Bühnenrahmen ragt.
6. Alle Bildschirme sind umgestellt: Auswahl, Erstellung, Basis, Raid, Kampf, Inventar, Händler, Perks, Ergebnis,
   Menü und alle Fenster (Fragen, Hinweise, Aktionen).

## Nicht-Ziele

- Außer den Schnellfächern (siehe unten) keine neuen Funktionen.
- Keine Änderung an Regeln und Daten; am Spielstand nur das neue Feld der Schnellfächer (mit Migration). Keine Änderung an den Bildern der Schauplätze, Figuren und Gegenstände.
- Keine Animationen der Oberfläche, kein Ton.

## Anti-Ziele

- Text, der schlechter lesbar ist als vorher. Die Pixelschrift darf nirgends kleiner als Größe 20 stehen.
- Knöpfe, die kleiner werden: Die Mindesthöhen (96 groß, 72 klein) und das Fach-Maß bleiben.
- Bildschirme, die auf 720×1280 oder auf schmalen/langen Geräten nicht mehr passen (die Layout-Tests gelten weiter).
- Unruhe: Die Textur darf Text nicht stören. Text steht deshalb auf dunklen Mulden oder mit dunklem Schatten.

## Rahmenbedingungen

- Godot 4.7.2, `gl_compatibility`, logische Breite 720, Bildschirme im Code gebaut, ein gemeinsames Theme in
  `scenes/ui/ui.gd`. Fast alle Bildschirme holen Knöpfe, Flächen und Fenster aus `UI` – die Umstellung geschieht
  deshalb vor allem dort.
- Feste Palette `docs/grafik/palette.png` plus die vorhandenen Signalfarben aus `UI` (Rot, Gelb, Blau, Orange, …).
- Ein Oberflächen-Pixel ist 4 logische Pixel groß, wie auf der Bühne. Grund: Das Gerät des Spielers ist 1260 Pixel
  breit (Faktor 1,75); 4 ergibt dort genau 7 Gerätepixel, 3 ergäbe krumme 5,25. Die Probe ist mit 3 gezeichnet –
  das fertige Bild wird also eine Spur gröber. *(Entscheidung des Entwicklers)*
- Bilder der Oberfläche werden von einem Skript erzeugt, nicht von Hand und nicht von PixelLab – so bleiben sie
  wiederholbar und exakt in der Palette.
- Schweres Rechnen (Tests, Import, Export) nur im Codespace bzw. bei GitHub. Das Erzeugen der kleinen
  Oberflächenbilder mit Python ist leicht und läuft lokal.
- Schriftlizenz muss in der APK liegen (`assets/schrift/OFL.txt`, über `include_filter`).

## Wege

1. **Gezeichnete Flächen wie bisher, nur mit mehr Kanten** (`StyleBoxFlat`): kein Aufwand für Bilder, aber es bleibt
   glatt – genau das, was den Spieler stört. Verworfen.
2. **Neun-Felder-Bilder aus einem Skript** (`StyleBoxTexture`): Ein Python-Werkzeug malt Blech, Knopf, Mulde und
   Fach mit Abnutzung und Nieten in kleinen Bildern; Godot zieht sie als Rahmen auf jede Größe, die Mitte wird
   gekachelt statt gestreckt. Wiederholbar, palettentreu, ändert sich an einer Stelle. **Gewählt.**
3. **Fertiges Oberflächen-Paket kaufen oder von PixelLab erzeugen lassen:** schneller Start, aber fremder Stil,
   Lizenzfragen und nicht in unserer Palette. Verworfen.

## Gestaltung

### Bausteine (alle als Neun-Felder-Bild, 4-fach vergrößert gespeichert)

| Baustein | Aussehen | Verwendung |
|---|---|---|
| Blech | graugrün `2e3833`, Flecken in `3c4841`/`40301f`/`6e3524`/`222a26`, helle Kante `4d5a50` oben/links, dunkle `171c1a` unten/rechts, schwarzer Außenrand, Nieten in den Ecken | Flächen, Fenster, Rahmen der Bühne |
| Knopf | wie Blech, Grundton `3c4841`; gedrückt: Kanten vertauscht, 1 Oberflächen-Pixel nach unten versetzt; gesperrt: dunkel `171c1a`, ohne Nieten | alle Knöpfe |
| Hauptknopf | Knopf mit Warnstreifen `d6a828`/`171c1a` oben und unten | ein Knopf pro Bildschirm |
| Mulde | dunkel `171c1a`, Schatten oben/links, helle Kante unten/rechts | Textfelder, Ereignistext, Eingabe, Balkengrund |
| Fach | Mulde im Fach-Maß; belegt etwas heller als leer; Markierungen wie heute: Auswahlrahmen hell, Fund-Ecke gelb, farbiger Rand aus `setze_rand` | Inventar-Raster, Ausrüstung |
| Trenner | zwei Linien dunkel/hell | statt `HSeparator` |

Gefärbte Knöpfe (`UI.faerbe`: Kaufen blau, Gefahr rot, Bestätigen grün, …) sind lackiertes Blech: Das Skript erzeugt
je Signalfarbe ein eigenes Knopfbild (abgedunkelter Farbton als Grund, Farbe als Kante, abgeplatzte Stellen zeigen
graues Blech). Einfaches Einfärben per Multiplikation würde fast schwarz. *(Entscheidung des Entwicklers)*

Der Hauptknopf ist immer ungefärbtes Blech mit Warnstreifen; „Weiter“ und „Aufbruch“ verlieren ihr Grün und behalten
ihre Höhe. Es gibt höchstens einen Hauptknopf je Bildschirm; Fenster haben keinen. *(Entscheidung des Entwicklers)*

### Schrift

Jersey 10 (Quelle: `google/fonts`, Ordner `ofl/jersey10`; enthält alle im Spiel benutzten Zeichen einschließlich
ä ö ü ß × · – − „ “ – geprüft). Feste Größen: winzig 17 (nur Fachbeschriftung und Paketknöpfe), klein 23, normal 29,
Ortsschild 40, Titel 57. Diese Größen fallen beim Faktor 1,75 auf ganze Gerätepixel je Schriftpixel (3, 4, 5, 7, 10).
Kantenglättung bleibt an, damit die Schrift auf anderen Geräten nicht ausfranst. `UI.schrift_fuer` wählt nur noch aus
diesen Größen; passt ein Wort auch in der kleinsten nicht, bricht es um. Das Anti-Ziel „nirgends kleiner als 20“
gilt für Fließtext und Knöpfe; die winzige Größe ersetzt die bisherigen 15–18 in den Fächern.
Text auf Blech bekommt einen Schatten von einem Oberflächen-Pixel nach unten rechts; Text in Mulden keinen.
*(Größen: Entscheidung des Entwicklers)* Die Schablonenschrift
Saira Stencil One und ihr Lizenztext entfallen; der Lizenztext von Jersey 10 tritt an ihre Stelle.

### Werte

Sechs Sinnbilder (9×9 Oberflächen-Pixel, direkt auf dem Blech; nach Rückmeldung des Spielers neu gezeichnet): Herz, Blitz, Brot, Tropfen, Flamme, Strahlenzeichen.
Daneben der Balken in einer Mulde, durch dunkle Striche alle 6 Oberflächen-Pixel in Segmente geteilt (der Füllstand
endet stufenlos, nicht segmentweise), in der bisherigen Farbe des Werts. Die Zahl bleibt wie heute als eigenes Feld
rechts neben dem Balken; das Wort („Leben“) entfällt zugunsten des Sinnbilds. Anordnung wie heute: zwei Spalten,
drei Zeilen. Zustände (Blutung, Krank, …) bleiben als Text darunter.

### Bildschirme

- **Raid/Kampf:** Die Bühne bleibt 720×400 im 4er-Raster; ein Blechrahmen von 2 Oberflächen-Pixeln liegt **über**
  ihrem Rand (auf breiten Geräten um die mittige Bühne). Das Ortsschild ersetzt die bisherige Namenszeile der Bühne
  (`_kopfzeile`): Es zeigt, was diese zeigte (Ortsname, im Kampf/Ereignis deren Text), sitzt mittig auf dem unteren
  Bühnenrand und ragt höchstens 5 Oberflächen-Pixel darunter hinaus. Die obere Zeile mit Sektion, Tiefe, Tag und
  Uhrzeit bleibt. Fenster unter der Bühne beginnen unterhalb des Schilds. Darunter Werte auf Blech, Ereignistext in
  einer Mulde, „Weiter“ als Hauptknopf. Die Reihenfolge der Bedienelemente bleibt wie heute („Weiter“ ganz unten am
  Daumen) – die Probe weicht hier ab. Kampf- und Ereignisfenster sind Blech mit Mulde.
- **Inventar, Lager, Beute:** Raster aus Fächern auf Blech; Detailbereich als Mulde.
- **Händler:** Kopf mit Figur auf Blech; Karten sind Knöpfe mit Fach für das Bild.
- **Basis, Auswahl, Erstellung, Perks, Ergebnis, Menü:** dieselben Bausteine; je ein Hauptknopf.
- **Fenster:** Blech mit Nieten über abgedunkeltem Hintergrund.

## Schnellfächer

Vom Spieler nach der Probe gewünscht („Die Schnellfächer sind schon geil“). Die Einzelheiten sind Vorschlag des
Entwicklers:

- **Was:** sechs Fächer in einer Reihe auf dem Raid-Bildschirm, zwischen Protokoll und Knopfreihe. Jedes Fach ist an
  eine Gegenstandsart gebunden (nur Essen, Trinken, Medizin) und zeigt Bild und Gesamtmenge im Rucksack.
- **Tippen auf ein belegtes Fach** benutzt ein Stück – genau wie „Benutzen“ im Rucksack, mit derselben Protokollzeile
  und derselben Meldung „Das würde gerade nichts bringen.“, wenn es nichts brächte (dann wird nichts verbraucht).
- **Im Kampf** steht dieselbe Reihe im Kampffenster; ein Tipp kostet wie bisher die Runde (Aktion „item“) und hält
  den Auto-Kampf an.
- **Menge 0:** Das Fach bleibt zugewiesen und wird ausgegraut; es füllt sich wieder, sobald man die Art findet.
- **Tippen auf ein leeres Fach** öffnet den Rucksack.
- **Zuweisen:** im Rucksack bei Essen, Trinken und Medizin die Aktion „Auf Schnellfach legen“ (erstes freies Fach;
  sind alle belegt: Meldung) bzw. „Vom Schnellfach nehmen“.
- **Start:** Ein neuer Charakter bekommt die verbrauchbaren Gegenstände seiner Starttasche der Reihe nach zugewiesen.
  Bestehende Spielstände ebenso beim Laden (Migration auf Spielstand-Version 3), damit die Reihe nicht leer beginnt.
- **Speichern:** `Charakter.schnell` (sechs Kennungen, leer = "") im Spielstand.
- In Ereignisfenstern erscheint die Reihe nicht; dort bleibt der Rucksack.

## Dem Bauenden überlassen

- Genaue Pixelmaße der Rahmenränder, Dichte der Abnutzung, Lage der Nieten – solange es der Probe entspricht.
- Welcher Knopf je Bildschirm der Hauptknopf ist, wo es nicht offensichtlich ist.
- Ob Rollbalken und Fortschrittsbalken eigene Bilder brauchen oder gezeichnet bleiben.
- Anpassung von Abständen, wenn ein Bildschirm durch die neuen Schriftgrößen nicht mehr passt.

## Prüfung

- Tests, die das heutige Aussehen festschreiben (z. B. `StyleBoxFlat`, `titel_schrift`, `SCHRIFT_MINDEST`), dürfen an
  das neue angepasst werden; Tests für Verhalten und Layout nicht.
- Tests: Die Schrift enthält jedes Zeichen aus `data/*.json` und den Texten im Code; das Theme nutzt die neuen Bilder;
  alle vorhandenen Layout-Tests bleiben grün; der Lizenztext ist im Export-Filter.
- Bildschirmfotos aller Bildschirme aus dem Codespace gehen dem Spieler vor dem Einbau der letzten Schritte zu.
- Auf dem Gerät prüft der Spieler: Lesbarkeit der Schrift, Erkennbarkeit der Sinnbilder, Bildrate.
