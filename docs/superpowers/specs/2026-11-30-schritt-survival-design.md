# SEVEN: EXCLUSION ZONE – Entwurf

Stand: 30.11.2026. Der Name ist englisch; alles andere im Spiel ist deutsch. Unter dem App-Symbol steht „SEVEN“.

## 1. Absicht

Ein Überlebensspiel fürs Handy, das man **hochkant mit einem Finger** spielt. Es gibt keine Karte, die man lernen muss: Man tippt auf „Weiter“, macht damit einen Schritt, und der Zufall entscheidet, was passiert. Vorbild für das Grundgerüst ist das Spielprinzip von Pocket ZONE; dazu kommen Mechaniken im Stil von Mini DayZ 1 (verzahnte Überlebenswerte, Basteln, Perks mit klaren Effekten, Karma) und Mini DayZ 2 (Basis mit Gebäuden, Leute mit Timer losschicken).

Es ist ein **eigenes Spiel**: eigene Welt, eigene Namen, eigene Grafik, eigene Texte. Nichts wird aus den Vorbildern kopiert.

**Warum:** Dem Spieler gefiel an Pocket ZONE die einfache Bedienung im Hochformat. Gestört haben ihn zwei Dinge, die hier ausdrücklich besser werden müssen:
1. Leveln brachte gefühlt nichts.
2. Quest-Gegenstände tauchten einfach nicht auf.

## 2. Ziele, Nicht-Ziele, Anti-Ziele

**Ziele**
- Alles ist mit einem Daumen im Hochformat bedienbar.
- Jedes Level ist spürbar.
- Quest-Gegenstände kommen verlässlich.
- Das Spiel läuft komplett ohne Internet.
- Wird die App mitten im Raid oder Kampf beendet, geht es beim nächsten Start exakt dort weiter.

**Nicht-Ziele (kommen nicht, oder erst viel später)**
- Mehrspieler, Chat, Ranglisten, Cloud-Speicher.
- Eine frei begehbare Karte.
- iOS.

**Anti-Ziele (wäre ein Fehlschlag, selbst wenn es technisch läuft)**
- Werbung oder Käufe im Spiel.
- Wartezeiten, die nur nerven sollen.
- Verlorene Items oder Spielstände durch Fehler.
- Ein Tod im Auto-Kampf, ohne dass der Spieler vorher eingreifen konnte.
- Ein Nachbau eines der Vorbilder.

## 3. Rahmen

- **Technik:** Godot 4 (GDScript), Hochformat, Android. Wahl des Erbauers, vom Spieler bestätigt.
- **Bau:** Nie auf dem Handy. Tests und APK-Bau laufen über GitHub Actions bzw. Codespace. Kein roter CI-Lauf (Tests vor dem Push).
- **Installation:** `adb install -r`, App danach nicht starten.
- **Schlüssel:** Der Signier-Schlüssel liegt nur lokal, nie im Repo.
- **Grafik:** Erst Platzhalter. Echte Pixelgrafik kommt später und wird vor dem Einbau als Vorschau gezeigt und freigegeben.
- **Vorgehen:** Langsam, Schritt für Schritt, testgetrieben, mit Selbstprüfung nach jedem Abschnitt.

## 4. Wege, die erwogen wurden

| Weg | Dafür | Dagegen |
|---|---|---|
| **Godot** (gewählt) | Kann Menüs und Pixelanimation gleich gut; kleine Offline-App; Regeln automatisch testbar; Bau-Kette über GitHub hat beim Vorprojekt funktioniert; kostenlos | Lange Listen brauchen etwas Handarbeit |
| Flutter | Menüs gehen schnell | Animation und Spielgefühl mühsam; Bau-Kette neu |
| Web-App | Am schnellsten gebaut | Spielstände im Browser unsicher; fühlt sich nicht wie ein Spiel an |
| Unity | Verbreitet | Schwer, Cloud-Bau umständlich, Lizenz komplizierter; übertrieben für ein Menüspiel |

Der Spieler hat Godot gewählt.

## 5. Das Spiel

### 5.1 Welt
Eine abgeriegelte fiktive deutsche Industrieregion, sieben Sektionen vom Rand (07) bis zum Zentrum (01). Einzelheiten in Abschnitt 9 und in `docs/welt/sektionen.md`.

