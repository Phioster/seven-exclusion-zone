# Abschnitt 1 „Kern“ – Bauplan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Eine installierbare erste Version von SEVEN: EXCLUSION ZONE: Charakter anlegen, in Sektion 07 Kaiserfeld Schritt für Schritt laufen, Ereignisse erleben, rundenbasiert kämpfen (mit abgesichertem Auto-Kampf), umkehren oder sterben, und nach App-Neustart exakt weiterspielen.

**Architecture:** Alle Spielregeln sind reine `RefCounted`-Klassen in `core/` ohne Szenenbezug und werden kopflos getestet. Alle Inhalte (Gegenstände, Gegner, Sektion, Schauplätze, Ereignisse, Beute, Pakete) sind JSON-Dateien in `data/`, geladen vom Autoload `Database`. Szenen in `scenes/` zeigen nur den Zustand an und rufen Regeln auf. Der gesamte Spielzustand eines Charakters (inklusive laufendem Raid und Kampf) ist ein Dictionary, das nach jeder Aktion atomar gespeichert wird.

**Tech Stack:** Godot 4.7.2 stable, GDScript, Renderer `gl_compatibility`, Hochformat 720×1280 (`canvas_items`, Aspekt `expand`), Android arm64. Tests über eigenen kopflosen Testläufer. Bau über GitHub Actions.

**Spec:** `docs/superpowers/specs/2026-11-30-schritt-survival-design.md` und `docs/welt/sektionen.md`

## Global Constraints

- Paketname `org.phioster.sevenzone`, App-Name „SEVEN“, Version 0.1.0. Paketname und Signier-Schlüssel ändern sich nie mehr.
- Signier-Schlüssel nur in `~/.sevenzone-release/` (Keystore + `password.txt`), nie im Repo.
- Kein Export, kein Import, kein Testlauf auf dem Handy: Tests im Codespace (`tools/ct.sh`), APK über GitHub Actions (`tools/install.sh`).
- Kein roter CI-Lauf: vor jedem Push `tools/ct.sh` grün.
- APK mit `adb install -r` installieren, App nicht starten.
- Alle Texte im Spiel deutsch; Bezeichner im Code deutsch oder englisch, aber einheitlich wie hier im Plan.
- Keine Werbung, keine Käufe, keine Netzwerkzugriffe.
- Alle Zahlen stehen in `data/*.json` oder als benannte Konstanten oben in der Regelklasse, nie verstreut.
- JSON macht aus Ganzzahlen Fließkommazahlen: beim Laden mit `int()` wandeln; Vergleiche in Tests über `JSON.stringify(x, "", true)`.
- Exportfilter: `include_filter="data/*.json,data/**/*.json"` – sonst fehlen die Daten in der APK.
- Klassen nicht wie eingebaute Godot-Klassen nennen (`Noise`, `Container`, `Node` …).
- Keine Attributionszeilen in Commits.
- Kein Tod ohne Vorwarnung (Spec §8): ungewählter Schaden lässt mindestens 1 Leben.
- Spielstände müssen in späteren Versionen ladbar bleiben: Versionsfeld + Migrationskette ab Tag eins.

## Review Focus

1. **App wird mitten in einer Kampfrunde beendet** – nach Neustart exakt derselbe Stand, kein doppelter Zug, keine doppelte Beute. Test in Task 12.
2. **Auto-Kampf und tödlicher Schaden** – kein Seed darf im Auto-Modus zum Tod führen, ohne dass vorher ein Halt kam. Massentest in Task 10.
3. **Volles Inventar bei Beute** – nichts geht stillschweigend verloren; Rest bleibt im Beute-Fenster. Test in Task 3 und 14.
4. **Sackgasse** – überladen, erschöpft, ohne Essen: Es gibt immer eine erlaubte Aktion (wegwerfen, rasten, umkehren). Simulationstest in Task 17.
5. **Alter oder kaputter Spielstand** – wird beiseitegelegt, nie überschrieben; der Slot erscheint als „beschädigt“, die anderen Slots funktionieren. Test in Task 12.

---

## Dateistruktur

```
project.godot, export_presets.cfg, .gitignore, README.md
.devcontainer/devcontainer.json
.github/workflows/test.yml, build.yml
tools/test.sh, ct.sh, sign.sh, install.sh
tests/test_case.gd, run_tests.gd, test_*.gd
autoload/database.gd, save_manager.gd, einstellungen.gd
core/rng.gd, item_stack.gd, inventar.gd, werte.gd, charakter.gd,
     beute.gd, raid.gd, schritt_regeln.gd, ereignis_regeln.gd,
     kampf.gd, auto_kampf.gd, ausgang.gd, spielstand.gd
data/items.json, gegner.json, pakete.json, beute.json, orte.json,
     ereignisse.json, texte.json, sektionen/07_kaiserfeld.json
scenes/main.{gd,tscn}
scenes/auswahl/…, erstellen/…, basis/…, raid/…, kampf/…, inventar/…, ergebnis/…
scenes/ui/balken.gd, grosser_knopf.gd, thema.tres
```

---

### Task 1: Projektgerüst, Testläufer, Repo, CI

**Files:** `project.godot`, `export_presets.cfg`, `.gitignore`, `.devcontainer/devcontainer.json`, `.github/workflows/test.yml`, `.github/workflows/build.yml`, `tools/*.sh`, `tests/test_case.gd`, `tests/run_tests.gd`, `tests/test_smoke.gd`, `tests/test_project_settings.gd`, `scenes/main.tscn`, `scenes/main.gd`, `README.md`

**Interfaces – Produces:**
- `TestCase` (extends RefCounted): `tree: SceneTree`, `assert_true(c, msg="")`, `assert_false`, `assert_eq(a, b, msg="")`, `assert_almost_eq(a, b, eps=0.001, msg="")`, `assert_between(v, lo, hi)`, `spawn(node) -> Node` (hängt an Root, räumt auf), `frames(n)` (await), `cleanup()`.
- `tests/run_tests.gd`: `SUITES`-Liste; ruft jede `test_*`-Methode; Ausgabe endet mit `N Tests, M fehlgeschlagen`.
- `tools/test.sh`: grün nur bei `0 fehlgeschlagen` und ohne `SCRIPT ERROR`/`SUITE KAPUTT`.
- `tools/ct.sh`: packt den Baum, schiebt ihn in den Codespace (Name in `tools/.codespace`), Import, dann `tools/test.sh`.

