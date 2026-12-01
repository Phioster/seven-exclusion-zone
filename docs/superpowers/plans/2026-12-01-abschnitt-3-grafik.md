# Abschnitt 3 „Bild“ – Bauplan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Das Spiel bekommt Bilder: Bühne im Raid, Kampf auf der Bühne, Inventar als Raster, Erstellung mit Figur und Tasche, einheitliches Aussehen, Bilder für alle Schauplätze, Gegner, Gegenstände und Pakete.

**Architecture:** Regeln bleiben unberührt. Ein reiner Rechenbaustein (`BuehneZustand`) leitet aus Raid und Charakter ab, was zu sehen ist; ein Anzeige-Baustein (`Buehne`) zeichnet es aus Schichten. Ein Nachschlage-Dienst (`Bilder`) liefert Texturen nach Kennung mit Ersatzbild. Listen werden durch einen gemeinsamen Raster-Baustein ersetzt. Bilder entstehen getrennt vom Code in Stapeln mit Freigabe; bis dahin greift das Ersatzbild.

**Tech Stack:** Godot 4.7.2 (GDScript, `gl_compatibility`), PixelLab `create_image_pixflux`, Python/PIL nur für Vorschaublätter, Tests über `bash tools/ct.sh` im Codespace.

**Spec:** `docs/superpowers/specs/2026-11-30-abschnitt-3-grafik-design.md`, Stil: `docs/grafik/stimmung.md`

## Global Constraints

- Keine Regel, kein Wert, keine Wahrscheinlichkeit ändert sich; alle bisherigen Regel-Tests und Simulationen bleiben unverändert grün.
- Pixelgröße 4, Filter „nearest“, keine Mipmaps. Schauplatz 180×100, Figur und Gegner 48×64 (große Gegner 64×64), Gegenstand 32×32.
- Kein Bild kommt ins Spiel ohne Freigabe des Spielers (Stapel 1 bis 5, Spec 6.7).
- Tests, Import und Bildschirmfotos nur im Codespace oder bei GitHub, nie auf dem Handy. Kein roter Lauf bei GitHub: vor jedem Push `bash tools/ct.sh` grün.
- Nur Zeichen, die die Schrift darstellen kann (`test_font_can_draw_every_character_used`). Knöpfe in Rollbereichen: `MOUSE_FILTER_PASS`.
- Vorhandene Oberflächen-Tests werden angepasst, nicht gelöscht. Knotennamen, die Tests nutzen, bleiben wo möglich erhalten.
- Commits ohne Zusatzzeilen. Moodboard bleibt lokal. APK per `adb install -r`, App nicht starten.
- Bildrezept: `detail` low detail, `shading` basic shading, `outline` selective outline, `view` side, Palette `docs/grafik/palette.png` erzwingen.

## Review Focus

1. Kennung ohne Bilddatei (neue Daten, Tippfehler): Spiel zeigt Ersatzbild und stürzt nicht ab. → Task 1
2. Alter Spielstand ohne Anzeigefeld `ort_bild` und laufender Raid beim Laden: Bühne zeigt Wegbild. → Task 2
3. Lager mit mehr als 30 Stapeln und Rucksack mit 28 Plätzen: Raster rollt, kein Fach fehlt, nichts ragt hinaus. → Task 6, 7
4. Schnelles Tippen und Auto-Kampf: Überblenden bremst keine Aktion, keine Aktion geht doppelt durch. → Task 4, 5
5. „Bewegte Effekte“ aus und breites oder sehr hohes Gerät: Bild bleibt richtig, nichts ragt hinaus. → Task 4, 11

---

### Task 1: Bilder-Dienst und Projekteinstellung

**Files:** Create `core/bilder.gd`, `assets/ui/ersatz.png` (32×32, Palettenfarbe mit Kreuz), `tests/test_bilder.gd`; Modify `project.godot`, `tests/run_tests.gd`, `tests/test_project_settings.gd`.

