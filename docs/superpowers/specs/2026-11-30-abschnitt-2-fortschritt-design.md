# SEVEN: EXCLUSION ZONE – Abschnitt 2: Fortschritt (Entwurf)

Ergänzt den Hauptentwurf `2026-11-30-schritt-survival-design.md`. Wo dieser Nachtrag nichts sagt, gilt der Hauptentwurf.
Quellen des Spielers: `docs/spiel/perks.md` (Perk-System 1.0) und `docs/welt/sektionen.md` (Welt).

## 1. Absicht

Der Spieler hat an seinem Vorbild am meisten gestört, dass **Leveln nichts brachte**. Abschnitt 2 macht den
Charakter über viele Raids hinweg spürbar stärker und gibt ihm Gründe, tiefer zu gehen:
Level mit Perks, Geld mit Händlern, zwei neue Sektionen.

## 2. Ziele, Nicht-Ziele, Anti-Ziele

**Ziele**
- Jeder Level-Aufstieg ist ein Ereignis: Man sieht, was sich geändert hat, und trifft eine Entscheidung (Perk).
- Die ersten Level kommen schnell (nach ein bis zwei Raids), spätere nach drei bis fünf Raids.
- Alle Perks sind langfristig erreichbar; keine künstliche Obergrenze.
- Beute hat einen zweiten Nutzen: verkaufen und dafür Gezieltes kaufen.
- Zwei neue Sektionen mit eigenem Charakter und höherer Gefahr.
- Erfahrung kommt aus vielen Quellen, nicht nur aus Schritten und Kämpfen.

**Nicht-Ziele (kommen später)**
- Basis-Gebäude, Werkbank, Basteln, Reparieren, Aufsätze, Funkstation und Helfer (Abschnitt 3).
- Quests, Händler-Rang, Karma-Wirkung, Artefakte (Abschnitt 4).
- Grafik und Ton (Abschnitt 5). Die Bildschirme bleiben Platzhalter wie bisher.
- Die Sektionen 04 bis 01.

**Anti-Ziele**
- Ein Perk, den man kaufen kann, der aber nichts bewirkt.
- Ein Perk oder eine Kombination, die Schaden, Überfälle oder den Tod ganz ausschließt.
- Eine Erfahrungskurve, die sich wie eine Mauer anfühlt.
- Erfahrung, die man ohne Risiko durch Wiederholen in der Basis sammeln kann.
- Der Auto-Kampf verliert durch Perks seine Sicherung.

## 3. Rahmen

- Alles aus dem Hauptentwurf: hochkant, ein Finger, Daten in JSON, Regeln in `core/`, jeder Zustand speicherbar.
- **Spielstände aus Abschnitt 1 müssen weiter laden.** Die Umstellung ist versionsbasiert und getestet.
- Verbindliche Balance-Regeln aus `docs/spiel/perks.md` Abschnitt 4 (keine Freischaltgrenze, Pech-Schutz für
  Quests bleibt unberührt, keine absolute Sicherheit, Obergrenzen für kombinierte Effekte, Kampf bleibt
  spielergesteuert, Grundregeln bleiben).
- Technische Anforderungen aus `docs/spiel/perks.md` Abschnitt 5 (datengetrieben, zentral verrechnet).

## 4. Wege, die erwogen wurden

**A. Perk-Abfragen an jeder Stelle im Code** (`if c.hat_perk("zaeh")` in Hunger, Kampf, Beute …).
Schnell geschrieben, aber Boni werden leicht doppelt angewendet, Obergrenzen sind nirgends durchsetzbar, und
die Vorteile der Startpakete wären ein zweites, paralleles System.

**B. Eine zentrale Boni-Rechnung (gewählt).** Perks und Paket-Vorteile sind Daten, die benannte Boni liefern
(zum Beispiel `fluchtchance +8`). Eine einzige Stelle addiert alle Quellen, wendet die Obergrenze an und gibt
den fertigen Wert zurück. Die Regeln fragen nur noch „wie groß ist der Bonus X für diesen Charakter?“.
Erfüllt die Forderungen des Spielers (zentral, nachvollziehbar, ohne Umbau anpassbar) und lässt sich pro Bonus testen.

**C. Fertige Charakterwerte beim Laden ausrechnen und speichern.** Spart Rechenzeit, die hier keine Rolle
spielt, und macht Spielstände von Balance-Zahlen abhängig. Verworfen.

Der Spieler hat das Wie dem Erbauer überlassen; B ist die Wahl des Erbauers.

## 5. Level und Erfahrung

