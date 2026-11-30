# Stimmung und Stil – Notizen für den Grafik-Abschnitt

Der Spieler hat ein Moodboard geliefert. Das Bild selbst liegt nur lokal in `referenz/moodboard-01.jpg` (nicht im Repo, weil es fremde Bilder enthält). Es dient als Stimmungsvorlage; alle Grafiken im Spiel werden eigene Bilder.

## Was das Moodboard zeigt

- **Zurückeroberte Natur:** überwucherte Wohnblocks, Treppen und Straßen, Grün, das durch Beton wächst.
- **Botschaften an Wänden:** gesprühte und gemalte Sätze auf Mauern und Schildern, Misstrauen gegen Behörden, Warnungen („nicht öffnen“), Trotz und Zusammenhalt.
- **Spuren der Menschen:** Vermisstenzettel an einer Wand, abgelaufene Stiefel, eine Gitarre im Gras, Zeitungen mit Schlagzeilen vom Ende.
- **Überwachung und Experimente:** Bildschirmwände, Röntgen- und Laborbilder, DNA-Motive, Infusionsbeutel mit türkisem Leuchten, „Sperrgebiet“-Schilder.
- **Gefahrenzeichen:** rostiges Strahlenwarnschild, Ketten und Zäune, Rauch und Feuer am Horizont.
- **Einsame Figur:** ein Mensch mit Kapuze und Rucksack von hinten, auf Bahngleisen oder im Wald.

## Daraus abgeleiteter Stil

- **Farben:** entsättigte Grün-, Grau- und Brauntöne als Grundlage. Akzente: Warnrot, Signalgelb, selten ein kaltes Türkis für alles, was mit dem Zwischenfall zu tun hat (Labor, Anomalien, Artefakte).
- **Licht:** diesig, bedeckt, Nebel; nachts einzelne Lichtquellen.
- **Stimmung:** düster und melancholisch, aber nicht hoffnungslos. Menschen haben Spuren hinterlassen und sind noch da.
- **Spielfigur:** Kapuze, Rucksack, eher von hinten oder seitlich gezeigt.
- **Wandsprüche als Erzählmittel:** Schauplätze bekommen Graffiti und Zettel mit eigenen deutschen Sätzen, passend zur Welt (Kaiserfeld, Evakuierung, Werkschutz, Sperrzone). Auch als Fundtexte im Protokoll nutzbar.
- **Oberfläche:** Knöpfe und Rahmen wie abgenutzte Schilder, Klebeband, vergilbtes Papier, Schablonenschrift.
- **Symbol für die App:** Richtung Warnschild oder die Zahl 7 als Schablonen-Zeichen.

## Für später

- Zuerst Probebilder in diesem Stil erzeugen (Figur, Hund, Arbeitersiedlung bei Tag und Nacht, ein paar Gegenstands-Symbole) und dem Spieler als Vorschau zeigen.
- Erst nach Freigabe einbauen.

## Wünsche zur Oberfläche (für den Grafik-Abschnitt)

- **Charakter-Erstellung:** alles auf einen Blick, ohne Rollen. Neben dem Text die Figur des Pakets
  und daneben die Tasche mit den Start-Items als volle Anzeige (Bilder statt Aufzählung).
- **Inventar:** keine Liste, sondern ein echtes Inventar mit Fächern (Raster mit Item-Bildern,
  Ausrüstungsplätze an der Figur). Gefundenes und Eigenes müssen klar getrennt bleiben.

## Freigegebener Stil (30.11.2026)

Nach drei Proberunden hat der Spieler freigegeben: `proben/siedlung-tag.png`, `proben/siedlung-daemmerung.png`,
`proben/siedlung-abgedunkelt.png`, dazu `proben/figur.png` und `proben/hund.png`.

- **Grobheit:** große, klar sichtbare Pixel. Schauplätze etwa 160 bis 180 Pixel breit, auf die volle Bildschirmbreite vergrößert.
- **Farben:** feste dunkle Palette (`palette.png`): Grau, stumpfes Grün, Rost, wenig Gelb. Kein heller oder mintgrüner Himmel.
- **Stimmung:** schwerer bedeckter Himmel, schwarze Fensterhöhlen, Nebel zwischen den Häusern, Rauch in der Ferne.
- **Abgelehnt:** feiner Stil mit vielen Details, helle freundliche Farben, sehr grobe Bilder unter 100 Pixel Breite.
- **Rezept (PixelLab `create_image_pixflux`):** `detail` low detail, `shading` basic shading, `outline` selective outline,
  `view` side, Palette über `color_image` erzwingen, in der Beschreibung „heavy dark overcast sky, thick fog, gloomy, bleak, dystopian“.
- **Noch zu richten:** Rucksack der Figur weniger orange.