**Interfaces – Produces:**
- `class_name Bilder extends RefCounted`
- `const ARTEN := {"ort": "res://assets/orte/", "gegner": "res://assets/gegner/", "item": "res://assets/items/", "figur": "res://assets/figuren/"}`
- `const GROSSE_GEGNER: Array[String]` (anfangs leer; gefüllt in Task 12)
- `static func hat(art: String, id: String) -> bool`
- `static func hole(art: String, id: String) -> Texture2D` (Ersatzbild, wenn Datei fehlt; Ergebnis zwischengespeichert)
- `static func weg(nr: int) -> Texture2D` → `hole("ort", "weg_%02d" % nr)`

- [ ] Test `test_missing_image_returns_placeholder`: `Bilder.hole("item", "gibt_es_nicht")` ist nicht null und gleich `Bilder.hole("ort", "auch_nicht")`.
- [ ] Test `test_hat_is_false_for_missing`: `Bilder.hat("gegner", "gibt_es_nicht") == false`.
- [ ] Test `test_way_image_uses_two_digits`: `Bilder.weg(7)` fragt `weg_07` ab (über `hat("ort","weg_07")` nach Anlegen einer Testdatei in `assets/orte/` – in Task 12 echt vorhanden; hier nur prüfen, dass kein Absturz).
- [ ] Test in `test_project_settings.gd`: `rendering/textures/canvas_textures/default_texture_filter == 0`.
- [ ] Rot ansehen (`bash tools/ct.sh`), umsetzen, grün, Commit.

### Task 2: Anzeigefeld für den Schauplatz

**Files:** Modify `core/raid.gd`, `core/ereignis_regeln.gd`, `core/schritt_regeln.gd`; Test `tests/test_ereignisse.gd`, `tests/test_speichern.gd`.

**Interfaces – Produces:** `Raid.ort_bild: String` (Standard `""`), gespeichert unter Schlüssel `"ob"`, beim Laden ohne Schlüssel `""`.

- [ ] Test `test_place_event_sets_display_place`: Ortsereignis erzeugt → `r.ort_bild == <ort-id>`.
- [ ] Test `test_display_place_survives_choice_and_fight`: nach Wahl am Ort (Beute oder Kampf offen) bleibt `r.ort_bild`.
- [ ] Test `test_next_step_clears_display_place`: nächster Schritt → `r.ort_bild == ""`.
- [ ] Test `test_old_save_without_display_place_loads`: `Raid.from_dict` ohne `"ob"` → `""`.
- [ ] Test `test_display_place_changes_no_roll`: zwei Raids mit gleichem Seed, einer mit vorbelegtem `ort_bild`, liefern nach 30 Schritten dieselbe Ereignisfolge.
- [ ] Rot, umsetzen, grün, Commit.

### Task 3: Was die Bühne zeigt (reine Rechnung)

**Files:** Create `core/buehne_zustand.gd`, `tests/test_buehne.gd`; Modify `tests/run_tests.gd`.

**Interfaces – Consumes:** `Raid.ort_bild`, `SchrittRegeln.ist_nacht(minuten)`, Wetter des Raids, Strahlung in `Werte`, offener Kampf mit lebenden Gegnern. **Produces:**
- `class_name BuehneZustand extends RefCounted`
- `const STRAHLUNG_AB := 60.0`
- `static func licht(minuten: int) -> String` → `"nacht"` genau wenn `ist_nacht`; `"morgen"` 6:00–7:59; `"daemmerung"` 19:00–20:59; sonst `"tag"`
- `static func aus(r: Raid, c: Charakter) -> Dictionary` mit `ort` (String: `ort_bild` oder `"weg_%02d"`), `licht`, `wetter` (`klar|regen|nebel|kaelte`), `strahlung` (bool), `gegner` (Array von `{id, leben, max}` nur lebende, höchstens 3), `sektion`, `ort_name`, `tiefe`
- `static func basis() -> Dictionary` (`ort = "basis"`, `licht = "tag"`, `wetter = "klar"`, keine Gegner)