### 5.1 Level
- Jedes Level gibt wie bisher +1 kg Tragkraft, dazu **+2 maximales Leben** und **1 Perkpunkt**.
- Die Erfahrungskurve wird neu gelegt. Die alte Formel (Level 5 = 800 Erfahrung) ist für 70 Perkpunkte unbrauchbar.
  Die genaue Formel legt der Erbauer per Simulation fest. Maßstab: Level 2 nach dem ersten erfolgreichen Raid,
  Level 5 nach etwa fünf bis sieben Raids, danach drei bis fünf Raids pro Level in der jeweils passenden Sektion.
- Erfahrung wird wie bisher erst am Ende des Raids gutgeschrieben (Heimkehr voll, Tod die Hälfte).
  Ein Aufstieg passiert also immer beim Ergebnis-Bildschirm.
- **Aufstiegs-Anzeige:** Der Ergebnis-Bildschirm zeigt bei einem Aufstieg deutlich „Level X“, was dazukam
  (Tragkraft, Leben, Perkpunkte, eventuell eine neue Sektion oder neue Händlerware) und einen Knopf zu den Perks.

### 5.2 Woher Erfahrung kommt
Bestehend: Schritte in neuer Tiefe, Kämpfe, Funde, Verstecke, Orte, Ereignisse, Hilfe für Überlebende.

Neu in Abschnitt 2:
- **Heimkehr-Bonus:** Wer lebend zurückkommt, bekommt Erfahrung nach der erreichten Tiefe. Belohnt das Umkehren zur rechten Zeit.
- **Erstes Mal** (je Charakter einmalig, deutlich mehr als der Normalfall):
  einen Schauplatz zum ersten Mal betreten, eine Gegnerart zum ersten Mal besiegen, ein Dokument zum ersten
  Mal finden (zählt beim Aufnehmen im Raid, damit Erfahrung nur am Raid-Ende gutgeschrieben wird), eine Sektion zum ersten Mal betreten, eine Tiefen-Marke (10, 20, 30 …) in einer Sektion zum ersten Mal erreichen.
- **Tiefere Sektionen** geben für dieselbe Tat mehr Erfahrung als Kaiserfeld.
- Der harte Modus multipliziert weiterhin alles mit 1,25.

Vorgesehen für später, damit das Datenmodell es schon trägt:
- Abschnitt 3: etwas **zum ersten Mal herstellen** (viel), jedes weitere Herstellen (wenig); ein Gebäude bauen oder ausbauen.
- Abschnitt 4: Quests (die größte Einzelquelle), ein Artefakt bergen.

Kein Handel, kein Schlafen und kein Lagern gibt Erfahrung (Anti-Ziel: risikoloses Sammeln).

## 6. Perks

### 6.1 Umfang
- Quelle ist `docs/spiel/perks.md`. **„Guter Schlaf“ entfällt** (Entscheidung des Spielers); Schlafen heilt weiter voll.
  Es bleiben **35 Perks mit je zwei Stufen = 70 Perkpunkte**.
- Stufe 1 kostet 1 Punkt, Stufe 2 einen weiteren und setzt Stufe 1 voraus. Keine Klassenbindung, keine Bäume.
- Die Zahlen des Spielers gelten unverändert als Startwerte.
- **29 Perks wirken in Abschnitt 2.** Sechs brauchen ein System aus Abschnitt 3 und sind sichtbar, aber
  ausgegraut und nicht kaufbar („kommt mit der Werkbank“ / „kommt mit der Funkstation“):
  Waffenwart, Improvisationstalent, Werkzeugprofi, Werkstattmeister, Organisator, Funkexperte.

### 6.2 Festgelegte Auslegungen (vom Spieler bestätigt)
| Perk | Regel |
|---|---|
| Schnelllader | 15 % / 30 % Chance, dass Nachladen die Runde nicht kostet (die Gegner sind dann nicht am Zug). |
| Wachsam | Fallen an Verstecken werden zu 75 % / 100 % bemerkt (ohne Perk 50 %). Ein Überfall verliert zu 50 % / 100 % seinen Erstschlag. |
| Jägerblick | 10 % / 20 % Chance, Tiere vor der Begegnung zu bemerken: Der Spieler darf ausweichen oder den Kampf mit einem freien ersten Zug beginnen. |
| Robuster Körper | Schaden durch Blutung, Krankheit und Vergiftung 10 % / 20 % geringer. |
| Feldscher | Medizin heilt 15 % / 30 % mehr Leben. |
| Erste Hilfe | 15 % / 30 % Chance, dass ein Verband oder einfaches Heilmittel beim Benutzen nicht verbraucht wird. Welche Gegenstände „einfach“ sind, steht in den Gegenstandsdaten. |

