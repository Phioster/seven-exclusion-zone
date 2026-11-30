# Abschnitt 3 „Bild“ – Entwurf

Stand: 30.11.2026. Baut auf Version 0.2.0 auf. Stilvorgabe: `docs/grafik/stimmung.md`, Abschnitt „Freigegebener Stil“.

## 1. Absicht

Der Spieler will das Spiel nicht mehr anspielen, solange es nur aus Text besteht. Ohne sein Anspielen
bleibt das Spielgefühl ungeprüft, denn Simulationen messen Balance und Fehler, aber keinen Spaß.
Deshalb wird die Grafik vorgezogen. Die bisherigen Abschnitte 3 (Basis, Werkbank) und 4 (Aufträge,
Karma, Artefakte) rücken auf 4 und 5 und entstehen gleich im neuen Aussehen. Ton kommt danach.

**Erfolg heißt:** Der Spieler öffnet die App und spielt freiwillig mehrere Raids, weil es nach einem
Spiel aussieht. Jeder Schritt zeigt, wo er ist, bei welchem Licht und Wetter, und wer ihm gegenübersteht.

## 2. Ziele, Nicht-Ziele, Anti-Ziele

**Ziele**
1. Raid-Bildschirm mit Schauplatzbild, Spielfigur, Gegnern, Tageszeit und Wetter.
2. Inventar als Raster mit Bildern statt Liste, im Raid, im Lager, beim Beute-Fenster und beim Händler.
3. Charakter-Erstellung mit Figur und Tasche auf einen Blick.
4. Einheitliche Oberfläche (Rahmen, Knöpfe, Schrift) auf allen Bildschirmen und ein App-Symbol.
5. Bild für jeden vorhandenen Schauplatz (21), Gegner (10), Gegenstand (85) und jedes Startpaket (8).

**Nicht-Ziele**
- Keine neuen Spielregeln. Kein Wert, keine Wahrscheinlichkeit ändert sich.
- Keine Lauf- oder Kampfanimationen der Figuren (nur Einblenden, leichtes Wippen, Treffer-Blinken).
- Angelegte Ausrüstung verändert das Bild der Figur nicht.
- Keine Karte, kein freies Herumlaufen. Kein Ton.

**Anti-Ziele**
- Das Bild darf nie etwas anderes zeigen als der Spielzustand (Tag im Bild, Nacht im Text).
- Der Text und die Knöpfe dürfen nicht kleiner oder schwerer erreichbar werden als heute.
- Das Spiel darf auf dem Handy nicht ruckeln und Auto-Kampf und schnelle Schritte nicht ausbremsen.
- Kein Bild im Spiel, das der Spieler nicht vorher als Vorschau freigegeben hat.

## 3. Randbedingungen

- Godot 4.7.2, Renderer `gl_compatibility`, Hochformat, logische Breite 720.
- Bilder entstehen mit PixelLab (Abo, 2000 Bilder im Monat). Erwarteter Bedarf: etwa 150 Bilder plus Fehlversuche.
- Schweres Rechnen nicht auf dem Handy: Import, Tests und Bildschirmfotos laufen im Codespace oder bei GitHub.
- Keine roten Läufe bei GitHub. APK per `adb install -r`, App nicht starten.
- Das Moodboard bleibt lokal. Im Repo liegen nur selbst erzeugte Bilder.
- Schrift: nur frei lizenzierte Schriften (OFL) mit Umlauten und ß; der vorhandene Zeichen-Test gilt weiter.

## 4. Wege

**A – Bühne aus Schichten (gewählt).** Pro Schauplatz ein Hintergrundbild. Figur und Gegner liegen als
eigene Bilder darüber. Tageszeit und Wetter färbt das Spiel selbst (Farbschicht, ziehender Nebel, Regen).
Vorteil: ein Bild pro Schauplatz reicht für jede Tageszeit und jedes Wetter, Gegner lassen sich frei
kombinieren, das Bild stimmt immer mit dem Spielzustand überein. Nachteil: Figur und Hintergrund müssen
in Größe und Farbe zusammenpassen.

**B – Fertige Einzelbilder je Ereignis.** Für jede Lage ein gemaltes Gesamtbild. Sieht einzeln am
besten aus, braucht aber ein Vielfaches an Bildern (Ort × Tageszeit × Wetter × Gegner) und kann den
Spielzustand nie genau treffen. Verworfen.

**C – Kachelkarte von oben.** Wäre ein anderes Spiel und widerspricht dem Schritt-Prinzip. Verworfen.

Der Spieler hat das Wie abgegeben; Weg A ist die Entscheidung des Entwicklers. Die Skizze mit diesem
Aufbau (Bild oben, Werte, Text, Knöpfe) hat der Spieler gesehen und nicht beanstandet.

## 5. Vom Spieler entschieden