- [ ] Tests: `test_light_night_matches_rule_for_every_hour` (alle 24 Stunden: `licht == "nacht"` ⇔ `ist_nacht`), `test_light_morning_and_dusk_bounds` (5:59 nacht, 6:00 morgen, 8:00 tag, 18:59 tag, 19:00 daemmerung, 21:00 nacht), `test_stage_uses_way_image_without_place`, `test_stage_uses_place_when_set`, `test_stage_lists_only_living_enemies`, `test_radiation_flag_at_60`, `test_all_four_weather_kinds_pass_through`.
- [ ] Rot, umsetzen, grün, Commit.

### Task 4: Bühne zeichnen und in den Raid-Bildschirm setzen

**Files:** Create `scenes/ui/buehne.gd`, `assets/effekte/` (Nebel-, Regen-, Rausch-, Reif-Textur, per Skript `tools/effekte.py` erzeugt und eingecheckt); Modify `scenes/raid/raid_bildschirm.gd`, `scenes/ui/werte_anzeige.gd`, `scenes/ui/ui.gd`, `autoload/einstellungen.gd`; Test `tests/test_buehne.gd`, `tests/test_ui_spiel.gd`.

**Interfaces – Produces:**
- `class_name Buehne extends Control`, feste Höhe 400, `const PIXEL := 4`
- `func zeige(z: Dictionary, sofort := false) -> void`; `func treffer(index: int) -> void` (−1 = Figur)
- `signal gegner_getippt(index: int)`
- Knoten: `hintergrund`, `figur`, `gegner_0..2` (darin `leben`), `licht`, `regen`, `nebel`, `kaelte`, `rauschen`, `kopfzeile`
- `Einstellungen.effekte: bool` (Standard `true`), `setze_effekte(an: bool)`, gespeichert
- `WerteAnzeige` zweispaltig (Knotennamen der Balken unverändert)
- `UI.grund_mit_kopf(bildschirm, kopf: Control) -> VBoxContainer`: `kopf` randlos oben, Rest im 24er-Rand

- [ ] Tests: `test_stage_shows_place_texture`, `test_stage_hides_dead_and_absent_enemies`, `test_weather_layers_follow_state` (je Wetter genau die passende Schicht sichtbar), `test_light_layer_colour_differs_per_stage`, `test_effects_off_stops_motion` (Schichten sichtbar, `process` aus), `test_stage_is_edge_to_edge_at_720`, `test_log_keeps_nine_lines_at_720x1280` (Protokollhöhe ≥ 9 × Zeilenhöhe), `test_fast_steps_are_not_delayed` (zwei `_tue` direkt hintereinander führen beide Schritte aus), `test_settings_toggle_effects_persists`.
- [ ] Überblenden höchstens 0,2 s; bei laufendem Auto-Kampf und wenn der vorige Tween noch läuft: `sofort`.
- [ ] Rot, umsetzen, grün, Commit.

### Task 5: Kampf auf der Bühne

**Files:** Modify `scenes/raid/raid_bildschirm.gd` (`_baue_kampf`, `_zeige_fenster`), `scenes/ui/ui.gd`; Test `tests/test_ui_spiel.gd`, `tests/test_auto_kampf.gd` (nur Oberflächenteile).

**Interfaces – Produces:** `UI.unterfenster(eltern: Control, name: String, oben: float) -> VBoxContainer` (Fenster, das erst unterhalb von `oben` beginnt, ohne Abdunklung darüber). Kampf-, Ereignis- und Beute-Fenster nutzen es mit `oben = Bühnenunterkante`.