- [ ] **Step 1:** Tests schreiben.
```gdscript
# test_smoke.gd
func test_runner_works(): assert_eq(1 + 1, 2)
# test_project_settings.gd
func test_portrait():
    assert_eq(ProjectSettings.get_setting("display/window/size/viewport_width"), 720)
    assert_eq(ProjectSettings.get_setting("display/window/size/viewport_height"), 1280)
    assert_eq(ProjectSettings.get_setting("display/window/handheld/orientation"), 1)  # portrait
func test_name(): assert_eq(ProjectSettings.get_setting("application/config/name"), "SEVEN")
func test_export_includes_data():
    var t := FileAccess.get_file_as_string("res://export_presets.cfg")
    assert_true(t.contains('include_filter="data/*.json,data/**/*.json"'))
    assert_true(t.contains('package/unique_name="org.phioster.sevenzone"'))
```
- [ ] **Step 2:** Projektdateien, Testläufer, Tools, Workflows, Devcontainer (Ubuntu + sshd-Feature + Godot 4.7.2 + Exportvorlagen) anlegen. `main.tscn` zeigt vorerst nur den Titel.
- [ ] **Step 3:** Keystore erzeugen: `keytool -genkeypair` nach `~/.sevenzone-release/sevenzone.keystore`, Alias `sevenzone`, Passwort zufällig nach `password.txt` (chmod 600).
- [ ] **Step 4:** Öffentliches Repo `Phioster/seven-exclusion-zone` anlegen (vom Spieler freigegeben), Codespace erstellen, Name nach `tools/.codespace`.
- [ ] **Step 5:** `tools/ct.sh` → Expected: `5 Tests, 0 fehlgeschlagen`.
- [ ] **Step 6:** Commit, Push, CI grün abwarten.

---

### Task 2: Zufall und Datenbank

**Files:** `core/rng.gd`, `autoload/database.gd`, `data/items.json`, `data/gegner.json`, `tests/test_rng.gd`, `tests/test_database.gd`

**Interfaces – Produces:**
- `Rng.new(seed: int)`; `randf() -> float`; `randi_range(a, b) -> int`; `chance(p: float) -> bool` (p in 0..1); `pick_weighted(gewichte: Dictionary) -> Variant` (Schlüssel mit Gewicht ≤ 0 nie); `to_dict() -> Dictionary` / `static from_dict(d) -> Rng` (setzt exakt fort).
- `Database` (Autoload): `item(id: String) -> Dictionary` (leer wenn unbekannt), `has_item(id)`, `all_items() -> Array`, `gegner(id) -> Dictionary`, `tabelle(name: String) -> Variant` (rohe JSON-Datei nach Namen, z. B. `"pakete"`), `sektion(nr: int) -> Dictionary`.
- Item-Felder: `id, name, kat, gewicht, stapel, wert, selten (0..2)` plus je Kategorie: Essen/Trinken/Med `wirkung {leben, hunger, durst, energie, strahlung, waerme, heilt: [zustand…], risiko_krank}`; Waffe `{art: nahkampf|pistole|flinte|gewehr, schaden, treffer, schuesse, magazin, kaliber, laut, verschleiss}`; Rüstung `{platz: helm|weste, schutz, waerme}`; Rucksack `{plaetze, tragkraft}`; Kleidung entfällt in Abschnitt 1 (Wärme kommt aus Weste/Jacke als Rüstung); Dokument `{text}`.
- Kategorien `kat`: `essen, trinken, med, munition, waffe, ruestung, rucksack, material, werkzeug, wertsache, dokument, quest`.

Mindestinhalt `items.json` (alle Namen deutsch, mitteleuropäisch): 6 Essen, 4 Trinken, Meds (Verband, Druckverband, Schmerzmittel, Antibiotikum, Kohletabletten, Jodtabletten, Verbandskasten), Nahkampf (Küchenmesser, Brecheisen, Beil), Pistole 9 mm, alte Dienstpistole, Doppelflinte, Kleinkalibergewehr, Jagdgewehr, Rohrwaffe, Munition (9 mm, .22, Schrot, 7,62), Arbeitsjacke, Schutzweste leicht, Bauhelm, Rucksäcke (Stoffbeutel, Wanderrucksack, großer Rucksack), Material (Schrott, Nägel, Draht, Klebeband, Stoff, Glühlampe, Batterie), Werkzeug (Dietrich, Feuerzeug, Geigerzähler, einfacher Detektor), Wertsachen (Armbanduhr, Silberbesteck, Bargeld), 4 Dokumente (Brief, Evakuierungsbescheid, Schichtplan der Zeche, Fahrplan).

- [ ] **Step 1:** Tests.
```gdscript
func test_same_seed_same_sequence(): # 20 Werte zweier Rng.new(7) identisch
func test_state_roundtrip_continues():
    var a := Rng.new(3); a.randf(); var b := Rng.from_dict(JSON.parse_string(JSON.stringify(a.to_dict())))
    assert_almost_eq(a.randf(), b.randf(), 0.0)
func test_pick_weighted_never_zero_weight(): # 500 Züge aus {"a":1,"b":0} → nie "b"
func test_pick_weighted_distribution(): # {"a":3,"b":1}, 4000 Züge → Anteil a zwischen 0.70 und 0.80
func test_all_items_valid():
    for it in db.all_items():
        assert_true(it.id != "" and it.name != ""); assert_true(it.gewicht >= 0.0); assert_true(int(it.stapel) >= 1)
        assert_true(KATEGORIEN.has(it.kat), it.id)
func test_ids_unique()
func test_weapons_have_combat_fields() # schaden>0, 0<treffer<=100, schuesse>=1; Schusswaffe: magazin>=1, Kaliber existiert als Munition
func test_unknown_item_empty(): assert_true(db.item("gibtsnicht").is_empty())
func test_documents_have_text()
```
- [ ] **Step 2:** `tools/ct.sh` → Expected: FAIL (Klassen fehlen).
- [ ] **Step 3:** `Rng` (eigener Zustand über `RandomNumberGenerator.state`), `Database`, Daten.
- [ ] **Step 4:** `tools/ct.sh` → Expected: alle grün.
- [ ] **Step 5:** Commit.

---

### Task 3: Gegenstandsstapel und Inventar

**Files:** `core/item_stack.gd`, `core/inventar.gd`, `tests/test_inventar.gd`