### 5.2 Charaktere
- Beim Start: Auswahlbildschirm mit **bis zu 3 Charakteren**. Jeder hat Namen, eigenen Spielstand, eigene Basis.
- Beim Anlegen wählt man **Startpaket** und **Modus** (normal oder hart). Der Modus gilt für diesen Charakter dauerhaft.
- Charaktere lassen sich löschen (mit Rückfrage).

**Acht Startpakete**, jedes mit Vorteil und Nachteil (Zahlen sind Startwerte zum Ausbalancieren):

| Paket | Ausrüstung | Vorteil | Nachteil |
|---|---|---|---|
| Streuner | Pistole, etwas Essen/Wasser, 2 Verbände | keiner – ausgewogen | keiner |
| Sanitäter | Messer, viele Meds | Heilmittel wirken 25 % stärker | kaum Munition, keine Schusswaffe |
| Soldat | Gewehr, leichte Weste | +10 % Trefferchance | kaum Essen und Meds |
| Plünderer | großer Rucksack, Dietriche, schwache Pistole | Schlösser öffnen leichter | schwache Waffe |
| Jäger | Jagdgewehr, Messer | mehr Fleisch und Teile von Tieren/Mutanten | langsames Nachladen, wenig Munition |
| Mechaniker | Werkzeug, Schrott, Rohrwaffe | Reparieren und Basteln kostet weniger | schlechte Waffe |
| Schmuggler | Geld, Pistole mit Schalldämpfer | bessere Händlerpreise, +15 % Fluchtchance | wenig Leben-Reserve (keine Meds) |
| Forscher | Geigerzähler, einfacher Detektor, Antirad | Strahlung baut sich langsamer auf, Artefakte leichter zu finden | nur Messer, weniger Tragkraft |

Der Vorteil eines Pakets bleibt dem Charakter dauerhaft.

### 5.3 Der Raid: Schritt für Schritt
- In der Basis wählt man ein **Gebiet** und geht los. Gebiete haben eine Gefahrenstufe; höhere Stufe = gefährlicher und bessere Beute.
- Der Bildschirm zeigt oben die Szene (Figur, Umgebung, was gerade da ist), darunter Werte, ein Protokoll mit den letzten Ereignissen, und unten groß den Knopf **Weiter**.
- **Ein Tipp = ein Schritt = 10 Minuten Spielzeit.** Hunger, Durst, Wärme usw. laufen pro Schritt.
- **Tiefe:** Jeder Schritt vorwärts erhöht die Tiefe um 1. Mit der Tiefe steigen Gefahr und Beutequalität innerhalb des Gebiets. *(Entscheidung des Erbauers.)*
- **Rückweg:** Der Knopf „Umkehren“ ist immer da. Der Rückweg dauert halb so viele Schritte wie die Tiefe (aufgerundet); auch dabei können Ereignisse kommen, aber seltener und keine neuen Funde. Am Ende ist man in der Basis und die Beute ist sicher. Im Kampf kann man nicht umkehren, nur fliehen. *(Entscheidung des Erbauers – das ersetzt einen Timer und gibt die Frage „noch ein Schritt oder heim?“.)*
- **Tag und Nacht:** Nachts ist es kälter und gefährlicher, dafür sind Artefakte häufiger.

**Was ein Schritt bringen kann** (gewichtete Tabelle je Gebiet, verschoben durch Tiefe und Tageszeit):
- **Nichts Besonderes** – ein kurzer Stimmungstext. Dabei besteht trotzdem eine kleine Chance auf einen Kleinfund (Schrott, eine Patrone, eine Konserve).
- **Fund** – lose Gegenstände.
- **Versteck** – 1–3 Items; kann verschlossen sein (Dietrich + Chance) oder eine Falle haben (mit Hinweis, wenn man aufmerksam ist).
- **Gegner** – Banditen, Mutanten, Infizierte → Kampf.
- **Überlebender** – handeln, helfen, ignorieren, überfallen. Kann feindlich werden. Wirkt auf das Karma.
- **Anomalie** – ausweichen (kostet Zeit), durchgehen (Risiko) oder mit Detektor nach einem Artefakt suchen.
- **Strahlungsfeld** – durch (Dosis) oder herum (kostet Schritte).
- **Entscheidungs-Ereignis** – kurzer Text mit 2–3 Wahlmöglichkeiten.