### 6.3 Auslegungen des Erbauers für die übrigen
- Prozentangaben zu Chancen, die das Dokument „Prozentpunkte“ nennt, werden addiert; alle anderen
  Prozentangaben sind relativ (Spürnase: Kleinfund-Chance × 1,1 / 1,2).
- Schlossknacker: +15 / +30 Prozentpunkte auf den Dietrich.
- Resteverwerter: Bei einem Materialfund 15 % / 30 % Chance auf ein zusätzliches Stück.
- Platzsparend: Das Gesamtgewicht des Getragenen zählt 5 % / 10 % weniger.
- Guter Kontakt: Die Händler brauchen 10 % / 20 % weniger Raid-Zeit bis zum Auffüllen.
- Ortskenntnis (vom Spieler bestätigt; es gibt keine Fundchance an Orten, Durchsuchen findet immer etwas):
  10 % / 20 % Chance auf einen zusätzlichen Beutewurf beim Durchsuchen eines Schauplatzes.
- Wetterfest (vom Spieler bestätigt; Wärme läuft auf einen Zielwert zu): Der Abzug durch Kälte, Regen und Nacht auf den
  Zielwert der Wärme ist 15 % / 30 % kleiner.
- Wachsam Stufe 2 nimmt dem Überfall den Erstschlag, nicht die Begegnung (Regel 4.3: keine absolute Sicherheit).

### 6.4 Obergrenzen (Regel 4.4)
Die zentrale Boni-Rechnung führt alle Quellen zusammen (Perks, Paket-Vorteile, später Ausrüstung und Gebäude)
und begrenzt das Ergebnis:
- Aufschläge in Prozentpunkten (Flucht, Treffer, Dietrich) werden addiert.
- Senkungen (Verbrauch, Schaden, Strahlung, Abnutzung, Preise) werden **multipliziert**, nicht addiert. So wirkt
  jeder Perk auch dann noch, wenn ein Paket-Vorteil schon viel senkt (Forscher mit halber Strahlung plus
  Strahlenkundig Stufe 2 = 0,5 × 0,8 = 40 % der Dosis). Bestehende Paket-Werte bleiben unverändert.
- Grenzen: Fluchtchance höchstens 90 %, Trefferchance höchstens 95 %, gesamte Schadensminderung
  (Rüstung, Rüstungsexperte, Deckungssucher) höchstens 70 %, Verbrauch von Hunger, Durst und Energie nie unter
  50 %, Strahlung nie unter 30 % des Grundwerts.
Unverschuldeter Schaden lässt weiterhin mindestens 1 Leben.

### 6.5 Auto-Kampf
Die Sicherung des Auto-Kampfs rechnet mit denselben Schadenswerten wie der Kampf selbst. Schadensminderung
durch Perks fließt also auch in die Prüfung „nächster Treffer tödlich?“ ein; die Massensimulation
(kein Tod bei laufendem Auto) läuft zusätzlich mit zufälligen Perk-Kombinationen.

### 6.6 Bedienung
- **Perk-Bildschirm in der Basis**, erreichbar über einen Knopf „Perks“ (zeigt freie Punkte an).
  Sechs Kategorien als Abschnitte in der Reihenfolge des Dokuments. Jeder Perk zeigt beide Stufen mit Effekt,
  Kosten und Zustand (gekauft / kaufbar / braucht Stufe 1 / kommt später).
- Kaufen mit Rückfrage; ein Kauf ist endgültig.
- Perks lassen sich nur in der Basis kaufen, nicht im Raid.
- Charaktere aus Abschnitt 1 bekommen beim ersten Laden Perkpunkte für ihr Level nach der neuen Kurve.

### 6.7 Paket-Vorteile
Die Vorteile der Startpakete laufen über dieselbe Boni-Rechnung. Der Schmuggler-Vorteil „bessere
Händlerpreise“ wirkt ab jetzt und verliert seinen Hinweis „wirkt erst ab einer späteren Version“.

## 7. Geld und Händler

- **Geld ist ein Gegenstand** („Bargeld“, gibt es schon im Schmuggler-Paket). Es stapelt hoch, wiegt fast
  nichts, hat keine Herkunft-Markierung und folgt den normalen Todesregeln: Im Raid gefundenes Geld ist beim
  Tod weg. Beim Handel zählt das Bargeld aus Rucksack und Lager zusammen.
- **Drei Händler in der Basis** (Hauptentwurf 5.9): Krämer (Essen, Trinken, etwas Munition),
  Arzt (Medizin, Rucksäcke), Waffenmeister (Waffen, Rüstung, Munition). Aufsätze verkauft er erst ab
  Abschnitt 3, weil man sie vorher nicht anbringen kann; aus demselben Grund fallen in Abschnitt 2 auch keine
  Aufsätze als Beute.