- Grafik kommt vor den restlichen Abschnitten.
- Stil: grob, düster, feste dunkle Palette; freigegebene Proben siehe `docs/grafik/proben/`.
- Figur von hinten mit Kapuze und Rucksack; der feindselige Hund aus Runde 3 passt.
- Inventar als echtes Raster; im Beute-Fenster müssen Gefundenes und Eigenes klar getrennt sein.
- Charakter-Erstellung: Text ohne Rollen, Figur daneben, Tasche mit den Start-Gegenständen als Bilder.
- Raidfunde bleiben gekennzeichnet (außer Medizin, Munition, Geld).

## 6. Entwurf (Entscheidungen des Entwicklers)

### 6.1 Bildmaße und Ablage
- Einheitliche Pixelgröße 4 (ein Bildpixel = 4 logische Punkte), Filter „nearest“, keine Mipmaps.
- Schauplatz 180×100 → 720×400. Figur und Gegner 48×64 (große Gegner bis 64×64). Gegenstand 32×32.
- Ablage nach Kennung: `assets/orte/<id>.png`, `assets/gegner/<id>.png`, `assets/items/<id>.png`,
  `assets/figuren/<paket>.png`, `assets/ui/…`, `assets/effekte/…`. Dazu je Sektion ein Wegbild
  `assets/orte/weg_<nr>.png` (zweistellig wie die Sektionsdateien: 05, 06, 07) für Schritte ohne Schauplatz und `assets/orte/basis.png` für den Keller.
- Ein Nachschlage-Dienst `Bilder` liefert zur Kennung das Bild; fehlt eines, kommt ein neutrales
  Ersatzbild, damit neue Daten das Spiel nie abstürzen lassen. Ein Test meldet jedes fehlende Bild.

### 6.2 Raid-Bildschirm
- Oben die Bühne (720×400), randlos über die volle Breite (außerhalb des 24er-Rands der übrigen
  Oberfläche; auf breiteren Geräten mittig, die Seiten in der dunkelsten Palettenfarbe).
- Hintergrund, Figur links von hinten, bis zu drei Gegner rechts (mehr gibt es im Spiel nicht),
  gestaffelt und leicht überlappend. Welche Gegner 64 breit sind, steht in einer Tabelle im Bilder-Dienst.
  Besiegte Gegner verschwinden.
- **Welches Bild gilt:** Der Raid bekommt ein reines Anzeigefeld für den aktuellen Schauplatz. Es wird
  beim Betreten eines Schauplatzes gesetzt, bleibt für Beute und Kampf an diesem Ort bestehen und wird
  beim nächsten Schritt geleert; dann gilt das Wegbild der Sektion. Das Feld wird mitgespeichert und
  beeinflusst keine Regel.
- Darunter Werte, Protokolltext, Knöpfe. Die sechs Werte-Balken stehen zweispaltig, damit das
  Protokoll etwa so viele Zeilen behält wie heute (Richtwert: mindestens 9 Zeilen auf 720×1280).
  Sektion, Schauplatz und Tiefe stehen als Schrift auf dem oberen Bildrand.
- **Kampf:** Das Kampffenster wird umgebaut. Es deckt die Bühne nicht mehr ab und dunkelt sie nicht ab.
  Die Lebensbalken der Gegner sitzen über ihren Bildern auf der Bühne, das Antippen eines Gegners wählt
  das Ziel. Unter der Bühne stehen eigener Zustand, Waffe, ein kurzes Kampfprotokoll und die bisherigen
  Knöpfe. Ereignis- und Beute-Fenster lassen die Bühne ebenfalls frei. Das ist ein eigener Schritt im Plan.
- **Licht:** Farbschicht nach Uhrzeit in vier Stufen, weich überblendet. „Nacht“ folgt genau
  `SchrittRegeln.ist_nacht` (21 bis 6 Uhr); Morgen 6 bis 8 Uhr und Dämmerung 19 bis 21 Uhr liegen im Tag.
- **Wetter (alle vier Arten des Spiels):** klar ohne Schicht; Regen als fallende Striche; Nebel als zwei
  langsam ziehende Schichten; Kälte als kalter Blaustich mit Reif an den Bildrändern.
- **Strahlung:** Ab dem Wert, ab dem der Zustand „Strahlenkrank“ gilt (60), liegt ein leichtes Rauschen
  und ein grünlicher Stich über dem Bild.
- **Bewegung:** Bei jedem Schritt blendet die Bühne kurz über (höchstens 0,2 Sekunden); im Auto-Kampf
  und bei schnellem Tippen wird übersprungen. Ein Treffer lässt das getroffene Bild kurz aufblitzen.
- In den Einstellungen kommt ein neuer Schalter „Bewegte Effekte“ (Nebel und Regen stehen sonst still).