**Interfaces – Produces:**
- `ItemStack`: Felder `id: String, n: int, zustand: float (0..100, Standard 100), gebracht: bool, geladen: int, geladen_gefunden: int, mods: Dictionary`. `static make(id, n=1, gebracht=false, zustand=100.0)`, `data() -> Dictionary`, `gewicht() -> float` (inkl. geladener Munition), `to_dict()` (Schlüssel `id,n,z,b,l,lf,m`), `static from_dict(d)`.
- `Inventar`: Konstanten `BASIS_PLAETZE := 8`, `BASIS_TRAGKRAFT := 20.0`, `LANGSAM_AB := 1.0`, `STOPP_AB := 1.5`. Felder `stapel: Array[ItemStack]`, Ausrüstung `waffe, nahkampf, helm, weste, rucksack: ItemStack` (nullable), `bonus_tragkraft: float`.
  - `plaetze() -> int`, `tragkraft() -> float`, `gewicht() -> float`, `last() -> float` (gewicht/tragkraft)
  - `add(id, n, gebracht=false, zustand=100.0) -> int` (gibt zurück, wie viele **nicht** passten; füllt erst vorhandene Stapel gleicher Herkunft)
  - `add_stack(s: ItemStack) -> bool`
  - `remove(id, n) -> Vector2i` (x = gefunden entfernt, y = gebracht entfernt; Gefundenes zuerst)
  - `count_of(id) -> int`, `ausruestung() -> Array[ItemStack]`
  - `anlegen(index: int) -> bool` (tauscht mit bisheriger Ausrüstung; verweigert, wenn danach Plätze nicht reichen)
  - `kann_gehen() -> bool` (`last() < STOPP_AB`), `ist_langsam() -> bool`
  - `to_dict()` / `static from_dict(d)`

- [ ] **Step 1:** Tests.
```gdscript
func test_add_stacks_until_max()            # 7 Verbände bei stapel 5 → zwei Stapel 5+2
func test_add_returns_overflow()            # 8 Plätze voll → add(...) == n, nichts geändert
func test_found_and_brought_separate()      # add(x,1,true) + add(x,1,false) → 2 Stapel
func test_remove_found_first()              # remove → Vector2i(1,0) solange Gefundenes da
func test_weight_includes_loaded_ammo()
func test_backpack_raises_slots_and_carry()
func test_overload_levels()                 # last 0.9 → nicht langsam; 1.2 → langsam, kann gehen; 1.6 → kann nicht gehen
func test_equip_swaps_and_keeps_condition()
func test_equip_smaller_backpack_refused_when_full()
func test_roundtrip(): assert_eq(JSON.stringify(Inventar.from_dict(JSON.parse_string(JSON.stringify(inv.to_dict()))).to_dict(),"",true), JSON.stringify(inv.to_dict(),"",true))
```
- [ ] **Step 2:** Rot ansehen. **Step 3:** Implementieren. **Step 4:** Grün. **Step 5:** Commit.

---

### Task 4: Überlebenswerte und Zustände

**Files:** `core/werte.gd`, `tests/test_werte.gd`

**Interfaces – Produces:** `Werte`
- Felder (alle 0..100): `leben, energie, hunger, durst, waerme, strahlung`; `zustaende: Dictionary` (Name → verbleibende Schritte oder -1); Namen `blutung_leicht, blutung_schwer, krank, vergiftet, strahlenkrank, erschoepft`.
- `max_leben() -> float` = `100 - strahlung * 0.3 + bonus_leben`.
- `schritt(ctx: Dictionary) -> Array[String]` – ein Schritt von 10 Minuten; `ctx = {ueberladen: bool, ziel_waerme: float, in_basis: bool}`; gibt Meldungen zurück.
- `kampfrunde() -> void` (Blutung und Energie im Kampf).
- `schaden(menge: float, gewaehlt: bool) -> float` – bei `gewaehlt == false` bleibt mindestens 1 Leben.
- `wirkung(w: Dictionary, faktor := 1.0) -> bool` – wendet eine Item-Wirkung an; `false`, wenn sie nichts ändern würde (dann wird nichts verbraucht).
- `naechster_schritt_toedlich(ctx) -> bool`.
- `tot() -> bool`; `to_dict()` / `from_dict`.

Konstanten (pro Schritt): Hunger −0.7, Durst −1.0, Energie −0.8 (überladen −1.6), Wärme nähert sich `ziel_waerme` um 3; Heilung +0.5 nur wenn Hunger, Durst, Wärme alle > 50 und keine Blutung/Krankheit; Hunger 0 oder Durst 0: je −1 Leben; Blutung leicht −1, schwer −3; krank: keine Heilung, −0.3; vergiftet: −1.5 für 20 Schritte; Strahlung ≥ 60 → `strahlenkrank` −0.5; Wärme 0: −0.5 und 10 % Chance `krank` (Rng wird übergeben: `schritt(ctx, rng)`); Energie 0 → `erschoepft`. Kampfrunde: leicht −1, schwer −2, Energie −1.5. In der Basis ändern sich Hunger, Durst, Strahlung nicht.

- [ ] **Step 1:** Tests.
```gdscript
func test_regen_only_when_fed_watered_warm()   # alle >50 → +0.5; Hunger 40 → 0
func test_starving_and_thirst_damage()         # beide 0 → −2 pro Schritt
func test_bleed_light_and_heavy()
func test_radiation_lowers_max_hp()            # strahlung 50 → max 85, leben wird gekappt
func test_radiation_sickness_from_60()
func test_poison_ends_after_20_steps()
func test_overloaded_drains_energy_double()
func test_energy_zero_sets_exhausted()
func test_warmth_moves_toward_target_by_3()
func test_unchosen_damage_leaves_1_hp(): w.leben = 10; w.schaden(50, false); assert_almost_eq(w.leben, 1.0)
func test_chosen_damage_can_kill()
func test_effect_bandage_useless_without_bleed(): assert_false(w.wirkung({"heilt": ["blutung_leicht"]}))
func test_effect_factor_scales_healing()       # faktor 1.25 → Leben +25 statt +20
func test_next_step_lethal_warning()           # leben 2.5, schwere Blutung → true
func test_base_freezes_hunger_thirst_radiation()
func test_roundtrip()
```
- [ ] **Step 2–5:** Rot, implementieren, grün, Commit.

---

### Task 5: Charakter und Startpakete

**Files:** `core/charakter.gd`, `data/pakete.json`, `tests/test_charakter.gd`

**Interfaces – Produces:** `Charakter`
- Felder `name: String, paket: String, hart: bool, xp: int, karma: int, vorteile: Array[String], inventar: Inventar, lager: Array[ItemStack], werte: Werte, minuten: int` (Spieluhr, Start 8:00 = 480), `erstellt_version: int`.
- `static neu(name: String, paket_id: String, hart: bool) -> Charakter`
- `level() -> int` = `1 + floor(sqrt(xp / 50.0))`; `hat(vorteil: String) -> bool`
- `to_dict()` / `static from_dict(d)`
- Konstanten `LAGER_PLAETZE := 30`, `MAX_NAME := 16`.
- `pakete.json`: je Paket `{id, name, geschichte (2–3 Sätze), ausruestung: {waffe, nahkampf, weste, helm, rucksack}, items: [[id, n], …], vorteile: [..], hinweis_spaeter: bool}`.
- Vorteil-Kennungen: `heilung_plus` (Meds ×1.25), `treffer_plus` (+10), `schloss_plus` (+20), `jagd_plus`, `basteln_plus`, `handel_plus`, `flucht_plus` (+15), `strahlung_minus` (Strahlungsaufnahme ×0.5), `artefakt_plus`, `tragkraft_minus` (−4 kg). In Abschnitt 1 wirken: `heilung_plus, treffer_plus, schloss_plus, flucht_plus, strahlung_minus, tragkraft_minus, jagd_plus` (mehr Beute von Hunden). Die anderen sind gespeichert und im Erstellbildschirm mit „wirkt ab späterer Version“ markiert.