**Fairness gegen Zufallsfrust:**
- **Pech-Schutz:** Wer lange nichts findet, hat mit jedem leeren Schritt eine höhere Fundchance.
- **Quest-Gegenstände:** Die Quest sagt, wo man suchen muss. Die Chance steigt mit jedem Fehlversuch und ist spätestens nach einer festen, in der Quest genannten Zahl von Versuchen sicher.
- **Kein Doppelpech:** Nach einem Kampf kommt nicht sofort der nächste Kampf.

### 5.4 Kampf
- **Rundenbasiert.** Knöpfe: **Schießen** (Körper: trifft sicherer / Kopf: trifft seltener, mehr Schaden), **Nahkampf**, **Item benutzen**, **Nachladen**, **Fliehen** (mit angezeigter Chance).
- Jede Waffe gibt pro Runde eine feste Zahl Schüsse ab. Item benutzen und Nachladen kosten die Runde.
- Waffen und Rüstung nutzen sich ab. Schlechter Zustand = ungenauer und Ladehemmung möglich. Ladehemmung gibt es **nur** unter 70 % Zustand und nie über 15 % Chance – das war bei den Vorbildern ein Ärgernis.
- Schüsse sind laut: Lärm kann einen weiteren Gegner anlocken. Schalldämpfer und Nahkampf nicht.
- Nach dem Sieg: Leiche plündern.

**Auto-Kampf**
- Ein Knopf **Auto** lässt die Figur selbst kämpfen: Körperschuss, Nachladen bei leerem Magazin, Nahkampf wenn keine Munition.
- **Absicherung** – der Auto-Kampf hält an, vibriert kurz und gibt die Kontrolle zurück, wenn:
  - das Leben unter die Schwelle fällt (Standard 40 %, in den Einstellungen verstellbar),
  - der nächste gegnerische Zug rechnerisch tödlich sein könnte (auch über der Schwelle),
  - eine schwere Blutung beginnt,
  - die Munition ausgeht oder die Waffe klemmt,
  - ein weiterer Gegner dazukommt.
- Im Auto-Kampf werden **nie** von selbst Items verbraucht und es wird nie von selbst geflohen. Der Spieler entscheidet.
- Der Auto-Modus ist nach einem Halt aus und muss neu eingeschaltet werden.

### 5.5 Überlebenswerte
- **Leben, Energie, Hunger, Durst, Wärme, Strahlung, Tragegewicht.**
- **Verzahnung:** Leben heilt nur von selbst, wenn Hunger, Durst und Wärme alle über 50 % sind. Bei 0 in Hunger oder Durst verliert man Leben pro Schritt.
- **Strahlung** senkt das maximale Leben und führt ab einer Schwelle zur Strahlenkrankheit.
- **Zustände:** leichte Blutung, schwere Blutung, Krankheit (durch Auskühlen, verdorbenes/rohes Essen, selten durch Infizierte), Vergiftung, Strahlenkrankheit, Erschöpfung. Jeder hat ein passendes Gegenmittel.
- **Wärme:** sinkt nachts und bei Wetter; Kleidung, Lagerfeuer (Rast) und Basis helfen.
- **Rasten:** Im Raid kann man rasten (kostet Zeit, gibt Energie, kleines Überfallrisiko).

### 5.6 Gegenstände und Inventar
- **Grenzen:** Rucksackplätze **und** Gewicht. Tragkraft steigt durch Rucksack, Perks und Training. Überladen = langsamer (mehr Zeit pro Schritt), stark überladen = kein Weitergehen.
- **Arten:** Essen, Trinken, Meds, Waffen (Nahkampf, Pistole, Flinte, Gewehr), Munition nach Kaliber, Waffen-Aufsätze (jeder verbessert und verschlechtert etwas), Rüstung (Helm, Weste), Rucksäcke, Detektoren (bestimmen, wie seltene Artefakte man findet), Artefakte (am Gürtel, Bonus mit Nachteil), Material (Schrott, Nägel, Draht, Lampen, Stoff …), Werkzeug (Dietrich, Reparatursatz), Wertsachen, Quest-Gegenstände.
- **Seltenheit:** gewöhnlich, selten, sehr selten.
- **Gebracht/Gefunden:** Jeder Gegenstand merkt sich, ob er mitgebracht oder im Raid gefunden wurde (wichtig für den Tod).
- Im Raid kann man Dinge wegwerfen.

