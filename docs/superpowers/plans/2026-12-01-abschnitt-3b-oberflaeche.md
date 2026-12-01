# Abschnitt 3b „Oberfläche“ Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Alle Bildschirme bekommen die Rostblech-Oberfläche mit Pixelschrift und Sinnbildern; dazu sechs Schnellfächer im Raid.

**Architecture:** Ein Python-Werkzeug malt alle Oberflächenbilder (Neun-Felder-Rahmen, Sinnbilder) palettentreu nach `assets/ui/thema/`. `scenes/ui/ui.gd` baut daraus ein Theme aus `StyleBoxTexture`; die Bildschirme ändern sich überwiegend dadurch, dass sie ihre Bausteine aus `UI` holen. Die Schnellfächer sind ein Feld am Charakter (Regeln in `core/`), eine Reihe als eigener Baustein in `scenes/ui/` und eine Spielstand-Migration.

**Tech Stack:** Godot 4.7.2 (GDScript, `gl_compatibility`), Python 3 mit Pillow für die Bilder, Tests über `tests/run_tests.gd` im Codespace.

**Spec:** `docs/superpowers/specs/2026-12-01-abschnitt-3b-oberflaeche-design.md`

## Global Constraints

- Tests, Import, Export nie auf dem Handy: `timeout 420 bash tools/ct.sh > build/ct.log 2>&1`, Fotos mit `bash tools/fotos.sh`. Vor jedem Push grün; keine roten GitHub-Läufe.
- Oberflächen-Pixel = 4 logische Pixel; alle Bilder 4-fach vergrößert gespeichert, Filter „nearest“.
- Farben nur aus `docs/grafik/palette.png` plus die Signalfarben in `UI` plus Warngelb `d6a828`.
- Schrift Jersey 10, Größen nur 17 / 23 / 29 / 40 / 57; Fließtext und Knöpfe nie unter 23.
- Knopfhöhen bleiben mindestens 96 (groß) und 72 (klein); Layout-Tests (`pruefe_layout`) bleiben unverändert grün.
- Spielstände bleiben ladbar: Formatänderung nur mit Migration in `core/spielstand.gd`.
- Bildschirmfotos aller Bildschirme gehen dem Spieler zur Freigabe zu, bevor gebaut und installiert wird.
- Commits ohne Attributionszeilen; nichts aus `referenz/` ins Repo; APK mit `adb install -r`, App nicht starten.

## Review Focus

1. Schmale/lange und breite Geräte: Blechrahmen der Bühne und Ortsschild sitzen auch dort am Bild (Test in Task 6 mit 600×1400 und 1000×1280).
2. Langer Ortsname oder Kampftitel im Ortsschild läuft nicht über das Schild hinaus (Test in Task 6: Text wird gekürzt).
3. Schnellfach mit Menge 0 oder mit einer Kennung, die es in den Daten nicht mehr gibt: kein Absturz, Fach grau bzw. leer (Tests in Task 8).
4. Schnellfach-Tipp im Kampf bei laufendem Auto-Kampf: Auto hält an, Runde wird nur verbraucht, wenn das Mittel wirkt (Test in Task 9).
5. Spielstand Version 2 mit laufendem Raid lädt in Version 3 mit vorbelegten Fächern; Version-3-Stand ohne Feld `schnell` (beschädigt) lädt mit leeren Fächern (Tests in Task 8).

---

### Task 1: Werkzeug für die Oberflächenbilder

**Files:**
- Create: `tools/oberflaeche.py`, `assets/ui/thema/*.png`
- Create: `tests/test_thema.gd` (in `SUITES` von `tests/run_tests.gd` eintragen)

**Interfaces:**
- Produces: Dateien unter `res://assets/ui/thema/`, jedes Oberflächen-Pixel 4×4 Bildpixel:
  `blech.png`, `knopf.png`, `knopf_gedrueckt.png`, `knopf_gesperrt.png`, `haupt.png`, `haupt_gedrueckt.png`,
  `knopf_<farbe>.png` und `knopf_<farbe>_gedrueckt.png` für `rot gelb gruen blau orange tuerkis`,
  `mulde.png`, `fach.png`, `fach_leer.png`, `schild.png` (Ortsschild), `rahmen.png` (Bühnenrahmen, Mitte durchsichtig),
  `trenner.png`, `sinn_<wert>.png` für `leben energie hunger durst waerme strahlung` (7×7 Oberflächen-Pixel = 28×28).
  Neun-Felder-Rand überall 4 Oberflächen-Pixel (= 16 Bildpixel), bei `haupt*` oben/unten 6 (= 24), Größe der Rahmenbilder 24×24 Oberflächen-Pixel (96×96).