- [ ] **Step 1:** Tests.
```gdscript
func test_eight_packages(): assert_eq(db.tabelle("pakete").size(), 8)
func test_every_package_builds_valid_character()  # alle Item-IDs existieren, Gewicht ≤ Tragkraft, Plätze reichen; gebracht ist noch false (wird erst beim Raid-Start gesetzt)
func test_streuner_loadout()   # Pistole 9 mm geladen, 2 Verbände, 1 Konserve, 1 Wasser
func test_sanitaeter_has_no_firearm_and_heal_bonus()
func test_forscher_carry_reduced()
func test_name_trimmed_and_limited()  # "  Max  " → "Max"; 30 Zeichen → 16; leer → "Namenlos"
func test_level_formula(): c.xp = 200; assert_eq(c.level(), 3)
func test_roundtrip()
```
- [ ] **Step 2–5:** Rot, implementieren, grün, Commit.

---

### Task 6: Beutetabellen

**Files:** `core/beute.gd`, `data/beute.json`, `tests/test_beute.gd`

**Interfaces – Produces:**
- `Beute.wuerfle(tabelle_id: String, rng: Rng, qualitaet := 0.0) -> Array[ItemStack]` – `qualitaet` (0..1) verschiebt Gewichte zugunsten seltener Einträge: Gewicht × `(1 + qualitaet * selten)`.
- `Beute.kleinfund(rng) -> ItemStack` (Tabelle `kleinfund`).
- Tabelle: `{wuerfe: [min, max], eintraege: [{id, gewicht, n: [min, max]}]}`. Waffen und Rüstung aus Beute haben Zustand 30–85. Gefundenes ist nie `gebracht`.
- Tabellen für Abschnitt 1: `kleinfund, fund, versteck, ort_arbeitersiedlung, ort_zechenhof, ort_dorfkern, ort_kleingarten, ort_bahnhof, ort_feldmark, gegner_hund, gegner_pluenderer, gegner_einzelgaenger, gegner_infizierter`. Inhalt nach „Beute“ in `docs/welt/sektionen.md` §2.

- [ ] **Step 1:** Tests: gleicher Seed gleiche Beute; Anzahl in Grenzen; alle IDs existieren; Zustand 30–85 bei Waffen/Rüstung; `qualitaet 1.0` liefert über 2000 Würfe mehr seltene Items als `0.0`; jede Ort-Tabelle hat mindestens einen Eintrag aus ihrem Thema (Zechenhof → `werkzeug` oder `material`; Kleingarten → `essen`).
- [ ] **Step 2–5:** Rot, implementieren, grün, Commit.

---

### Task 7: Raid-Zustand und Schritt-Regeln

**Files:** `core/raid.gd`, `core/schritt_regeln.gd`, `data/sektionen/07_kaiserfeld.json`, `data/texte.json`, `tests/test_schritt.gd`

**Interfaces – Produces:**
- `Raid`: Felder `sektion: int, tiefe: int, max_tiefe: int, rueckweg: bool, wetter: String ("klar"|"regen"|"kaelte"), pech: int, nach_kampf: bool, offen: Dictionary` (anstehendes Ereignis, leer = keins), `kampf: Dictionary` (leer = kein Kampf; Zustand von `Kampf`), `xp: int, log: Array[String]` (max 50), `rng: Rng, beendet: String ("" | "heim" | "tot")`. `to_dict()` / `from_dict`.
- `SchrittRegeln`:
  - `static start(c: Charakter, sektion: int, seed: int) -> Raid` – markiert alles im Inventar als `gebracht`.
  - `static erlaubt(r: Raid, c: Charakter) -> Dictionary` – `{weiter: bool, umkehren: bool, rasten: bool, grund: String, warnung: String}`; `weiter` ist false bei offenem Ereignis, Kampf, `erschoepft` oder Überladung ≥ 1.5; `warnung` nicht leer, wenn `naechster_schritt_toedlich`.
  - `static weiter(r, c) -> void` – ein Schritt: Zeit +10 min (langsam: +15), Werte ticken, Tiefe +1 bzw. −2 auf dem Rückweg, Wetterwechsel, Ereignis würfeln und in `r.offen` legen oder direkt ins Log schreiben; bei Tiefe 0 auf dem Rückweg `beendet = "heim"`; stirbt die Figur durch Werte, `beendet = "tot"`.
  - `static umkehren(r) -> void` (schaltet `rueckweg` um; jederzeit außer im Kampf/offenem Ereignis)
  - `static rasten(r, c) -> void` – 6 Schritte Zeit, Energie +25, Wärme +15, 8 % Überfall (Kampf beginnt, Gegner zuerst, ungewählter Schaden).
  - `static ziel_waerme(r, c) -> float` – Tag klar 70, Nacht −25, Regen −15, Kälte −30, plus Wärme der Kleidung.
  - `static ist_nacht(minuten) -> bool` (21:00–06:00).
- Sektion-JSON: `{nr, name, gefahr, orte: [...], gewichte: {nichts, fund, versteck, ort, gegner, ueberlebender, anomalie, strahlung, besonders}, gegner: {id: gewicht}, tiefe_gegner_plus, nacht_gegner_faktor, kleinfund_chance, pech_plus, pech_max}`.
- Startgewichte Kaiserfeld: nichts 46, fund 12, versteck 6, ort 12, gegner 10, ueberlebender 6, anomalie 1, strahlung 1, besonders 6. Gegner: Hund 45, Plünderer 35, Einzelgänger 18, Infizierter 2. `tiefe_gegner_plus` 0.4 je Tiefe (max +10), `nacht_gegner_faktor` 1.5, `kleinfund_chance` 0.12, `pech_plus` 2, `pech_max` 20.
- Rückweg: nur `nichts` 80, `gegner` (halbes Gewicht), `ueberlebender` 4; kein Kleinfund.
- XP: +1 für jeden Schritt, der `max_tiefe` erhöht.