### 5.7 Tod
- **Normal:** Man wacht in der Basis auf mit dem, womit man losging – ohne Essen und Trinken. Alles im Raid Gefundene ist weg. Verbrauchtes bleibt verbraucht, Abnutzung bleibt.
- **Harter Modus:** Das ganze Inventar ist weg; nur das Lager bleibt. Dafür +25 % Erfahrung und etwas bessere Beute.
- Erfahrung, die im Raid verdient wurde, behält man zur Hälfte.

### 5.8 Leveln – muss spürbar sein
- Erfahrung für Schritte in neuer Tiefe, Kämpfe, Funde, Quests.
- **Jedes Level gibt:** +1 kg Tragkraft, etwas mehr Leben **und einen Perk-Punkt**.
- **Perks** haben klare, große Effekte und zwei Stufen. Beispiele: 15 %/30 % weniger Hunger; +10 %/+20 % Fluchtchance; +1/+2 Schüsse pro Runde mit Gewehren; Fallen werden immer erkannt; ein zusätzlicher Gürtelplatz.
- Der Level-Aufstieg zeigt deutlich, was sich geändert hat.

### 5.9 Basis
- Am Anfang: Lager (Kiste), Bett, Ausgang.
- **Händler** in der Basis: Krämer (Essen, Trinken, etwas Munition), Arzt (Meds, Rucksäcke), Waffenmeister (Waffen, Aufsätze, Rüstung, Munition).
- **Gebäude**, die man aus Material baut und ausbaut: Lager-Ausbau, Werkbank (Reparieren, Basteln, Aufsätze), Krankenstation, Farm (Essen), Trainingsraum (Tragkraft, Energie), Funkstation (Helfer auf Beutezug mit Echtzeit-Timer schicken).
- **Reparieren:** Mit Schrott nur bis zu einer Obergrenze; für mehr braucht man einen gebastelten Reparatursatz (einer für Waffen, einer für Rüstung).
- In der Basis stehen Hunger, Durst und Strahlung still; Bett heilt.

### 5.10 Quests und Karma (später)
- Aufträge von Händlern und Überlebenden. Belohnungen: Geld, Erfahrung, Baupläne, Händler-Rang.
- Karma aus Entscheidungen ändert, wie Überlebende reagieren und was Händler anbieten.

### 5.11 Speichern
- Nach **jedem** Schritt und **jeder** Kampfrunde wird gespeichert, sicher (erst Hilfsdatei, dann umbenennen). Eine kaputte Datei wird beiseitegelegt, nie stillschweigend überschrieben.
- App-Neustart setzt exakt fort – auch mitten im Kampf. Damit gibt es keinen Trick „App schließen, um dem Tod zu entgehen“.
- Jeder Charakter hat eigene Dateien. Spielstände haben eine Versionsnummer.

## 6. Abschnitte

Jeder Abschnitt bekommt einen eigenen Plan und endet mit einer installierbaren Version.

1. **Kern:** Charakterauswahl (3 Plätze, 8 Pakete, Modus), ein Gebiet, Schritt-Knopf mit allen Ereignisarten in einfacher Form, Kampf mit Auto-Knopf und Absicherung, Überlebenswerte und Zustände, Inventar mit Gewicht und Plätzen, Umkehren, Tod (beide Modi), einfache Basis (Lager, Bett), Speichern. Platzhalter-Grafik.
2. **Fortschritt:** Level und Perks, weitere Gebiete, Händler und Geld.
3. **Basis:** Gebäude, Werkbank, Basteln, Reparieren, Aufsätze, Funkstation.
4. **Tiefe:** Artefakte und Detektoren, Quests mit Pech-Schutz, Karma.
5. **Grafik und Ton:** Pixelgrafik (mit Vorschau und Freigabe), Geräusche.

## 7. Dem Erbauer überlassen
- Alle genauen Zahlen (Chancen, Schaden, Gewichte, Preise) – sie liegen als Daten vor, nicht im Code, damit man sie leicht anpassen kann.
- Aufbau der Dateien und Szenen.
- Texte der Ereignisse (deutsch, kurz, stimmungsvoll).
- Namen von Gebieten, Gegnern und Gegenständen.

## 8. Klarstellungen (Entscheidungen des Erbauers nach Gegenprüfung)