### 6.3 Inventar als Raster
- Fächer 128×128 mit Bild, Menge unten rechts, Zustand als schmaler Balken, Raidfund als kleine Ecke.
  Fünf Fächer pro Zeile. Die Zahl der Fächer entspricht den Plätzen des Rucksacks (8 bis 28), leere
  bleiben sichtbar. Raster dürfen rollen; das Lagerraster wächst mit, wenn mehr als 30 Stapel darin liegen.
- Antippen öffnet unten ein Feld mit Name, Beschreibung, Gewicht, bei Waffen Magazinstand und Aufsätzen,
  und den bisherigen Aktionen. Im Kampf zeigt das Raster wie heute nur Essen, Trinken und Medizin.
- Ausrüstung: Figur in der Mitte, drumherum die Plätze (Waffe, Nahkampf, Kopf, Körper, Rucksack).
- **Beute-Fenster:** oben „Gefunden“ als eigenes Raster mit grünem Rand, darunter getrennt „Dein Rucksack“.
  Antippen nimmt mit, wie heute. **Lager:** zwei Raster untereinander, Lager blau gerahmt.
- **Händler:** Angebot und eigene Sachen als Raster, Preise unter dem Bild; Rückfragen bleiben.
- Gewicht und Plätze stehen als Balken über dem Raster.

### 6.4 Charakter-Erstellung
- Oben die acht Pakete als zwei Reihen zu vier kleinen Figuren (Pixelgröße 2). Das gewählte Paket:
  links die Figur groß, rechts Name, Kurztext und Vor- und Nachteile, darunter die Tasche als Raster
  mit kleineren Fächern (96, sieben pro Zeile). Sie zeigt wie heute alles, was das Paket mitbringt,
  auch Angelegtes und Aufsätze (bis zu 14 Bilder).
- Alles passt ohne Rollen auf einen Bildschirm ab 720×1280.

### 6.5 Übrige Bildschirme
- Basis: Kellerbild oben, darunter die Knöpfe. Charakterauswahl: Figur des Pakets je Platz.
- Ergebnis, Perks, Sektionswahl: neues Aussehen, Aufbau bleibt. Sektionswahl zeigt je Sektion ihr Wegbild.

### 6.6 Aussehen der Oberfläche
- Ein gemeinsames Thema: dunkle Flächen aus der Palette, Rahmen wie abgenutzte Blechschilder,
  Knöpfe mit sichtbarem Gedrückt-Zustand, Warnrot nur für Gefahr, Gelb für Hinweise.
- Überschriften in einer Schablonen- oder Pixelschrift, Fließtext in einer gut lesbaren Schrift in
  heutiger Größe. Die Schriftwahl wird dem Spieler als Vorschau gezeigt.
- App-Symbol: die 7 als Schablonenzeichen auf einem Warnschild.

### 6.7 Vorschau und Freigabe
Bilder werden in Stapeln erzeugt und jeweils als Blatt gezeigt, erst nach Freigabe eingebaut:
1. Schauplätze Kaiserfeld und Basis. 2. Schauplätze Kaltwasser und Stellwerk. 3. Gegner und acht Figuren.
4. Gegenstände (drei Blätter). 5. Oberfläche: Bildschirmfotos der fertigen Bildschirme und App-Symbol.
Bildschirmfotos entstehen im Codespace aus dem echten Spiel; gelingt das dort nicht, als gezeichnete Skizze.
Einzelne abgelehnte Bilder werden neu erzeugt, ohne den Stapel aufzuhalten.

### 6.8 Prüfung
- Test: zu jeder Kennung in Orten, Gegnern, Gegenständen und Paketen existiert ein Bild im richtigen Maß.
- Test: das Bild der Bühne folgt dem Zustand (Schauplatz, Tageszeit, Wetter, lebende Gegner).
- Test: Raster zeigt genau die Stapel des Inventars, Beute-Fenster trennt Gefundenes und Eigenes,
  alle bisherigen Aktionen bleiben erreichbar. Die vorhandenen Oberflächen-Tests werden angepasst, nicht gelöscht.
- Test: auf 720×1280 und auf einem schmalen 9:20-Format ragt nichts aus dem Bildschirm.
- Simulationen und alle bisherigen Regel-Tests bleiben unverändert grün.

## 7. Dem Umsetzer überlassen
- Genaue Höhenaufteilung des Raid- und des Kampfbildschirms; sie wird über Bildschirmfotos freigegeben.
- Technik der Farbschicht und der Wetterschichten (Shader oder einfache Überlagerung).
- Genaue Beschreibungen für die Bilderzeugung je Kennung.
- Reihenfolge der Bildschirme im Plan; empfohlen: Bilder-Dienst, Bühne, Raster, Erstellung, Rest, Thema.

## 8. Reihenfolge danach
Abschnitt 4: Basis-Gebäude, Werkbank, Herstellen, Reparieren, Funkstation. Abschnitt 5: Aufträge, Karma,
Artefakte. Abschnitt 6: Ton.