- [ ] **Step 1:** Tests.
```gdscript
func test_start_marks_everything_brought()
func test_step_advances_time_depth_and_vitals()     # 480→490, tiefe 0→1, hunger 100→99.3
func test_slow_when_overloaded_takes_15_min()
func test_cannot_walk_when_stop_overloaded()        # erlaubt().weiter == false, grund nicht leer
func test_cannot_walk_with_open_event()
func test_return_reduces_depth_by_2_and_ends_home() # tiefe 5 → 3 → 1 → 0, beendet "heim"
func test_turn_around_again_goes_deeper()
func test_no_finds_on_return()                      # 300 Rückweg-Schritte (Tiefe künstlich hoch) → nie fund/versteck/ort, kein Kleinfund
func test_no_fight_right_after_fight()              # nach_kampf = true → nächster Schritt nie "gegner"
func test_pity_raises_find_weight_and_resets()
func test_night_and_depth_raise_enemy_weight()
func test_lethal_warning_before_step()
func test_death_by_vitals_ends_raid_dead()
func test_same_seed_same_raid()                     # 60 Schritte, zwei Läufe, Log identisch
func test_rest_gives_energy_costs_hour()
func test_event_distribution_matches_weights()      # 5000 Schritte ohne Auflösung: Anteil "nichts" 0.40–0.52, "gegner" 0.07–0.16
func test_raid_roundtrip()
```
- [ ] **Step 2–5:** Rot, implementieren, grün, Commit.

---

### Task 8: Ereignisse auflösen

**Files:** `core/ereignis_regeln.gd`, `data/orte.json`, `data/ereignisse.json`, `tests/test_ereignisse.gd`

**Interfaces – Produces:**
- Offenes Ereignis (in `Raid.offen`): `{typ, titel, text, optionen: [{id, text, risiko: String (leer oder z. B. "40 % Verletzung"), aktiv: bool}], daten: {...}, beute: [ItemStack-Dicts]}`.
- `EreignisRegeln.erzeuge(typ: String, r: Raid, c: Charakter) -> Dictionary`
- `EreignisRegeln.waehle(r: Raid, c: Charakter, option_id: String) -> void` – ändert Zustand, schreibt Log, schließt das Ereignis oder ersetzt es durch ein Folge-Ereignis (z. B. Beute-Fenster, Kampf).
- `EreignisRegeln.nimm(r, c, index: int) -> bool`, `nimm_alles(r, c) -> int` (Rest), `lege_ab(r, c, inv_index: int) -> void`, `beute_schliessen(r) -> void`.
- Typen und Optionen:
  - `fund`: Beute-Fenster.
  - `versteck`: 60 % offen; 30 % verschlossen → „Dietrich benutzen (Chance X %)“ (60, mit `schloss_plus` 80; Fehlschlag verbraucht den Dietrich), „Aufbrechen (laut: 30 % lockt jemanden an)“ nur mit Brecheisen, „Lassen“; 10 % Falle → 50 % bemerkt (Optionen „Entschärfen 70 %“, „Lassen“), sonst 15 ungewählter Schaden und danach offen.
  - `ort`: „Durchsuchen (30 Minuten)“ → Zeit +3 Schritte ohne Tiefe, Beute aus Ort-Tabelle, je Ort `begegnung_chance` (Kampf oder Überlebender); „Weitergehen“.
  - `ueberlebender`: 10 % sofort feindlich (Kampf). Sonst „Tauschen“ (ein Angebot: gibt A, will B; nur aktiv, wenn B vorhanden), „Helfen“ (wenn er etwas braucht: Item abgeben, Karma +2, 40 % Gegengabe), „Weitergehen“, „Überfallen“ (Kampf, Karma −3).
  - `anomalie`: „Umgehen (20 Minuten)“, „Durchgehen (40 % Verletzung)“ → gewählter Schaden 20.
  - `strahlung`: „Durchgehen (+15 Strahlung)“ (mit `strahlung_minus` +7.5), „Umgehen (30 Minuten)“.
  - `besonders`: die sechs Ereignisse aus `docs/welt/sektionen.md` §2 als Daten in `ereignisse.json`: `{id, text, optionen: [{id, text, risiko, ergebnisse: [{gewicht, text, wirkung: {beute_tabelle?, item?, schaden?, kampf?, karma?, xp?, dokument?}}]}]}`. Der Briefkasten gibt ein Dokument.
- `orte.json`: je Ort `{id, name, text, beute_tabelle, begegnung_chance, gegner: {…}}` für die sechs Schauplätze.
- XP: Fund +1, Ort durchsucht +3, Versteck geöffnet +2.

- [ ] **Step 1:** Tests.
```gdscript
func test_find_opens_loot_window_and_take_moves_item()
func test_take_into_full_inventory_keeps_item_in_window()   # nimm → false, Beute unverändert
func test_take_all_returns_rest_count()
func test_drop_in_window_adds_to_loot()                     # abgelegtes bleibt bis zum Schließen nehmbar
func test_locked_cache_pick_success_and_failure_consumes_pick()
func test_pick_option_inactive_without_lockpick()
func test_unnoticed_trap_leaves_1_hp()                      # leben 5 → 1
func test_place_search_costs_30_min_no_depth_change()
func test_place_uses_its_own_loot_table()
func test_survivor_trade_swaps_items_and_requires_wanted_item()
func test_survivor_help_gives_karma(), test_rob_starts_fight_and_costs_karma()
func test_anomaly_shows_risk_text_and_walk_through_can_kill()   # Risiko-Text nicht leer; gewählt → darf töten
func test_radiation_field_halved_for_forscher()
func test_six_special_events_exist_and_resolve()            # jede Option jedes Ereignisses 50× auflösen, kein Fehler, Ereignis danach geschlossen oder Folge-Ereignis
func test_mailbox_gives_document()
func test_every_option_with_damage_has_risk_text()
```
- [ ] **Step 2–5:** Rot, implementieren, grün, Commit.

---

### Task 9: Kampf

**Files:** `core/kampf.gd`, `tests/test_kampf.gd` (Gegnerdaten in `data/gegner.json` aus Task 2 ergänzen)