**Umfang von Abschnitt 1**
- Alle Ereignisarten sind da, mit dem endgültigen Datenmodell, aber in einfacher Form:
  - Anomalie: nur ausweichen oder durchgehen. Die Artefaktsuche kommt in Abschnitt 4.
  - Überlebender: einfacher Tausch Ware gegen Ware, helfen, ignorieren, überfallen. Karma wird gezählt, wirkt aber erst ab Abschnitt 4.
- Alle 8 Startpakete sind wählbar. Ein Vorteil, dessen System noch fehlt (Händlerpreise, Basteln, Artefakte), ist gespeichert und wirkt, sobald das System kommt. Die Auswahl zeigt das an.

**Spielstände**
- Ein Charakter aus Abschnitt 1 muss in allen späteren Versionen weiter ladbar sein. Umstellungen alter Spielstände und Tests dafür gehören von Anfang an dazu.

**Projekt**
- Neues Repo `seven-exclusion-zone` (öffentlich, vom Spieler bestätigt), Paketname `org.phioster.sevenzone`, neuer Signier-Schlüssel in `~/.sevenzone-release`. Paketname und Schlüssel ändern sich danach nie mehr.

**Rückweg**
- Jeder Rückweg-Schritt wird getippt. Ein Rückweg-Schritt senkt die Tiefe um 2; bei Tiefe 0 ist man in der Basis.
- Man kann jederzeit wieder umdrehen und tiefer gehen.
- Kämpfe auf dem Rückweg geben normale Beute von der Leiche. „Keine neuen Funde“ heißt: keine Funde, Verstecke oder Kleinfunde.
- Um ein Strahlungsfeld oder eine Anomalie herumgehen kostet Zeit, ändert die Tiefe aber nicht.

**Kein Tod ohne Vorwarnung – gilt überall**
- Schaden, den der Spieler nicht gewählt hat (unbemerkte Falle, Überfall bei der Rast), lässt immer mindestens 1 Leben übrig.
- Riskante Wahlen (durch die Anomalie gehen, verschlossenes Versteck mit Fallenverdacht) zeigen vorher das Risiko.
- Laufender Schaden (Hunger, Durst, Blutung, Strahlung) kann töten, aber der Weiter-Knopf warnt deutlich, wenn der nächste Schritt tödlich wäre.

**Zeit in der Basis**
- Die Uhr steht in der Basis still. Nur Schlafen lässt Zeit vergehen: Man wählt „bis zum Morgen“ oder „bis zum Abend“ und bestimmt so die Aufbruchszeit. Schlafen heilt.
- Der Helfer-Timer (Abschnitt 3) läuft in echter Zeit, auch bei geschlossener App, nach der Handy-Uhr. Wer die Uhr verstellt, betrügt nur sich selbst; dagegen wird nichts gebaut.

**Energie und Wetter**
- Energie sinkt pro Schritt, schneller bei Überladung, und in jeder Kampfrunde. Wenig Energie senkt Treffer- und Fluchtchance. Bei 0 gilt „Erschöpfung“: Man muss rasten, bevor man weitergehen kann.
- Wetter ist einfach: klar, Regen oder Kälteeinbruch, wechselt ein paar Mal am Tag und wirkt nur auf die Wärme.

**Sektionen und Ziel**
- Siehe Abschnitt 9. Weitere Sektionen werden über das Level freigeschaltet, später zusätzlich über Quests.

## 9. Sektionen, Orte und Quests

### 9.1 Sieben Sektionen
Die Welt, alle Namen, Schauplätze, Gruppen, Gegner, Beute-Schwerpunkte, Questideen und besonderen Ereignisse stehen in **`docs/welt/sektionen.md`** (vom Spieler verfasst). Dieses Dokument ist die Quelle; bei Widerspruch zum Entwurf gilt für Inhalte die Weltbeschreibung, für Spielmechanik der Entwurf.

| Sektion | Name | Hauptthema | Gefahr |
|---|---|---|---|
| 07 | Kaiserfeld | Arbeitersiedlungen und Felder | 1/7 |
| 06 | Kaltwasser | Überflutete Vororte | 2/7 |
| 05 | Stellwerk | Eisenbahn und Industrie | 3/7 |
| 04 | Dornwald | Wald und Militäranlagen | 4/7 |
| 03 | Graustadt | Verlassene Stadt | 5/7 |
| 02 | Der Gürtel | Militärischer Sperrring | 6/7 |
| 01 | Der Kern | Stadtzentrum und Forschungsanlagen, Endziel | 7/7 |