- Das Werkzeug ist deterministisch (fester Zufallskeim): zweimal laufen lassen ergibt identische Dateien.

- [ ] **Step 1: Test schreiben** – `tests/test_thema.gd`:
  - `test_all_surface_images_exist`: jede oben genannte Datei ist mit `ResourceLoader.exists` da.
  - `test_surface_images_use_whole_surface_pixels`: Breite und Höhe jedes Bildes sind durch 4 teilbar, und jeder 4×4-Block ist einfarbig.
  - `test_surface_colours_come_from_the_palette`: jede deckende Farbe jedes Bildes steht in `docs/grafik/palette.png`, ist eine `UI`-Signalfarbe (auch abgedunkelt um 0,5 wie in `faerbe`) oder `d6a828`. Die Palette wird im Test als Liste von Hex-Werten geführt (Datei unter `docs/` ist nicht importiert).
  - `test_frame_centre_is_transparent`: Mittelpunkt von `rahmen.png` hat Alpha 0.
- [ ] **Step 2: Rot sehen** – `timeout 420 bash tools/ct.sh > build/ct.log 2>&1; tail -5 build/ct.log` → Expected: die vier Tests schlagen fehl (Dateien fehlen).
- [ ] **Step 3: `tools/oberflaeche.py` schreiben** – Aufruf `python3 tools/oberflaeche.py` aus dem Projektordner; zeichnet wie die Probe (`docs/grafik/proben/oberflaeche_rostblech.png`): Grundton, Abnutzungsstriche 1–3 Pixel in den Fleckfarben, helle Kante oben/links, dunkle unten/rechts, schwarzer Außenrand, Nieten (heller Punkt + dunkler Punkt diagonal) in den Ecken. Lackierte Knöpfe: Grund = Signalfarbe um 0,5 abgedunkelt, Kante = Signalfarbe, abgeplatzte Stellen in `3c4841`. Laufen lassen.
- [ ] **Step 4: Grün sehen** – Testlauf wie Step 2 → Expected: `0 fehlgeschlagen`.
- [ ] **Step 5: Blatt ansehen** – alle Bilder mit `tools/gitterblatt.py` auf ein Blatt, selbst prüfen (kein Versand nötig; der Spieler sieht sie in den Fotos von Task 7).
- [ ] **Step 6: Commit** – `git add tools/oberflaeche.py assets/ui/thema tests/test_thema.gd tests/run_tests.gd && git commit -m "Oberflaechenbilder aus dem Werkzeug"`

### Task 2: Pixelschrift

**Files:**
- Create: `assets/schrift/Jersey10-Regular.ttf`, `assets/schrift/OFL.txt` (Lizenztext von Jersey 10, ersetzt den alten)
- Delete: `assets/schrift/SairaStencilOne-Regular.ttf`
- Modify: `scenes/ui/ui.gd`, `README.md` (Schriftangabe), Tests `tests/test_bilder.gd:38`, `tests/test_review.gd:336`, `tests/test_ui_fortschritt.gd` (Schrifttests)

**Interfaces:**
- Produces in `UI`: `const SCHRIFT_WINZIG := 17`, `SCHRIFT_KLEIN := 23`, `SCHRIFT := 29`, `SCHRIFT_SCHILD := 40`, `SCHRIFT_TITEL := 57`, `const GROESSEN := [57, 40, 29, 23, 17]`; `static func schrift() -> Font` (Jersey 10, gepuffert, Rückfall `ThemeDB.fallback_font`); `titel_schrift()` bleibt als Alias auf `schrift()`. `SCHRIFT_MINDEST` entfällt.
- `static func schrift_fuer(text: String, breite: float, groesse: int, mindest := SCHRIFT_KLEIN) -> int`: größte Größe aus `GROESSEN`, die ≤ `groesse` und ≥ `mindest` ist und bei der das längste Wort passt; sonst `mindest`.