**Interfaces – Produces:** `Kampf` (statische Regeln auf dem Dictionary `r.kampf`)
- Zustand: `{gegner: [{id, leben, name}], runde: int, verstaerkung: bool, erster_zug_gegner: bool, auto: bool, log: [String], vorbei: String ("" | "sieg" | "flucht" | "tot")}`.
- `Kampf.beginne(r, c, gegner_ids: Array, ueberfall := false) -> void`
- `Kampf.aktionen(r, c) -> Dictionary` – `{schuss_koerper, schuss_kopf, nahkampf, item, nachladen, fliehen: {aktiv: bool, chance: int, text: String}}`
- `Kampf.tue(r, c, aktion: String, arg := -1) -> void` – Spieleraktion, danach Zug aller lebenden Gegner, danach `Werte.kampfrunde()`; bei Sieg Beute-Ereignis in `r.offen`, `r.nach_kampf = true`, XP.
- `Kampf.flucht_chance(r, c) -> int` – `50 + (15 wenn flucht_plus) − 10 × (Gegner − 1) − 15 wenn langsam − 10 wenn Energie < 25`, begrenzt 10..90. Hunde: −10 (schnell).
- `Kampf.max_gegner_schaden(r, c) -> float` – höchstmöglicher Schaden aller lebenden Gegner in einem Zug nach Rüstung.
- Regeln: Trefferchance = Waffe `treffer` + 10 (`treffer_plus`) − 25 (Kopf) − Zustandsabzug (unter 70: bis −15) − 10 bei Energie < 25, begrenzt 5..95. Kopf ×2 Schaden. `schuesse` Schüsse pro Runde, jeder kostet eine Patrone (zuerst `geladen_gefunden`). Ladehemmung nur bei Zustand < 70: Chance `(70 − zustand) / 70 × 0.15`; kostet die Runde. Verschleiß pro Schuss. Nachladen und Item kosten die Runde. Nahkampf braucht keine Munition, ist leise. Laute Waffe: pro Runde 8 % Verstärkung (einmal pro Kampf, höchstens 3 Gegner). Rüstung senkt Schaden um `schutz % × zustand/100` und verliert Zustand. Gegnertreffer können Blutung auslösen (`blutung_chance`, `schwer_anteil`), Infizierte zusätzlich 15 % `krank`. Fehlgeschlagene Flucht: Gegner ziehen. Überfall: Gegner ziehen zuerst mit ungewähltem Schaden.
- Gegner (`gegner.json`): `{id, name, leben, schaden: [min, max], treffer, angriffe, blutung_chance, schwer_anteil, xp, beute_tabelle, flucht_malus}` – Hund 30 Leben, 6–10, Treffer 70, 1 Angriff, XP 4; Plünderer 50, 8–14, 55, XP 8; Einzelgänger 60, 10–16, 60, XP 10; Infizierter 80, 12–18, 65, XP 15.

- [ ] **Step 1:** Tests.
```gdscript
func test_body_shot_uses_ammo_and_damages()       # Rng-Seed mit Treffer; geladen −schuesse
func test_head_shot_lower_chance_double_damage()
func test_found_rounds_fired_first()
func test_no_jam_at_70_or_above()                 # 2000 Runden, nie Ladehemmung
func test_jam_rate_capped_at_15_percent()         # Zustand 0, 4000 Runden → Anteil 0.11–0.19
func test_reload_takes_round_and_moves_ammo()
func test_melee_needs_no_ammo_and_is_silent()     # nie Verstärkung
func test_reinforcement_at_most_once_and_max_3()
func test_armor_reduces_damage_and_wears()
func test_flee_chance_formula()                   # 1 Plünderer → 50; flucht_plus → 65; 2 Gegner → 40; Grenzen 10/90
func test_failed_flee_gives_enemies_a_turn(), test_successful_flee_ends_fight_no_loot()
func test_victory_opens_loot_and_sets_after_fight()
func test_ambush_first_strike_leaves_1_hp()
func test_player_death_ends_raid_dead()
func test_max_enemy_damage_upper_bound()          # 3000 Gegnerzüge: nie mehr Schaden als max_gegner_schaden
func test_item_use_in_fight_costs_round()
func test_fight_state_roundtrip()
```
- [ ] **Step 2–5:** Rot, implementieren, grün, Commit.

---

### Task 10: Auto-Kampf mit Absicherung

**Files:** `core/auto_kampf.gd`, `autoload/einstellungen.gd`, `tests/test_auto_kampf.gd`

**Interfaces – Produces:**
- `Einstellungen` (Autoload): `auto_schwelle: int` (Standard 40, erlaubt 20..80), `vibration: bool`; speichert in `user://einstellungen.json`.
- `AutoKampf.stopp_grund(r, c, schwelle: int) -> String` – leer = weiter. Gründe in dieser Reihenfolge: `"toedlich"` (`max_gegner_schaden + Blutung der Runde >= leben`), `"leben"` (Leben < schwelle % von max), `"blutung"` (schwere Blutung), `"munition"` (Waffe leer und keine passende Munition), `"klemmt"`, `"verstaerkung"`.
- `AutoKampf.naechste_aktion(r, c) -> String` – `schuss_koerper`, sonst `nachladen`, sonst `nahkampf`.
- `AutoKampf.runde(r, c, schwelle) -> String` – prüft **vor** der Aktion; bei Grund: `r.kampf.auto = false`, Grund zurück, keine Aktion. Sonst Aktion ausführen und danach erneut prüfen (für die Anzeige).
- Der Auto-Kampf benutzt nie Items und flieht nie.

- [ ] **Step 1:** Tests.
```gdscript
func test_stops_below_threshold()
func test_stops_when_next_enemy_turn_could_kill_even_above_threshold()   # Leben 60 %, 3 Gegner mit hohem Schaden
func test_stops_on_heavy_bleed(), test_stops_without_ammo(), test_stops_on_jam(), test_stops_on_reinforcement()
func test_auto_reloads_when_empty_with_ammo()
func test_auto_never_uses_items_or_flees()         # Inventar-Meds unverändert nach 200 Auto-Runden
func test_auto_flag_off_after_stop()
func test_threshold_clamped_20_80()
func test_no_death_in_auto_mode_mass():
    # 3000 Seeds × zufällige Gegnergruppe (1–3) × zufällige Startleben 20–100:
    # AutoKampf.runde bis Stopp/Sieg. Niemals c.werte.tot(), solange auto lief.
```
- [ ] **Step 2–5:** Rot, implementieren, grün, Commit.

---

### Task 11: Ausgang – Heimkehr und Tod

**Files:** `core/ausgang.gd`, `tests/test_ausgang.gd`

**Interfaces – Produces:**
- `Ausgang.heimkehr(c: Charakter, r: Raid) -> Dictionary` – `{xp: int, gefunden: Array[ItemStack]}`; alle `gebracht`-Marken gelöscht, `c.xp += r.xp`.
- `Ausgang.tod(c, r) -> Dictionary` – `{xp: int, verloren: Array[ItemStack]}`.
  - Normal: bleibt alles mit `gebracht == true` außer Kategorie `essen`/`trinken`; `geladen_gefunden` wird entfernt; Abnutzung und Verbrauch bleiben.
  - Hart: Inventar und Ausrüstung leer; Lager bleibt.
  - Beide: `c.xp += r.xp / 2` (abgerundet); Hart-Bonus +25 % XP wird schon beim Verdienen gutgeschrieben (`Raid.xp_plus(n, c)`).
  - Werte nach Tod: Leben 50 % von max, Hunger/Durst mindestens 40, Blutungen und Vergiftung weg, Strahlung bleibt.