**Folgen für die Mechanik**
- Die Welt ist eine fiktive deutsche Industrieregion im Stil des Ruhrgebiets, zwölf Jahre nach einem unbekannten industriellen Zwischenfall. Gegenstände, Gebäude und Namen sind deutsch bzw. mitteleuropäisch.
- Menschen sind der Normalfall und nicht automatisch feindlich. Mutanten und Infizierte sind außen eine echte Ausnahme und werden nach innen häufiger. Gleiches gilt für Anomalien und Strahlung: in Kaiserfeld selten und schwach.
- Nicht jede Begegnung ist ein Kampf, auch nicht in inneren Sektionen.
- Abschnitt 1 baut nur Sektion 07 Kaiserfeld: sechs Schauplätze (Arbeitersiedlung, Alter Zechenhof, Dorfkern, Kleingartenanlage, Alter Bahnhof, Feldmark); Gegner sind verwilderte Hunde, Plünderer und aggressive Einzelgänger, sehr selten ein Infizierter; die sechs besonderen Ereignisse aus der Weltbeschreibung.
- Sektionen, Schauplätze, Gegner, Gruppen, Ereignisse und Beutetabellen sind getrennte Daten, damit jede Sektion später einzeln erweitert und ausbalanciert werden kann.
- Die Geschichte wird in Fragmenten über Fundstücke (Briefe, Dokumente, Funksprüche) erzählt. Dafür gibt es eine Gegenstandsart „Dokument“ mit lesbarem Text.

### 9.2 Orte
- Orte sind kleine Schauplätze, auf die man beim Laufen zufällig stößt (in Kaiserfeld zum Beispiel Arbeitersiedlung, Dorfkern oder Alter Bahnhof). Sie sind eine weitere Ereignisart beim Schritt.
- Bei einem Ort entscheidet man: durchsuchen (kostet ein paar Schritte Zeit, ohne die Tiefe zu ändern) oder weitergehen.
- Jede Art von Ort hat typische Beute (Zechenhof: Werkzeug und Metall; Kleingartenanlage: Essen und Gerät) und eigene mögliche Gefahren.
- Jede Sektion hat ihre eigenen Arten von Orten. Abschnitt 1 baut Sektion 07 mit ihren sechs Schauplätzen.

### 9.3 Quests
- Eine Quest nennt immer, **wo** man suchen muss: Sektion und, wenn nötig, Art des Ortes. Beispiel: „Bring mir 3 Sicherungen. Die findest du in Werkstätten in Sektion 5.“
- Pech-Schutz: Mit jedem durchsuchten passenden Ort steigt die Chance; spätestens nach der in der Quest genannten Zahl kommt der Gegenstand sicher.
- Quest-Arten: Gegenstände besorgen, einen bestimmten Gegner in einer Sektion erledigen, eine Tiefe erreichen, einen Ort finden, jemandem etwas bringen.
- Hintergrund und Geschichte des Spielers fließen in Quest-Texte, Orte, Figuren und Fundstücke (Notizen, Tagebücher) ein.

### 9.4 Basis und Spielfigur (vom Spieler bestätigt)
- **Basis:** ein Kellerunterschlupf in einem Backsteinhaus am Rand von Kaiserfeld, noch vor der eigentlichen Sektion. Von dort bricht man in jede Sektion auf.
- **Spielfigur:** hat keine feste Vorgeschichte. Das Startpaket ist die Vorgeschichte; jedes Paket bekommt dafür zwei, drei Sätze Text.

## 10. Herkunft von Gegenständen (Nachtrag)

- Jeder Stapel hat eine Herkunft: leer (Startpaket, Tausch, später Händler), `fund` (im Raid gefunden),
  später `bau` (selbst hergestellt).
- Medizin und Munition bekommen keine Herkunft und stapeln immer zusammen.
- Stapel mit verschiedener Herkunft liegen getrennt, im Rucksack wie im Lager. Die Markierung bleibt
  nach der Heimkehr und im Lager erhalten.
- Beim Bezahlen und Verbrauchen geht zuerst das Unmarkierte weg.
- Aufträge (Abschnitt 4) können verlangen, dass etwas im Raid gefunden oder selbst hergestellt ist:
  `Inventar.count_of(id, "fund")`.