- [ ] Tests: `test_fight_window_leaves_stage_uncovered` (Rechteck des Fensters schneidet die Bühne nicht), `test_enemy_bars_on_stage_match_fight`, `test_tapping_enemy_selects_target`, `test_fight_buttons_unchanged` (bisherige Knotennamen der Aktionen vorhanden), `test_hit_flash_does_not_block_input`, `test_event_and_loot_windows_leave_stage_uncovered`.
- [ ] Rot, umsetzen, grün, Commit.

### Task 6: Raster-Baustein

**Files:** Create `scenes/ui/fach.gd`, `scenes/ui/raster.gd`, `tests/test_raster.gd`; Modify `tests/run_tests.gd`.

**Interfaces – Produces:**
- `class_name Fach extends Button`: `func zeige(s: ItemStack) -> void` (null = leer); Knoten `bild`, `menge`, `zustand`, `fund`
- `class_name Raster extends GridContainer`: `func _init(spalten := 5, kante := 128)`; `func zeige(stapel: Array, plaetze: int, rand := Color(0,0,0,0)) -> void`; `signal gewaehlt(index: int)`; Fächer heißen `fach_<i>`; Zahl der Fächer `max(plaetze, stapel.size())`

- [ ] Tests: `test_grid_has_one_slot_per_place`, `test_grid_grows_beyond_places`, `test_slot_shows_count_only_above_one`, `test_slot_marks_raid_find_but_not_meds`, `test_condition_bar_only_for_items_with_condition`, `test_empty_slot_emits_nothing`, `test_five_columns_fit_672`.
- [ ] Rot, umsetzen, grün, Commit.

### Task 7: Inventar, Beute und Lager als Raster

**Files:** Modify `scenes/ui/inventar_panel.gd`; Test `tests/test_ui_spiel.gd`, `tests/test_review.gd` (betroffene Fälle).

**Interfaces – Consumes:** `Raster`, `Fach`, `Bilder`. **Produces:** Knoten `raster_meins`, `raster_fund`, `raster_lager`, `ausruestung` (Figur mit `platz_<name>`), `detail` (mit den bisherigen Aktionsknöpfen unter ihren bisherigen Namen), `gewicht`, `plaetze`.

- [ ] Tests: `test_loot_shows_found_and_own_in_separate_grids`, `test_tapping_found_takes_it`, `test_window_closes_after_last_found`, `test_storage_grid_blue_and_grows`, `test_detail_lists_all_previous_actions`, `test_weapon_detail_shows_magazine_and_attachments`, `test_fight_mode_filters_to_food_drink_meds`, `test_equipment_slots_show_equipped`, `test_28_places_scroll_without_overflow`.
- [ ] Rot, umsetzen, grün, Commit.

### Task 8: Händler als Raster

**Files:** Modify `scenes/handel/handel.gd`; Test `tests/test_ui_fortschritt.gd`.

- [ ] Tests: `test_offer_grid_shows_price_under_image`, `test_buy_and_sell_confirmations_unchanged`, `test_locked_offer_is_greyed_with_level`.
- [ ] Knotennamen `kauf_<i>`, `verkauf_<i>`, `verkauf_eins`, `verkauf_alle`, `warnung`, `geld` bleiben. Rot, umsetzen, grün, Commit.

### Task 9: Charakter-Erstellung mit Figur und Tasche

**Files:** Modify `scenes/erstellen/erstellen.gd`; Test `tests/test_ui_start.gd`.

- [ ] Tests: `test_eight_packages_in_two_rows`, `test_selected_package_shows_figure_and_bag`, `test_bag_lists_everything_the_package_brings` (auch Angelegtes und Aufsätze), `test_creation_fits_720x1280_without_scrolling` (Mindesthöhe des Inhalts ≤ 1232 für jedes der acht Pakete).
- [ ] Paketwahl 2×4 mit Figuren in Pixelgröße 2, Tasche `Raster.new(7, 96)`. Rot, umsetzen, grün, Commit.