- Hart-Modus Beute: `qualitaet += 0.15` in allen Beutewürfen (in Task 7/8 über `SchrittRegeln.qualitaet(r, c)`: Tiefe × 0.02, max 0.6, plus Hart-Bonus).
- Notausrüstung: Hat ein Charakter in der Basis weder Waffe noch Nahkampfwaffe, liegt im Lager ein Küchenmesser bereit (verhindert Sackgasse im harten Modus).

- [ ] **Step 1:** Tests: Heimkehr behält alles und löscht Marken; Tod normal verliert Gefundenes, Essen, Trinken, gefundene Patronen im Magazin; behält Abnutzung; Tod hart leert Inventar, Lager unverändert; halbe XP; Hart +25 % XP; Notmesser; Werte nach Tod; Liste `verloren` vollständig.
- [ ] **Step 2–5:** Rot, implementieren, grün, Commit.

---

### Task 12: Speichern

**Files:** `core/spielstand.gd`, `autoload/save_manager.gd`, `tests/test_speichern.gd`

**Interfaces – Produces:**
- `Spielstand.VERSION := 1`; `Spielstand.packe(c: Charakter, r: Raid) -> Dictionary` (`{version, charakter, raid | null}`); `Spielstand.entpacke(d) -> Dictionary` (`{ok: bool, charakter, raid}`); `Spielstand.migriere(d) -> Dictionary` – Kette `MIGRATIONEN: Array[Callable]`, Index = Ausgangsversion; unbekannte höhere Version → `ok = false`; prüft, dass alle Item-IDs existieren (unbekannte → `ok = false`).
- `SaveManager` (Autoload): `ordner := "user://chars"` (als Variable, für Tests umstellbar); `slots() -> Array` (3 Einträge: `{frei: bool, beschaedigt: bool, name, level, hart, im_raid}`), `speichere(slot: int, c, r) -> bool`, `lade(slot) -> Dictionary`, `loesche(slot)`.
- Atomar: nach `slot_N.json.tmp` schreiben, dann umbenennen. Kaputte oder nicht migrierbare Datei wird nach `slot_N.json.bak` verschoben, der Slot erscheint als `beschaedigt` (frei zum Neuanlegen erst nach Bestätigung im UI).
- Gespeichert wird nach jeder Regel-Aktion (Schritt, Ereigniswahl, Kampfrunde, Inventaränderung, Basisaktion) und bei `NOTIFICATION_APPLICATION_PAUSED`/`WM_CLOSE_REQUEST`.

- [ ] **Step 1:** Tests.
```gdscript
func test_roundtrip_character_and_running_raid_identical_json()
func test_resume_mid_fight_continues_identically():
    # Raid mit Kampf, 2 Runden; packe → JSON → entpacke; in beiden Kopien dieselbe Aktion → identischer Zustand (JSON-Vergleich)
func test_resume_with_open_loot_window_no_duplicate_loot()
func test_atomic_write_leaves_no_tmp()
func test_corrupt_file_moved_to_bak_slot_marked_damaged_others_fine()
func test_newer_version_rejected_not_overwritten()
func test_unknown_item_id_rejected()
func test_migration_chain_runs()          # Testmigration 0→1 einhängen, Version-0-Datei laden
func test_three_slots_independent(), test_delete_slot()
func test_slot_summary_fields()
```
- [ ] **Step 2–5:** Rot, implementieren, grün, Commit.

---

### Task 13: Oberfläche – Grundbausteine, Auswahl, Erstellen

**Files:** `scenes/ui/thema.tres`, `scenes/ui/balken.gd`, `scenes/ui/grosser_knopf.gd`, `scenes/auswahl/auswahl.{gd,tscn}`, `scenes/erstellen/erstellen.{gd,tscn}`, `scenes/main.gd`, `tests/test_ui_start.gd`

**Interfaces – Produces:**
- `main.gd`: `zeige(name: String, daten := {})` wechselt zwischen `auswahl, erstellen, basis, raid, ergebnis`; hält `slot, charakter, raid`; `speichern()`.
- Layout-Regeln für alle Bildschirme: Bedienelemente in der unteren Bildschirmhälfte; Knöpfe mindestens 96 px hoch und 16 px Abstand; an den unteren Rand verankert (funktioniert bei 16:9 bis 21:9); Schrift mindestens 28 px; sicherer Bereich (`DisplayServer.get_display_safe_area`) wird beachtet.
- Auswahl: 3 Slot-Karten (Name, Level, Modus, „im Raid“), „Neu“, „Löschen“ mit Rückfrage, Hinweis bei beschädigtem Slot.
- Erstellen: Namensfeld, 8 Pakete als Liste mit Geschichte, Ausrüstung, Vorteil/Nachteil und ggf. „wirkt ab späterer Version“, Schalter „Harter Modus“ mit Erklärung, „Anlegen“.

- [ ] **Step 1:** Tests: Szenen laden ohne Fehler; bei 720×1280 und 720×1600 liegen alle Knöpfe im sichtbaren Bereich und sind ≥ 96 px hoch; Anlegen erzeugt Slot-Datei und wechselt zur Basis; Löschen fragt nach; Start mit laufendem Raid im Slot öffnet direkt den Raid.
- [ ] **Step 2–5:** Rot, bauen, grün, Commit.

---

### Task 14: Oberfläche – Raid, Ereignis, Inventar und Beute

**Files:** `scenes/raid/raid.{gd,tscn}`, `scenes/raid/szene_bild.gd`, `scenes/raid/ereignis_panel.{gd,tscn}`, `scenes/inventar/inventar_panel.{gd,tscn}`, `tests/test_ui_raid.gd`

**Aufbau (von oben nach unten):** Kopfzeile (Sektion, Tiefe, Uhrzeit, Wetter) · Szenenbild (Platzhalter: Farbfläche nach Tageszeit, Figur als Rechteck, Symbol für Ereignis) · Wertebalken (Leben, Energie, Hunger, Durst, Wärme, Strahlung) und Zustands-Symbole · Protokoll (letzte Einträge, neuester unten) · Knopfleiste: **Weiter** (groß, unten Mitte), Umkehren, Rasten, Rucksack.

- Der Weiter-Knopf zeigt Warnung (rot, Text) bei `erlaubt().warnung`, und den Grund, wenn gesperrt.
- Ereignis-Panel: Titel, Text, Optionsknöpfe mit Risiko-Text; inaktive Optionen ausgegraut mit Grund.
- Inventar-/Beute-Panel: Liste mit Name, Anzahl, Gewicht, Zustand; Antippen öffnet Aktionen (Benutzen, Anlegen, Ablegen/Wegwerfen, Nehmen, Lesen bei Dokumenten); Kopf zeigt Plätze und Gewicht/Tragkraft; „Alles nehmen“.
- Nach jeder Aktion: `main.speichern()`.