- [ ] **Step 1: Tests schreiben/anpassen**
  - `test_font_has_every_character_the_game_uses` (in `tests/test_thema.gd`): alle Zeichen aus `data/**/*.json` und allen `.gd` unter `scenes/`, `core/`, `autoload/` (Zeichen > U+007E plus druckbares ASCII) → `UI.schrift().has_char(code)`.
  - `test_theme_uses_the_pixel_font`: `UI.thema().default_font == UI.schrift()`, `default_font_size == 29`.
  - `test_font_licence_ships_with_the_app`: `assets/schrift/OFL.txt` existiert, enthält „Jersey“, und `export_presets.cfg` enthält `assets/schrift/*.txt`.
  - `test_font_shrinks_until_longest_word_fits` umschreiben: `schrift_fuer("Kleinkaliberpatronen ×15", 150.0, 29)` ergibt 23; `schrift_fuer("Verband ×2", 208.0, 29)` ergibt 29; ein überlanges Wort ergibt `mindest`; mit `mindest = 17` kann 17 herauskommen.
- [ ] **Step 2: Rot sehen** → Expected: die neuen Tests schlagen fehl.
- [ ] **Step 3: Schrift laden** – `curl` von `https://raw.githubusercontent.com/google/fonts/main/ofl/jersey10/` (`Jersey10-Regular.ttf`, `OFL.txt`); in `ui.gd` Konstanten, `schrift()`, `schrift_fuer`, Theme-Schrift setzen; alle festen Größen im Code (`grep -rn "font_size" scenes`) auf die fünf Größen ziehen: 15/17/18 → 17, 22/24 → 23, 28 → 29, 38/40 → 40, 44 → 57.
- [ ] **Step 4: Grün sehen** → Expected: `0 fehlgeschlagen` (Layout-Tests eingeschlossen; läuft ein Bildschirm über, Abstände dort anpassen, nicht die Tests).
- [ ] **Step 5: Commit** – `git commit -m "Pixelschrift Jersey 10 fuer alle Texte"`

### Task 3: Theme aus Blech

**Files:**
- Modify: `scenes/ui/ui.gd`, `tests/test_ui_start.gd:300-306` (prüft bisher `StyleBoxFlat`)
- Test: `tests/test_thema.gd`

**Interfaces:**
- Consumes: Bilder aus Task 1.
- Produces in `UI`:
  - `static func stil(bild: String, rand := 16, innen := 14) -> StyleBoxTexture` – Neun-Felder-Stil aus `assets/ui/thema/<bild>.png`, Mitte und Ränder gekachelt (`AXIS_STRETCH_MODE_TILE`), gepuffert je Bild.
  - `thema()`: Button normal/hover/focus = `knopf`, pressed = `knopf_gedrueckt`, disabled = `knopf_gesperrt`; PanelContainer = `blech`; LineEdit = `mulde`; ProgressBar-Hintergrund = `mulde`; HSeparator = `trenner`.
  - `static func faerbe(b: Button, farbe: Color) -> Button` – wählt `knopf_<name>` für die sechs Signalfarben (`ROT GELB GRUEN BLAU ORANGE TUERKIS`, auch `BLAU.lightened(...)` u. ä. → nächstliegende), sonst unverändert.
  - `static func haupt(b: Button) -> Button` – Stil `haupt`/`haupt_gedrueckt`, Schriftgröße 40, Gruppe `"haupt"`.
  - `static func mulde(inhalt: Control = null) -> PanelContainer` – vertiefte Fläche.
  - `label()`: Text bekommt Schatten (Farbe `0e1110`, Versatz 4/4), außer wenn `schatten := false` übergeben wird (neuer letzter Parameter).
  - `ueberlagerung`, `unterfenster`, `frage`, `hinweis` nutzen `blech` (über `flaeche`).

- [ ] **Step 1: Tests** – `test_buttons_are_sheet_metal` (Stil „normal“ eines `UI.knopf` ist `StyleBoxTexture` mit Textur `knopf.png`, „pressed“ `knopf_gedrueckt.png`); `test_coloured_button_uses_painted_metal` (für jede der sechs Farben); `test_main_button_has_warning_stripes` (`UI.haupt` → Textur `haupt.png`, in Gruppe `haupt`); `test_window_is_sheet_metal` (`UI.ueberlagerung` → Panel-Stil `blech.png`); `test_label_in_hollow_has_no_shadow`. Den alten Stil-Test in `test_ui_start.gd` an `StyleBoxTexture` anpassen.
- [ ] **Step 2: Rot sehen.**
- [ ] **Step 3: Umsetzen** wie in Interfaces.
- [ ] **Step 4: Grün sehen** → `0 fehlgeschlagen`.
- [ ] **Step 5: Commit** – `git commit -m "Theme aus Blech: Knoepfe, Flaechen, Fenster"`