- **Kaufen:** Jeder Händler hat ein begrenztes Angebot mit Stückzahlen. Es füllt sich nur durch
  **im Raid verbrachte Zeit** wieder auf (Richtwert: etwa nach jedem zweiten Raid). Schlafen in der Basis füllt
  nichts auf, sonst wäre das begrenzte Angebot mit zwei Tipps umgangen.
- **Angebot wächst mit dem Level** des Charakters: Bessere Ware erscheint ab bestimmten Leveln. Das gibt dem
  Leveln einen zweiten spürbaren Effekt.
- **Verkaufen:** Jeder Händler kauft alles, zahlt aber für seine eigenen Warengruppen am besten. Der
  Verkaufspreis liegt immer deutlich unter dem Kaufpreis (kein Gewinn durch Hin-und-her-Handeln) und sinkt mit
  schlechtem Zustand. Vor dem Verkauf steht der Preis da; ein Raidfund wird beim Verkauf als solcher angezeigt.
- Gekauftes ist kein Raidfund.
- Preise entstehen aus dem `wert` der Gegenstände; Feilscher, Schrottkenner und der Schmuggler-Vorteil wirken
  über die Boni-Rechnung.
- Händler-Rang und Aufträge kommen in Abschnitt 4.
- Kaiserfeld und die neuen Sektionen lassen Bargeld als Beute fallen (Wohnungen, Leichen, Kassen).

## 8. Neue Sektionen

- **06 Kaltwasser** (Gefahr 2/7) und **05 Stellwerk** (Gefahr 3/7), jeweils als eigene Datendatei wie Kaiserfeld,
  mit den Schauplätzen, Gegnern, Beute-Schwerpunkten und besonderen Ereignissen aus `docs/welt/sektionen.md`.
  - Kaltwasser: 7 Schauplätze, 6 besondere Ereignisse. Der Mensch bleibt die Hauptgefahr; vereinzelt Infizierte,
    selten ein erster Mutant. Mehr Regen und Nebel, also mehr Wärmeverlust.
  - Stellwerk: 8 Schauplätze, 7 besondere Ereignisse. Organisierte Gruppen treten regelmäßig und zu mehreren auf;
    Scharfschützen als eigene Gegnerart; Infizierte regelmäßig, einzelne Mutanten.
- Neue Gegnerarten und Gegenstände (bessere Westen, einfache Gewehre, Ersatzteile, Elektronik, seltene Munition; keine Aufsätze)
  entstehen als Daten; neue Kampfmechaniken nur, wo eine Gegnerart sie braucht, und dann so einfach wie möglich.
- **Freischaltung über das Level** (Hauptentwurf, Abschnitt 8): Kaltwasser und Stellwerk öffnen sich ab je einem
  Level, das der Erbauer mit der Kurve festlegt (Richtwert Level 3 und Level 6). Gesperrte Sektionen stehen in der
  Liste mit ihrer Bedingung.
- Die Questideen aus der Weltbeschreibung werden nicht gebaut (Abschnitt 4). Ereignisse, die später eine Quest
  tragen, werden so angelegt, dass sie ohne Quest sinnvoll sind.
- Der Weg in eine tiefere Sektion beginnt wie bisher in der Basis; es gibt keinen Durchmarsch durch die äußeren.

## 9. Speichern

- Spielstand-Version 2. Neu am Charakter: gekaufte Perks, freie Perkpunkte, Listen für „erstes Mal“,
  Händler-Bestände und deren Auffüllzeit.
- Ein Stand der Version 1 wird beim Laden umgestellt: Erfahrung bleibt, Level und Perkpunkte ergeben sich aus der
  neuen Kurve, Listen und Bestände beginnen leer bzw. frisch.
- Ein Stand aus einer neueren Version wird wie bisher nicht angetastet.

## 10. Prüfung

- Jeder der 29 wirksamen Perks hat einen Test, der den Effekt an der betroffenen Regel misst (nicht am Bonuswert).
- Obergrenzen sind mit allen Perks auf Stufe 2 getestet.
- Simulation: Raids pro Level über die ersten zehn Level; Heimkehr-Quoten je Sektion mit passendem Level;
  kein Tod im Auto-Kampf mit zufälligen Perks; kein Geldgewinn durch Kaufen und Verkaufen.
- Umstellung eines echten Abschnitt-1-Spielstands als Test.

## 11. Dem Erbauer überlassen

- Alle genauen Zahlen, soweit nicht vom Spieler vorgegeben: Kurve, Erfahrungswerte, Preise, Bestände, Freischalt-Level.
- Namen und Texte der neuen Gegner, Gegenstände, Schauplätze und Ereignisse (deutsch, kurz, im Ton der Welt).
- Aufbau der Dateien und Bildschirme.