- [ ] **Step 1:** Tests: Weiter-Tipp erhöht Tiefe und Log; offenes Ereignis zeigt Panel und sperrt Weiter; Optionstipp ruft `EreignisRegeln.waehle`; volles Inventar → Item bleibt im Beutefenster und Meldung „Kein Platz“ bzw. „Zu schwer“ (passend); Teilaufnahme meldet „Nur n aufgenommen“; Dokument lesen zeigt Text; Warnung sichtbar bei tödlichem nächsten Schritt; Layout-Test wie Task 13; `beendet` wechselt zum Ergebnisbildschirm.
- [ ] **Step 2–5:** Rot, bauen, grün, Commit.

---

### Task 15: Oberfläche – Kampf

**Files:** `scenes/kampf/kampf_panel.{gd,tscn}`, `tests/test_ui_kampf.gd`

- Anzeige: Gegner mit Lebensbalken, eigene Werte, Waffe mit Magazin/Reserve/Zustand, Kampfprotokoll.
- Knöpfe: Körper, Kopf (je mit Trefferchance), Nahkampf, Item, Nachladen, Fliehen (mit Chance), **Auto** (Umschalter).
- Auto: Timer 0,6 s pro Runde ruft `AutoKampf.runde`; bei Stopp: Auto aus, Vibration (`Input.vibrate_handheld(150)` wenn Einstellung an), deutliche Meldung mit Grund („Auto gestoppt: Leben unter 40 %“).
- Einstellungen (Zahnrad im Raid): Auto-Schwelle per Schieber 20–80 %, Vibration an/aus.

- [ ] **Step 1:** Tests: Kampf im Raid zeigt Panel; Knöpfe lösen Aktionen aus; inaktive Aktionen gesperrt; Auto läuft Runden und stoppt mit sichtbarer Meldung bei Schwelle; nach Stopp ist Auto aus; Schieber ändert `Einstellungen.auto_schwelle`; Sieg zeigt Beute; Tod wechselt zum Ergebnis.
- [ ] **Step 2–5:** Rot, bauen, grün, Commit.

---

### Task 16: Oberfläche – Basis und Ergebnis

**Files:** `scenes/basis/basis.{gd,tscn}`, `scenes/basis/lager_aktionen.gd`, `scenes/ergebnis/ergebnis.{gd,tscn}`, `tests/test_ui_basis.gd`

**Interfaces – Produces:**
- `LagerAktionen.ins_lager(c, inv_index) -> bool`, `ins_inventar(c, lager_index) -> bool`, `schlafen(c, bis: String) -> void` (`"morgen"` = 6:00, `"abend"` = 20:00; Leben auf max, Energie 100, Blutung leicht weg; Hunger/Durst sinken um die Hälfte der normalen Schritt-Rate).
- Basis-Bildschirm „Kellerunterschlupf“: Charakterkopf (Name, Level, XP, Modus, Uhrzeit), Werte, Knöpfe Lager, Rucksack, Schlafen, **Aufbruch** (Sektion 07 Kaiserfeld; andere Sektionen als „gesperrt“ sichtbar), Zurück zur Auswahl. In der Basis kann man Items benutzen und Ausrüstung wechseln.
- Aufbruch gesperrt mit Grund bei: Überladung ≥ 1.5.
- Ergebnis: „Zurück im Unterschlupf“ mit gefundener Beute und XP, oder „Du bist gestorben“ mit verlorenen Dingen und XP; Knopf „Weiter“ zur Basis.

- [ ] **Step 1:** Tests: Verschieben Lager↔Inventar mit vollen Grenzen; Schlafen stellt Uhr und heilt; Aufbruch startet Raid und speichert; gesperrte Sektionen nicht startbar; Ergebnis listet Beute bzw. Verluste; Layout-Test.
- [ ] **Step 2–5:** Rot, bauen, grün, Commit.

---

### Task 17: Inhalt Kaiserfeld und Balance-Simulation

**Files:** `data/texte.json`, `data/ereignisse.json`, `data/orte.json`, `data/beute.json` (Feinschliff), `tests/test_inhalt.gd`, `tests/test_simulation.gd`

- Texte: mindestens 40 Stimmungstexte für „nichts“ (Tag/Nacht/Regen getrennt), je Ort 3 Ankunftstexte, je Gegner 3 Auftrittstexte; ruhig und melancholisch nach `docs/welt/sektionen.md` §2 („Atmosphäre“). Deutsche Alltagsdetails (Bushaltestelle, Garagenhof, Schrebergarten).
- Simulation: ein Bot spielt Raids nur über die Regeln (`erlaubt`, `weiter`, `waehle`, `Kampf.tue`). Bot-Regel: geht bis Tiefe N, nimmt alles was passt, heilt bei Bedarf, flieht unter 30 % Leben, kehrt dann um.

- [ ] **Step 1:** Tests.
```gdscript
func test_text_counts()                         # Mindestmengen oben
func test_all_text_placeholders_resolve()       # kein "{" im ausgegebenen Log über 2000 Schritte
func test_sim_no_dead_end():                    # 400 Raids, je max 400 Aktionen: nie ein Zustand ohne erlaubte Aktion
func test_sim_cautious_run_mostly_survives():   # Streuner, Tiefe 15: Überlebensrate 0.80–0.98
func test_sim_deep_run_is_dangerous():          # Streuner, Tiefe 60: Überlebensrate 0.25–0.75
func test_sim_every_package_can_do_a_short_run() # jedes der 8 Pakete, Tiefe 10: Überlebensrate ≥ 0.70
func test_sim_loot_grows_with_depth()           # mittlerer Beutewert Tiefe 40 > Tiefe 10
func test_sim_mutants_infected_rare()           # Anteil Infizierter an Gegnern < 0.05
```
- [ ] **Step 2:** Rot ansehen (Texte fehlen, Balance unbekannt).
- [ ] **Step 3:** Inhalte schreiben; Zahlen in den JSON-Dateien anpassen, bis die Simulation in den Grenzen liegt. Regeln werden dabei nicht geändert.
- [ ] **Step 4:** `tools/ct.sh` → alle grün. **Step 5:** Commit.

---

### Task 18: Bauen, installieren, übergeben

**Files:** `README.md`, `.github/workflows/build.yml` (Feinschliff)

- [ ] **Step 1:** `tools/ct.sh` grün, Push, CI-Test grün abwarten.
- [ ] **Step 2:** `tools/install.sh` – startet den Bau-Workflow, lädt das Artefakt, signiert mit `tools/sign.sh`, `adb install -r`. Expected: `Success`. App nicht starten.
- [ ] **Step 3:** In der APK prüfen, dass `data/sektionen/07_kaiserfeld.json` enthalten ist (`unzip -l`).
- [ ] **Step 4:** README: Arbeitsweise, Ort des Schlüssels, Stand, Bedienung.
- [ ] **Step 5:** Codespace stoppen. Commit, Push.