### Task 4: Werte mit Sinnbild und Segmenten

**Files:**
- Modify: `scenes/ui/balken.gd`, `scenes/ui/werte_anzeige.gd`
- Test: `tests/test_ui_spiel.gd` (vorhandene Balken-Tests), `tests/test_thema.gd`

**Interfaces:**
- Produces: `Balken._init(titel := "", farbe := UI.GRUEN, sinnbild := "")` – mit `sinnbild` zeigt er statt des Worts das Bild `sinn_<sinnbild>.png` in einer Mulde (Knoten `sinnbild`, 44×44) und behält `tooltip_text = titel`; ohne Sinnbild wie bisher mit Wort. Der Balken zeichnet sich selbst (Knoten `fuellung`): Mulde, Füllung in `farbe` stufenlos, dunkle Striche alle 24 Pixel, helle Oberkante. `setze(wert, maximum)` und `wert()` unverändert. `schmal()` bleibt.
- `WerteAnzeige` übergibt `leben energie hunger durst waerme strahlung`.

- [ ] **Step 1: Tests** – `test_value_bars_show_symbols` (jeder der sechs Balken hat Knoten `sinnbild` mit der passenden Textur, kein sichtbares Wort); `test_bar_fill_follows_value` (`setze(50, 100)` → Füllbreite ≈ halbe Innenbreite, ±2); `test_bar_without_symbol_keeps_word`.
- [ ] **Step 2: Rot sehen.** - [ ] **Step 3: Umsetzen.** - [ ] **Step 4: Grün sehen.**
- [ ] **Step 5: Commit** – `git commit -m "Werte mit Sinnbildern und Segmentbalken"`

### Task 5: Fächer

**Files:**
- Modify: `scenes/ui/fach.gd`, ggf. `scenes/ui/raster.gd`
- Test: `tests/test_raster.gd`

**Interfaces:**
- `Fach` nutzt `UI.stil("fach")` (belegt) bzw. `UI.stil("fach_leer")` (leer); Auswahlrahmen `UI.TEXT`, Fund-Ecke `UI.GELB`, farbiger Rand aus `setze_rand` bleiben. Beschriftungen in `SCHRIFT_WINZIG`. `_kasten` entfällt, wenn ungenutzt.

- [ ] **Step 1: Tests** – `test_slot_is_a_hollow` (belegtes Fach: normal-Stil Textur `fach.png`; leeres: `fach_leer.png`); vorhandene Raster-Tests bleiben.
- [ ] **Step 2–4: Rot, umsetzen, Grün.**
- [ ] **Step 5: Commit** – `git commit -m "Faecher als Mulden"`

### Task 6: Bühnenrahmen und Ortsschild

**Files:**
- Modify: `scenes/ui/buehne.gd`, `scenes/raid/raid_bildschirm.gd` (`_unter_buehne()`), `scenes/basis/basis.gd`, `scenes/auswahl/auswahl.gd` falls sie `kopfzeile` nutzen
- Test: `tests/test_buehne.gd`, `tests/test_layout.gd`

**Interfaces:**
- `Buehne`: neuer Knoten `rahmen` (`NinePatchRect` mit `rahmen.png`, liegt über allen Schichten, deckt genau das Bild – auf breiten Geräten das mittige Bild, nicht die volle Breite). Knoten `kopfzeile` wird zum Ortsschild: `PanelContainer` namens `schild` mit Stil `schild`, darin Label `kopfzeile` (Größe 40, Farbe `UI.GELB`, Großbuchstaben, `clip_text`, höchstens 560 breit), mittig, Unterkante 20 Pixel unter dem Bildrand. `Buehne.HOEHE` bleibt 400; neue `const SCHILD_UEBERHANG := 20`.
- `RaidBildschirm._unter_buehne()` liefert Bühnenunterkante + `SCHILD_UEBERHANG`.