### Task 10: Übrige Bildschirme und gemeinsames Thema

**Files:** Modify `scenes/ui/ui.gd` (`thema()`), `scenes/basis/basis.gd`, `scenes/auswahl/auswahl.gd`, `scenes/ergebnis/ergebnis.gd`, `scenes/perks/perks.gd`; Create `assets/ui/` (Rahmen, Knopf normal/gedrückt/gesperrt als 9-Feld-Bilder), `assets/schrift/` (OFL-Schrift für Überschriften samt Lizenzdatei); Test `tests/test_ui_start.gd`, `tests/test_ui_fortschritt.gd`, `tests/test_review.gd`.

- [ ] Tests: `test_base_shows_cellar_image`, `test_slot_shows_package_figure`, `test_section_list_shows_way_images`, `test_theme_colours_come_from_palette`, `test_pressed_button_looks_different`, Schrifttest läuft für beide Schriften.
- [ ] Schriftwahl und Rahmen sind Teil von Stapel 5 (Vorschau). Rot, umsetzen, grün, Commit.

### Task 11: Maße auf zwei Formaten und Bildschirmfotos

**Files:** Create `tests/test_layout.gd`, `tools/fotos.sh`, `tools/fotos.gd`; Modify `tests/run_tests.gd`.

- [ ] Test `test_nothing_leaves_screen` für jeden Bildschirm (Auswahl, Erstellung, Basis, Raid, Kampf mit 3 Gegnern, Beute, Lager, Händler, Perks, Ergebnis) auf 720×1280 und 720×1600: kein sichtbarer Knoten außerhalb des Fensters.
- [ ] Test `test_wide_device_centres_stage` auf 900×1280.
- [ ] `tools/fotos.sh`: im Codespace das Spiel mit Software-Darstellung (xvfb) starten, `tools/fotos.gd` stellt jeden Bildschirm her und speichert PNGs nach `build/fotos/`. Gelingt das nicht: Ruling, Skizzen per PIL.
- [ ] Grün, Commit.

### Task 12: Bilder in Stapeln (läuft neben Task 1 bis 11)

**Files:** Create `assets/orte/*.png` (21 + `weg_05`, `weg_06`, `weg_07`, `basis`), `assets/gegner/*.png` (10), `assets/figuren/*.png` (8), `assets/items/*.png` (85), `tools/bild.sh` (lädt ein fertiges PixelLab-Bild an seinen Platz und prüft das Maß), `tools/blatt.py` (Vorschaublatt); Modify `core/bilder.gd` (`GROSSE_GEGNER`), `tests/test_bilder.gd`, `docs/grafik/stimmung.md` (Beschreibungen je Kennung).

- [ ] Stapel 1: Kaiserfeld-Schauplätze, `weg_07`, `basis` → Blatt an den Spieler → nach Freigabe einchecken.
- [ ] Stapel 2: Kaltwasser, Stellwerk, `weg_06`, `weg_05`.
- [ ] Stapel 3: zehn Gegner, acht Figuren (Rucksack nicht orange).
- [ ] Stapel 4: 85 Gegenstände in drei Blättern.
- [ ] Nach dem letzten Stapel Test `test_every_id_has_image_of_right_size` (alle Orte, Gegner, Gegenstände, Pakete, drei Wegbilder, Basis; Maße laut Global Constraints) und `test_no_placeholder_left`. Grün, Commit.

### Task 13: Abschluss

- [ ] Stapel 5: Bildschirmfotos aller Bildschirme, Schrift, App-Symbol (`icon.png`, Android-Symbole in `export_presets.cfg`) → Freigabe.
- [ ] Version 0.3.0 (`export_presets.cfg` Code 3), `README.md`, Hinweis zur Herkunft der Bilder.
- [ ] `bash tools/ct.sh` grün, Push, GitHub-Tests grün, `gh workflow run build.yml`, signieren, `adb install -r`, nicht starten.