- [ ] **Step 1: Tests** – `test_stage_has_frame_over_the_picture` (720×1280: `rahmen` deckt `hintergrund`); `test_frame_follows_centred_picture_on_wide_screens` (1000×1280 und 600×1400); `test_place_sign_shows_name_in_capitals` („ZECHENHOF“); `test_long_place_name_stays_inside_the_sign` (Titel mit 60 Zeichen → Schild ≤ Bildbreite, Label `clip_text`); `test_windows_start_below_the_sign`.
- [ ] **Step 2–4: Rot, umsetzen, Grün.**
- [ ] **Step 5: Commit** – `git commit -m "Buehne im Blechrahmen mit Ortsschild"`

### Task 7: Alle Bildschirme durchgehen und Fotos

**Files:**
- Modify: `scenes/raid/raid_bildschirm.gd`, `scenes/basis/basis.gd`, `scenes/auswahl/auswahl.gd`, `scenes/erstellen/erstellen.gd`, `scenes/handel/handel.gd`, `scenes/perks/perks.gd`, `scenes/ergebnis/ergebnis.gd`, `scenes/ui/inventar_panel.gd`, `tools/fotos.gd`
- Test: `tests/test_layout.gd`, `tests/test_thema.gd`

**Interfaces:**
- Consumes: `UI.haupt`, `UI.mulde`, `UI.faerbe`.
- Hauptknöpfe: Raid `weiter`, Basis `aufbruch`, Erstellung der Bestätigen-Knopf, Auswahl der Knopf für einen neuen/zuletzt gespielten Charakter, Ergebnis der Weiter-Knopf. Protokoll im Raid, Ereignistext, Detailbereich im Inventar und Beschreibungstext der Erstellung stehen in `UI.mulde`.
- `tools/fotos.gd` nimmt jeden Bildschirm auf: Auswahl, Erstellung, Basis, Sektionswahl, Raid, Ereignis, Kampf (1 und 3 Gegner), Inventar (Raid, Lager, Beute), Händler, Perks, Ergebnis, Menü, eine Frage.

- [ ] **Step 1: Tests** – `test_every_screen_has_at_most_one_main_button` (jeder Bildschirm: Gruppe `haupt` ≤ 1; Raid/Basis/Erstellung/Ergebnis genau 1); `test_main_button_is_not_painted` (Weiter/Aufbruch nutzen `haupt.png`); Layout-Tests laufen über alle Bildschirme in 720×1280, 600×1400, 1000×1280.
- [ ] **Step 2–4: Rot, umsetzen, Grün.**
- [ ] **Step 5: Fotos** – `bash tools/fotos.sh`, jedes Foto selbst ansehen, Mängel beheben, erneut.
- [ ] **Step 6: Commit** – `git commit -m "Alle Bildschirme auf Blech umgestellt"`
- [ ] **Step 7: Fotos an den Spieler** als Blatt; Rückmeldung einarbeiten (eigene Commits), bevor Task 10 baut.

### Task 8: Schnellfächer – Regeln und Spielstand

**Files:**
- Modify: `core/charakter.gd`, `core/spielstand.gd`
- Test: `tests/test_charakter.gd`, `tests/test_speichern.gd`

**Interfaces:**
- Produces in `Charakter`:
  - `const SCHNELL_PLAETZE := 6`; `var schnell: Array[String]` (immer Länge 6, `""` = leer).
  - `static func schnell_tauglich(id: String) -> bool` – Kategorie `essen`, `trinken` oder `med`.
  - `func schnell_lege(id: String) -> bool` – erstes freies Fach; `false`, wenn untauglich, schon zugewiesen oder alles belegt.
  - `func schnell_nimm(id: String) -> void`; `func schnell_hat(id: String) -> bool`.
  - `func schnell_menge(platz: int) -> int` – `inventar.count_of(id)`, 0 bei leerem Fach, unbekannter Kennung oder ungültigem Platz.
  - `func schnell_index(platz: int) -> int` – Index des ersten Rucksack-Stapels dieser Art, sonst −1.
  - `func schnell_fuelle() -> void` – weist die tauglichen Arten im Rucksack der Reihe nach freien Fächern zu.
  - `neu()` ruft `schnell_fuelle()`; `to_dict` schreibt `"schnell"`, `from_dict` liest tolerant (fehlt/zu kurz/kein Array → auffüllen mit `""`, unbekannte Kennungen → `""`).
- `Spielstand.VERSION := 3`, `MIGRATIONEN[2] = "_v2_nach_v3"`: belegt `schnell` aus den tauglichen Arten in `inventar.stapel` (Reihenfolge des Rucksacks, höchstens 6, keine doppelt).

- [ ] **Step 1: Tests** – `test_new_character_has_bag_consumables_on_quick_slots`; `test_quick_slot_rejects_weapons_and_duplicates`; `test_seventh_item_does_not_fit`; `test_quick_slot_amount_counts_all_stacks`; `test_empty_or_unknown_quick_slot_is_harmless` (Menge 0, Index −1, kein Fehler); `test_quick_slots_survive_save_and_load`; `test_v2_save_gets_quick_slots_from_backpack` (auch mit laufendem Raid); `test_v3_save_without_quick_slot_field_loads_empty`.
- [ ] **Step 2–4: Rot, umsetzen, Grün.**
- [ ] **Step 5: Commit** – `git commit -m "Schnellfaecher: Regeln und Spielstand Version 3"`

### Task 9: Schnellfächer – Reihe im Raid, im Kampf und Zuweisen

**Files:**
- Create: `scenes/ui/schnellreihe.gd`
- Modify: `scenes/raid/raid_bildschirm.gd`, `scenes/ui/inventar_panel.gd`
- Test: `tests/test_ui_spiel.gd`

**Interfaces:**
- Consumes: `Charakter.schnell*`, `Fach`, `Charakter.benutze`, `RaidBildschirm._kampf_aktion("item", index)`.
- Produces: `class_name Schnellreihe extends HBoxContainer`; `_init(praefix := "schnell")`; `func zeige(c: Charakter) -> void`; `signal getippt(platz: int)`. Sechs `Fach`-Knoten `<praefix>_0..5`, Kante 100, belegtes Fach zeigt Bild und Menge, Menge 0 → Bild mit Alpha 0,35.
- `RaidBildschirm`: Reihe `schnellreihe` zwischen Protokoll und Knopfreihe; im Kampffenster eine zweite Reihe mit Präfix `k_schnell` über den Kampfknöpfen. Tipp: leeres Fach → `_oeffne_inventar("raid")` (im Kampf `"kampf"`); Menge 0 → Hinweis „Davon hast du nichts mehr.“; sonst außerhalb des Kampfs `c().benutze(index, r().rng)` mit Protokollzeile „Du benutzt: %s.“ bzw. Hinweis „Das würde gerade nichts bringen.“, danach `nach_aktion()`; im Kampf `_kampf_aktion("item", index)`.
- `InventarPanel._aktionen_stapel`: bei tauglichen Arten Knopf `akt_schnell` „Auf Schnellfach legen“ bzw. „Vom Schnellfach nehmen“; bei vollem Fächersatz Meldung „Alle Schnellfächer sind belegt.“

- [ ] **Step 1: Tests** – `test_raid_shows_six_quick_slots`; `test_tapping_quick_slot_uses_one_item` (Menge sinkt um 1, Wert steigt, Protokollzeile); `test_quick_slot_without_effect_consumes_nothing`; `test_empty_quick_slot_opens_backpack`; `test_used_up_quick_slot_stays_assigned_and_greyed`; `test_quick_slot_in_fight_costs_the_round_and_stops_auto`; `test_quick_slot_in_fight_without_effect_keeps_the_round`; `test_backpack_can_assign_and_remove_quick_slot`; Layout-Tests Raid und Kampf in den drei Größen.
- [ ] **Step 2–4: Rot, umsetzen, Grün.**
- [ ] **Step 5: Fotos** Raid und Kampf neu aufnehmen und selbst prüfen.
- [ ] **Step 6: Commit** – `git commit -m "Schnellfaecher im Raid und im Kampf"`

### Task 10: Abschluss

**Files:**
- Modify: `project.godot` und `export_presets.cfg` (Version 0.3.5, Code 5), `README.md`

- [ ] **Step 1:** Versionsnummern und README (Abschnitt 3b, Schrift Jersey 10 mit Lizenzhinweis).
- [ ] **Step 2:** Gesamtlauf grün (`0 fehlgeschlagen`), dann unabhängige Schlussprüfung des ganzen Abschnitts; kritische und wichtige Funde mit Test beheben.
- [ ] **Step 3:** Push, GitHub-Tests abwarten, `gh workflow run build.yml`, laden, `bash tools/sign.sh`, `adb install -r`; in der APK prüfen: `OFL.txt` und Schriftdatei vorhanden. Codespace stoppen.
