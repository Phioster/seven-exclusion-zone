# Abschnitt 2: Fortschritt – Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Level mit 35 Perks, Bargeld mit drei Händlern und die Sektionen 06 Kaltwasser und 05 Stellwerk, so dass sich der Charakter über viele Raids spürbar entwickelt.

**Architecture:** Perks und Paket-Vorteile sind Daten, die benannte Boni liefern. Eine einzige Klasse `Boni` führt alle Quellen zusammen und begrenzt sie; die Regeln in `core/` fragen nur noch Boni ab. Händler, Sektionen und Erfahrungsquellen sind ebenfalls Daten. Bildschirme entstehen wie bisher im Code.

**Tech Stack:** Godot 4.7.2, GDScript, JSON-Daten, eigener Headless-Testläufer (`bash tools/ct.sh` im Codespace).

**Spec:** `docs/superpowers/specs/2026-11-30-abschnitt-2-fortschritt-design.md` (Nachtrag zu `2026-11-30-schritt-survival-design.md`; Perk-Zahlen aus `docs/spiel/perks.md`; Welt aus `docs/welt/sektionen.md` Abschnitte 3 und 4).

## Global Constraints

- Sprache im Spiel und im Code-Kommentar: Deutsch. Bezeichner deutsch wie im Bestand.
- Regeln nur in `core/` als `RefCounted`, Inhalte nur in `data/*.json`, Bildschirme im Code (kein neues `.tscn`).
- Tests zuerst, rot gesehen, dann Code. Tests laufen nur im Codespace: `bash tools/ct.sh`. Nichts auf dem Handy exportieren oder testen.
- Kein Push mit roten Tests. Commits ohne Attributionszeilen.
- Spielstand-Version 2; ein Stand der Version 1 muss laden (Test mit echter v1-Struktur).
- JSON macht aus Ganzzahlen Fließkommazahlen: beim Laden mit `int()` lesen, Kommazahlen auf 0,001 runden.
- Nur Zeichen verwenden, die die Schrift kann (der Test `test_font_can_draw_every_character_used` prüft das).
- Knöpfe in Rollbereichen brauchen `MOUSE_FILTER_PASS`; große Knöpfe mindestens 96 px hoch.
- Perk-Zahlen exakt aus `docs/spiel/perks.md`; „Guter Schlaf“ gibt es nicht. 35 Perks, 70 Punkte.
- Obergrenzen: Flucht höchstens 90 %, Treffer höchstens 95 %, gesamte Schadensminderung höchstens 70 %, Hunger/Durst/Energie-Verbrauch nie unter 50 %, Strahlung nie unter 30 % des Grundwerts.
- Senkungen werden multipliziert, Prozentpunkte addiert.
- Unverschuldeter Schaden lässt mindestens 1 Leben. Die Auto-Kampf-Sicherung bleibt unverändert und rechnet mit denselben Schadenswerten wie der Kampf.
- Keine Aufsätze im Handel oder in der Beute. Kein Erfahrungsgewinn durch Handeln, Schlafen oder Lagern.
- App-Version nach Abschluss: 0.2.0.

## Review Focus

1. **Charakter aus Abschnitt 1 mit viel Erfahrung nach der alten Kurve:** lädt, behält seine Erfahrung, bekommt Level und Perkpunkte nach der neuen Kurve, keine negativen Punkte. → Test in Task 2.
2. **Alle 29 wirksamen Perks auf Stufe 2 plus Paket-Vorteil:** keine Chance über der Obergrenze, kein Verbrauch unter der Untergrenze, Schaden nie 0. → Test in Task 4.
3. **Kaufen und sofort Verkaufen, auch mit Feilscher 2, Schrottkenner 2 und Schmuggler:** bringt nie Gewinn, für keinen Gegenstand bei keinem Händler. → Test in Task 8.
4. **Bargeld teils im Rucksack, teils im Lager, Kauf scheitert an vollem Rucksack:** Geld wird nicht abgezogen, Bestand nicht verringert. → Test in Task 8.
5. **App wird im Aufstiegs-Moment beendet (Ergebnis-Bildschirm):** Erfahrung, Level und Perkpunkte sind gespeichert, kein doppeltes Gutschreiben beim Neustart. → Test in Task 7.

---

## Dateien

| Datei | Aufgabe |
|---|---|
| `data/perks.json` (neu) | 35 Perks: `id, name, kat, bonus, art, werte[2], text[2], ab` |
| `data/vorteile.json` (neu) | Paket-Vorteile als Boni: `id -> {bonus, art, wert}` |
| `core/boni.gd` (neu) | `Boni`: zentrale Verrechnung und Obergrenzen |
| `core/charakter.gd` | Perks, Perkpunkte, Kurve, „erstes Mal“, Händlerstand |
| `core/erfahrung.gd` (neu) | `Erfahrung`: Kurve, Heimkehr-Bonus, Erstes-Mal-Boni |
| `core/handel.gd` (neu) | `Handel`: Preise, Kaufen, Verkaufen, Auffüllen |
| `data/haendler.json` (neu) | drei Händler mit Warengruppen, Angebot, Level-Stufen |
| `data/sektionen/06_kaltwasser.json`, `05_stellwerk.json` (neu) | Sektionsdaten |
| `data/gegner.json`, `items.json`, `beute.json`, `orte.json`, `ereignisse.json`, `texte.json` | neue Inhalte |
| `scenes/perks/perks.gd` (neu) | Perk-Bildschirm |
| `scenes/handel/handel.gd` (neu) | Händler-Bildschirm |
| `scenes/basis/basis.gd`, `scenes/ergebnis/ergebnis.gd` | Knöpfe, Aufstiegs-Anzeige, Sektionsliste |
| `core/spielstand.gd` | Version 2, Migration 1→2 |
| `tests/test_boni.gd`, `test_perks.gd`, `test_erfahrung.gd`, `test_handel.gd`, `test_sektionen.gd`, `test_ui_fortschritt.gd` (neu) | Tests; in `tests/run_tests.gd` eintragen |

## Bonus-Namen (verbindlich für alle Tasks)

| Bonus | Art | Quelle (Perk / Vorteil) |
|---|---|---|
| `flucht` | punkte | Leichtfuß 8/15; `flucht_plus` 15 |
| `treffer` | punkte | Ruhige Hand 5/10; `treffer_plus` 10 |
| `dietrich` | punkte | Schlossknacker 15/30; `schloss_plus` 20 |
| `tragkraft` | punkte (kg) | Packesel 2/4; `tragkraft_minus` −4 |
| `falle_bemerken` | punkte | Wachsam 25/50 (Grundwert 50) |
| `hunger_durst` | senkung | Zäh 0,10/0,20 |
| `energie_schritt` | senkung | Eisenlunge 0,10/0,20 |
| `energie_kampf` | senkung | Kampferprobt 0,10/0,20 |
| `kaelte` | senkung | Wetterfest 0,15/0,30 |
| `schaden_erhalten` | senkung | Deckungssucher 0,05/0,10 |
| `klemmen` | senkung | Nerven aus Stahl 0,20/0,40 |
| `abnutzung` | senkung | Pfleglich 0,15/0,30 |
| `gewicht` | senkung | Platzsparend 0,05/0,10 |
| `strahlung` | senkung | Strahlenkundig 0,10/0,20; `strahlung_minus` 0,5 |
| `zustand_schaden` | senkung | Robuster Körper 0,10/0,20 |
| `mangel_schaden` | senkung | Abgehärtet 0,10/0,20 |
| `krankheit` | senkung | Krankheitsresistent 0,15/0,30 |
| `kauf` | senkung | Feilscher 0,05/0,10; `handel_plus` 0,10 |
| `auffuellen` | senkung | Guter Kontakt 0,10/0,20 |
| `nahkampf` | mehr | Messerkämpfer 0,15/0,30 |
| `ruestung` | mehr | Rüstungsexperte 0,05/0,10 |
| `heilung` | mehr | Feldscher 0,15/0,30; `heilung_plus` 0,25 |
| `kleinfund` | mehr | Spürnase 0,10/0,20 |
| `verkauf_material` | mehr | Schrottkenner 0,10/0,20 |
| `nachladen_frei` | chance | Schnelllader 0,15/0,30 |
| `ueberfall_abwehr` | chance | Wachsam 0,50/1,00 |
| `tiere_bemerken` | chance | Jägerblick 0,10/0,20 |
| `ort_extra` | chance | Ortskenntnis 0,10/0,20 |
| `material_extra` | chance | Resteverwerter 0,15/0,30 |
| `verband_sparen` | chance | Erste Hilfe 0,15/0,30 |

Wachsam liefert zwei Boni; ein Perk darf deshalb in `perks.json` eine Liste `boni: [{bonus, art, werte}]` tragen.
Perks mit `ab: "werkbank"` oder `"funk"` haben keine Boni und sind nicht kaufbar.

---

### Task 1: Boni-Rechnung und Perk-Daten

**Files:** Create `data/perks.json`, `data/vorteile.json`, `core/boni.gd`, `tests/test_boni.gd`. Modify `autoload/database.gd` (Tabellen `perks`, `vorteile`), `core/charakter.gd`, `tests/run_tests.gd`.

**Interfaces:**
- Produces:
  - `Charakter.perks: Dictionary` (Perk-ID → Stufe 1|2), in `to_dict`/`from_dict` unter `"perks"`.
  - `Boni.summe(c: Charakter, bonus: String) -> float` – Summe aller Quellen der Arten `punkte` und `chance` (chance auf 0..1 begrenzt).
  - `Boni.faktor(c: Charakter, bonus: String) -> float` – Art `senkung`: Produkt aller `(1 − wert)`, nach unten begrenzt durch `Boni.UNTERGRENZE` (`hunger_durst`, `energie_schritt`, `energie_kampf`: 0,5; `strahlung`: 0,3; sonst 0,1). Art `mehr`: `1 + Summe`.
  - `Boni.perk(id: String) -> Dictionary`, `Boni.alle_perks() -> Array`, `Boni.KATEGORIEN: Array[String]` in Dokument-Reihenfolge.

- [ ] **Step 1: Tests schreiben** (`tests/test_boni.gd`)

```gdscript
func test_perk_data_complete() -> void:
	var alle := Boni.alle_perks()
	assert_eq(alle.size(), 35)
	var spaeter := 0
	for p in alle:
		assert_true(Boni.KATEGORIEN.has(str(p.kat)), p.id)
		assert_eq((p.text as Array).size(), 2, p.id)
		if str(p.get("ab", "")) != "":
			spaeter += 1
			assert_true((p.get("boni", []) as Array).is_empty(), p.id)
		else:
			for b in p.boni:
				assert_eq((b.werte as Array).size(), 2, p.id)
				assert_true(float(b.werte[1]) > float(b.werte[0]), p.id)
	assert_eq(spaeter, 6)
	assert_true(Boni.perk("guter_schlaf").is_empty())

func test_no_perks_means_neutral() -> void:
	var c := Charakter.neu("T", "streuner", false)
	assert_eq(Boni.summe(c, "flucht"), 0.0)
	assert_eq(Boni.faktor(c, "hunger_durst"), 1.0)
	assert_eq(Boni.faktor(c, "heilung"), 1.0)

func test_levels_use_document_values() -> void:
	var c := Charakter.neu("T", "streuner", false)
	c.perks = {"zaeh": 1, "leichtfuss": 2, "feldscher": 1}
	assert_almost_eq(Boni.faktor(c, "hunger_durst"), 0.9)
	assert_eq(Boni.summe(c, "flucht"), 15.0)
	assert_almost_eq(Boni.faktor(c, "heilung"), 1.15)

func test_package_advantage_and_perk_combine() -> void:
	var s := Charakter.neu("T", "schmuggler", false)
	s.perks = {"leichtfuss": 2}
	assert_eq(Boni.summe(s, "flucht"), 30.0)
	var f := Charakter.neu("T", "forscher", false)
	f.perks = {"strahlenkundig": 2}
	assert_almost_eq(Boni.faktor(f, "strahlung"), 0.4)

func test_reduction_has_floor() -> void:
	var c := Charakter.neu("T", "forscher", false)
	c.vorteile.append_array(["strahlung_minus", "strahlung_minus"])
	assert_almost_eq(Boni.faktor(c, "strahlung"), 0.3)

func test_wachsam_gives_two_boni() -> void:
	var c := Charakter.neu("T", "streuner", false)
	c.perks = {"wachsam": 1}
	assert_eq(Boni.summe(c, "falle_bemerken"), 25.0)
	assert_almost_eq(Boni.summe(c, "ueberfall_abwehr"), 0.5)
```

- [ ] **Step 2:** `bash tools/ct.sh` → erwartet ROT (Boni unbekannt).
- [ ] **Step 3:** `data/perks.json` mit allen 35 Perks nach der Tabelle oben und den Texten aus `docs/spiel/perks.md` (IDs klein, ohne Umlaute: `zaeh, packesel, leichtfuss, eisenlunge, wetterfest, ruhige_hand, messerkaempfer, schnelllader, deckungssucher, nerven_aus_stahl, kampferprobt, spuernase, wachsam, ortskenntnis, schlossknacker, resteverwerter, jaegerblick, pfleglich, waffenwart, ruestungsexperte, improvisationstalent, werkzeugprofi, platzsparend, feldscher, strahlenkundig, robuster_koerper, erste_hilfe, abgehaertet, krankheitsresistent, feilscher, schrottkenner, guter_kontakt, werkstattmeister, organisator, funkexperte`). `data/vorteile.json` nach der Tabelle. `Boni` implementieren.
- [ ] **Step 4:** `bash tools/ct.sh` → GRUEN.
- [ ] **Step 5:** Commit „Boni-Rechnung und Perk-Daten“.

### Task 2: Level-Kurve, Perkpunkte, Spielstand Version 2

**Files:** Create `core/erfahrung.gd`, `tests/test_erfahrung.gd`. Modify `core/charakter.gd`, `core/spielstand.gd`, `tests/test_charakter.gd`, `tests/test_speichern.gd`.

**Interfaces:**
- Produces:
  - `Erfahrung.fuer_level(level: int) -> int` – Gesamterfahrung für dieses Level. Startformel: Schritt zum nächsten Level `30 + 10·(L−1)`, also Level 2 = 30, Level 3 = 70, Level 5 = 180, Level 10 = 630. (Task 13 darf die zwei Konstanten `ERSTER_SCHRITT`, `ZUWACHS` ändern.)
  - `Erfahrung.level(xp: int) -> int`; `Charakter.level()` ruft es.
  - `Charakter.perk_punkte() -> int` = `level() − 1 − Summe der gekauften Stufen`, nie unter 0.
  - `Charakter.kann_kaufen(id: String) -> String` – `""` wenn möglich, sonst Grund (`"Keine Perkpunkte"`, `"Schon voll ausgebaut"`, `"Kommt später"`, `"Unbekannt"`).
  - `Charakter.kaufe_perk(id: String) -> bool` – erhöht die Stufe um 1, ruft `aktualisiere_boni()`.
  - `Charakter.aktualisiere_boni()` setzt `inventar.bonus_tragkraft = (level−1) + Boni.summe(c,"tragkraft")` und `werte.bonus_leben = 2·(level−1)`.
  - `Spielstand.VERSION = 2`, `MIGRATIONEN = {1: _v1_nach_v2}`: ergänzt `perks: {}`, `entdeckt: {}`, `haendler: {}`.

- [ ] **Step 1: Tests**

```gdscript
# test_erfahrung.gd
func test_curve_start_values() -> void:
	assert_eq(Erfahrung.fuer_level(1), 0)
	assert_eq(Erfahrung.fuer_level(2), 30)
	assert_eq(Erfahrung.fuer_level(3), 70)
	assert_eq(Erfahrung.fuer_level(5), 180)
	assert_eq(Erfahrung.level(29), 1)
	assert_eq(Erfahrung.level(30), 2)
	assert_eq(Erfahrung.level(179), 4)

func test_all_70_points_reachable() -> void:
	assert_true(Erfahrung.fuer_level(71) < 60000)

func test_level_gives_carry_life_and_point() -> void:
	var c := Charakter.neu("T", "streuner", false)
	var leben := c.werte.max_leben()
	var trag := c.inventar.tragkraft()
	c.xp = Erfahrung.fuer_level(4)
	c.aktualisiere_boni()
	assert_almost_eq(c.inventar.tragkraft(), trag + 3.0)
	assert_almost_eq(c.werte.max_leben(), leben + 6.0)
	assert_eq(c.perk_punkte(), 3)

func test_buy_perk_spends_point_and_needs_stage_one() -> void:
	var c := Charakter.neu("T", "streuner", false)
	assert_eq(c.kann_kaufen("zaeh"), "Keine Perkpunkte")
	c.xp = Erfahrung.fuer_level(3)
	assert_true(c.kaufe_perk("zaeh"))
	assert_true(c.kaufe_perk("zaeh"))
	assert_eq(int(c.perks.zaeh), 2)
	assert_eq(c.perk_punkte(), 0)
	c.xp = Erfahrung.fuer_level(9)
	assert_eq(c.kann_kaufen("zaeh"), "Schon voll ausgebaut")
	assert_eq(c.kann_kaufen("waffenwart"), "Kommt später")
	assert_false(c.kaufe_perk("gibt_es_nicht"))

func test_packesel_raises_carry() -> void:
	var c := Charakter.neu("T", "streuner", false)
	c.xp = Erfahrung.fuer_level(3)
	var trag := c.inventar.tragkraft()
	c.kaufe_perk("packesel"); c.kaufe_perk("packesel")
	assert_almost_eq(c.inventar.tragkraft(), trag + 4.0)

# test_speichern.gd (Review Focus 1)
func test_v1_save_migrates_with_points_from_new_curve() -> void:
	var c := Charakter.neu("Alt", "soldat", true)
	c.xp = 800   # alte Kurve: Level 5
	var d := {"version": 1, "charakter": c.to_dict(), "raid": null}
	d.charakter.erase("perks"); d.charakter.erase("entdeckt"); d.charakter.erase("haendler")
	var e := Spielstand.entpacke(d)
	assert_eq(str(e.get("fehler", "")), "")
	var neu: Charakter = e.charakter
	assert_eq(neu.xp, 800)
	assert_eq(neu.level(), Erfahrung.level(800))
	assert_eq(neu.perk_punkte(), neu.level() - 1)
	assert_true(neu.perks.is_empty())
	assert_true(neu.hart)
```

Bestehende Tests, die die alte Kurve annehmen (`level() = 1+floor(sqrt(xp/50))`, „60 XP = Level 2“), auf `Erfahrung.fuer_level` umstellen.

- [ ] **Step 2:** ROT. **Step 3:** implementieren. **Step 4:** GRUEN. **Step 5:** Commit „Level-Kurve, Perkpunkte, Spielstand v2“.

### Task 3: Perks – Überleben und Medizin

**Files:** Modify `core/schritt_regeln.gd`, `core/werte.gd`, `core/charakter.gd`, `core/ereignis_regeln.gd`, `core/kampf.gd` (nur Flucht), `data/items.json` (Feld `einfach: true` bei Verband und einfachen Heilmitteln). Create `tests/test_perks.gd`.

**Interfaces:**
- Consumes: `Boni.summe`, `Boni.faktor`.
- Produces: `SchrittRegeln.ctx()` liefert zusätzlich `hunger_durst`, `energie_schritt`, `zustand_schaden`, `mangel_schaden`, `krankheit` (Faktoren); `Werte.schritt` und `Werte.kampfrunde(ctx := {})` lesen sie mit Vorgabe 1,0. Bestehende `c.hat("flucht_plus"|"heilung_plus"|"strahlung_minus"|"tragkraft_minus")`-Abfragen entfallen zugunsten von `Boni`.

Regeln:
- Zäh: `hunger`, `durst` pro Schritt × `hunger_durst`.
- Eisenlunge: Energie pro Schritt × `energie_schritt`.
- Wetterfest: in `ziel_waerme` werden `WAERME_NACHT`, `WAERME_REGEN`, `WAERME_KAELTE` × `Boni.faktor(c,"kaelte")`.
- Leichtfuß: `flucht_chance` + `Boni.summe(c,"flucht")`, danach auf höchstens 90 begrenzen.
- Feldscher: `heil_faktor()` = `Boni.faktor(c,"heilung")` (wirkt wie bisher nur auf Leben durch Medizin).
- Erste Hilfe: in `Charakter.benutze` wird bei `einfach`-Gegenständen mit `rng.chance(Boni.summe(c,"verband_sparen"))` nichts verbraucht; Rückgabe und Meldung nennen das („… – der Rest reicht noch für einmal“).
- Strahlenkundig: jede Strahlendosis × `Boni.faktor(c,"strahlung")`.
- Robuster Körper: Schaden durch Blutung, Krankheit, Vergiftung (Schritt und Kampf) × `zustand_schaden`.
- Abgehärtet: `MANGEL_SCHADEN` × `mangel_schaden`.
- Krankheitsresistent: `risiko_krank`, `KAELTE_KRANK_CHANCE` und andere Krankheits-Chancen × `krankheit`.
- `naechster_schritt_toedlich` muss mit denselben Faktoren rechnen.

- [ ] **Step 1: Tests** – je Perk ein Test an der Regel, mit einem Charakter ohne Perk als Vergleich. Muster:

```gdscript
func _c(perks := {}, paket := "streuner") -> Charakter:
	var c := Charakter.neu("T", paket, false)
	c.xp = Erfahrung.fuer_level(71)
	c.perks = perks
	c.aktualisiere_boni()
	return c

func _schritt_verbrauch(c: Charakter, feld: String) -> float:
	var r := SchrittRegeln.start(c, 7, 1)
	var vorher: float = c.werte.get(feld)
	c.werte.schritt(SchrittRegeln.ctx(r, c), r.rng)
	return vorher - float(c.werte.get(feld))

func test_zaeh() -> void:
	var ohne := _schritt_verbrauch(_c(), "hunger")
	assert_almost_eq(_schritt_verbrauch(_c({"zaeh": 1}), "hunger"), ohne * 0.9)
	assert_almost_eq(_schritt_verbrauch(_c({"zaeh": 2}), "durst"), Werte.DURST_PRO_SCHRITT * 0.8)

func test_eisenlunge() -> void:
	assert_almost_eq(_schritt_verbrauch(_c({"eisenlunge": 2}), "energie"), Werte.ENERGIE_PRO_SCHRITT * 0.8)

func test_wetterfest_softens_cold_target() -> void:
	var c := _c({"wetterfest": 2}); var o := _c()
	var r := SchrittRegeln.start(c, 7, 1); r.wetter = "kaelte"
	c.minuten = 12 * 60; o.minuten = 12 * 60
	assert_almost_eq(SchrittRegeln.ziel_waerme(r, c) - SchrittRegeln.ziel_waerme(r, o), -SchrittRegeln.WAERME_KAELTE * 0.3)

func test_leichtfuss_and_cap() -> void:
	var o := _c(); var c := _c({"leichtfuss": 2})
	var r := SchrittRegeln.start(o, 7, 1)
	Kampf.beginne(r, o, ["hund"])
	assert_eq(Kampf.flucht_chance(r, c) - Kampf.flucht_chance(r, o), 15)
	assert_true(Kampf.flucht_chance(r, _c({"leichtfuss": 2}, "schmuggler")) <= 90)

func test_feldscher_heals_more() -> void:
	# Verband o. ä. mit festem Lebenswert: Differenz = Wert × 0,30
	...

func test_erste_hilfe_sometimes_keeps_bandage() -> void:
	var gespart := 0
	for seed in 400:
		var c := _c({"erste_hilfe": 2}); c.werte.setze("blutung_leicht")
		var n := c.inventar.count_of("verband")
		c.benutze(_index(c, "verband"), Rng.new(seed))
		if c.inventar.count_of("verband") == n: gespart += 1
		assert_false(c.werte.hat("blutung_leicht"))
	assert_between(gespart, 90, 150)

func test_strahlenkundig(); func test_robuster_koerper(); func test_abgehaertet(); func test_krankheitsresistent()
```

Die mit `...` markierten und die vier zuletzt genannten Tests folgen demselben Muster: Wert mit und ohne Perk an der Regel messen, Verhältnis gleich dem Faktor aus der Bonus-Tabelle.

- [ ] **Step 2:** ROT. **Step 3:** implementieren. **Step 4:** GRUEN (alle Suiten). **Step 5:** Commit „Perks: Überleben und Medizin“.

### Task 4: Perks – Kampf und Ausrüstung, Obergrenzen, Auto-Kampf

**Files:** Modify `core/kampf.gd`, `core/auto_kampf.gd` (nur falls es Schaden selbst rechnet), `core/inventar.gd`, `core/werte.gd`, `tests/test_perks.gd`, `tests/test_auto_kampf.gd`.

**Interfaces:**
- Produces: `Kampf.schaden_faktor(c: Charakter) -> float` – einzige Stelle für erhaltenen Schaden: `max(0,30, (1 − ruestung_abzug(c)) × Boni.faktor(c,"schaden_erhalten"))`; `ruestung_abzug` × `Boni.faktor(c,"ruestung")`. `gegner_zug` und `max_gegner_schaden` benutzen beide `schaden_faktor`. `Inventar.gewicht_faktor: float` (von `aktualisiere_boni` gesetzt), `gewicht()` multipliziert damit.

Regeln:
- Ruhige Hand: `treffer_chance` + `Boni.summe(c,"treffer")`, höchstens 95.
- Messerkämpfer: Nahkampfschaden × `Boni.faktor(c,"nahkampf")`.
- Schnelllader: nach `nachladen` mit `rng.chance(Boni.summe(c,"nachladen_frei"))` kein Gegnerzug in dieser Runde; Kampfprotokoll sagt es.
- Deckungssucher, Rüstungsexperte: über `schaden_faktor`.
- Nerven aus Stahl: `klemm_chance` × `Boni.faktor(c,"klemmen")` (Signatur bekommt `c`).
- Kampferprobt: `KAMPF_ENERGIE` × `energie_kampf`.
- Pfleglich: jeder Zustandsverlust von Waffe und Rüstung × `Boni.faktor(c,"abnutzung")`.
- Platzsparend: `gewicht_faktor`.

- [ ] **Step 1: Tests** – je Perk ein Test nach dem Muster aus Task 3, dazu:

```gdscript
# Review Focus 2
func test_everything_maxed_stays_inside_caps() -> void:
	var alle := {}
	for p in Boni.alle_perks():
		if str(p.get("ab", "")) == "":
			alle[p.id] = 2
	for paket in ["streuner", "soldat", "schmuggler", "forscher", "sanitaeter"]:
		var c := _c(alle, paket)
		var r := SchrittRegeln.start(c, 7, 1)
		Kampf.beginne(r, c, ["hund"])
		assert_true(Kampf.flucht_chance(r, c) <= 90, paket)
		assert_true(Kampf.treffer_chance(c, c.inventar.waffe, false) <= 95, paket)
		assert_true(Kampf.schaden_faktor(c) >= 0.30, paket)
		assert_true(Kampf.max_gegner_schaden(r, c) > 0.0, paket)
		assert_true(_schritt_verbrauch(c, "hunger") >= Werte.HUNGER_PRO_SCHRITT * 0.5 - 0.001, paket)

func test_auto_safety_uses_same_damage_as_fight() -> void:
	# 300 Runden: tatsächlich erlittener Schaden einer Gegnerrunde <= AutoKampf.schlimmster_schaden, mit Deckungssucher 2
	...
```

In `test_no_death_in_auto_mode_mass` bekommt jeder zweite Charakter drei zufällige Perks auf zufälliger Stufe.

- [ ] **Step 2:** ROT. **Step 3:** implementieren. **Step 4:** GRUEN. **Step 5:** Commit „Perks: Kampf und Ausrüstung“.

### Task 5: Perks – Plündern und Erkundung

**Files:** Modify `core/schritt_regeln.gd`, `core/ereignis_regeln.gd`, `core/kampf.gd`, `core/beute.gd`, `tests/test_perks.gd`.

Regeln:
- Spürnase: `kleinfund_chance` × `Boni.faktor(c,"kleinfund")`.
- Wachsam: Falle bemerkt mit `(50 + Boni.summe(c,"falle_bemerken")) %`. Bei jedem Kampf, der als Überfall beginnen würde (`Kampf.beginne(..., ueberfall=true)`, Rast-Überfall), entfällt mit `rng.chance(Boni.summe(c,"ueberfall_abwehr"))` der Erstschlag; der Kampf findet statt, das Protokoll sagt „Du hast sie kommen hören.“
- Ortskenntnis: beim Durchsuchen eines Schauplatzes mit `rng.chance(Boni.summe(c,"ort_extra"))` ein zusätzlicher Wurf (`extra_wuerfe + 1`).
- Schlossknacker: `_dietrich_chance` + `Boni.summe(c,"dietrich")`, höchstens 95.
- Resteverwerter: `Beute.wuerfle(..., material_extra := 0.0)`: jeder gewürfelte Stapel der Kategorie `material` bekommt mit dieser Chance +1.
- Jägerblick: Würde eine Begegnung nur aus Gegnern mit `tier: true` (neu in `gegner.json`, zunächst der Hund) entstehen, öffnet sich mit `rng.chance(Boni.summe(c,"tiere_bemerken"))` stattdessen ein Ereignis „Spuren“ mit den Optionen `ausweichen` (kostet einen Schritt Zeit, kein Kampf) und `anschleichen` (Kampf beginnt, die Gegner setzen in Runde 1 aus – gleiche Mechanik wie das `neu`-Kennzeichen der Verstärkung).

- [ ] **Step 1: Tests** – je Perk statistisch über viele Seeds (Vergleich mit/ohne Perk) oder direkt an der Chance-Funktion; Wachsam 2: in 200 Überfällen kein Erstschlag-Schaden, aber jedes Mal ein Kampf; Jägerblick: Ereignis „Spuren“ erscheint nur bei Tieren, beide Optionen führen zum erwarteten Zustand, Ereignis übersteht Speichern und Laden.
- [ ] **Step 2:** ROT. **Step 3:** implementieren. **Step 4:** GRUEN. **Step 5:** Commit „Perks: Plündern und Erkundung“.

### Task 6: Erfahrungsquellen

**Files:** Modify `core/erfahrung.gd`, `core/charakter.gd`, `core/raid.gd`, `core/ausgang.gd`, `core/ereignis_regeln.gd`, `core/kampf.gd`, `core/schritt_regeln.gd`, `tests/test_erfahrung.gd`. Sektionsdaten bekommen `xp_faktor` (Kaiserfeld 1,0).

**Interfaces:**
- Produces:
  - `Charakter.entdeckt: Dictionary` (Schlüssel wie `"ort:zechenhof"`, `"gegner:hund"`, `"dok:brief_1"`, `"sektion:7"`, `"tiefe:7:10"` → true), gespeichert.
  - `Erfahrung.erstes_mal(r: Raid, c: Charakter, art: String, id: String) -> int` – vergibt einmalig `Erfahrung.ERSTES_MAL[art]` (Startwerte: ort 8, gegner 10, dok 6, sektion 20, tiefe 10) über `r.xp_plus`, schreibt eine Protokollzeile, gibt die Punkte zurück (0 beim zweiten Mal).
  - `Erfahrung.heimkehr_bonus(r: Raid) -> int` = `floor(r.max_tiefe × 0,5 × xp_faktor)`; `Ausgang.heimkehr` addiert ihn und meldet ihn im Ergebnis unter `"bonus"`.
  - `Raid.xp_plus(n, c)` multipliziert zusätzlich mit `xp_faktor` der Sektion.
  - Reserviert, ohne Aufrufer: Arten `"rezept"` und `"gebaeude"` in `ERSTES_MAL` (Abschnitt 3).

- [ ] **Step 1: Tests**

```gdscript
func test_first_time_pays_once() -> void:
	var c := Charakter.neu("T", "streuner", false); var r := SchrittRegeln.start(c, 7, 1)
	assert_eq(Erfahrung.erstes_mal(r, c, "gegner", "hund"), 10)
	assert_eq(Erfahrung.erstes_mal(r, c, "gegner", "hund"), 0)
	assert_eq(r.xp, 10)
	var c2 := Charakter.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	assert_eq(Erfahrung.erstes_mal(r, c2, "gegner", "hund"), 0)

func test_return_bonus_by_depth() -> void:   # max_tiefe 20 in Kaiserfeld -> 10
func test_death_gives_no_return_bonus() -> void
func test_depth_marks_10_20_once_per_section() -> void
func test_document_counts_when_picked_up_in_raid() -> void
func test_first_win_against_enemy_type_in_real_fight() -> void
func test_place_first_visit() -> void
func test_hard_mode_multiplies_bonuses() -> void   # 10 -> 12 (abgerundet 12,5)
func test_no_xp_from_sleep_stash_or_trade() -> void   # c.xp unverändert nach schlafen, ins_lager
```

- [ ] **Step 2:** ROT. **Step 3:** implementieren (Aufrufe: `ort()` beim Betreten, `_sieg` je Gegnerart, `nimm`/Kleinfund bei Kategorie `dokument`, `start` für die Sektion, `weiter` für Tiefen-Marken). **Step 4:** GRUEN. **Step 5:** Commit „Erfahrung: Heimkehr-Bonus und erstes Mal“.

### Task 7: Perk-Bildschirm und Aufstiegs-Anzeige

**Files:** Create `scenes/perks/perks.gd`, `tests/test_ui_fortschritt.gd`. Modify `scenes/main.gd` (`BILDSCHIRME`, `SCHLIESSBAR`), `scenes/basis/basis.gd`, `scenes/ergebnis/ergebnis.gd`, `core/ausgang.gd`.

**Interfaces:**
- Consumes: `Charakter.kann_kaufen`, `kaufe_perk`, `perk_punkte`, `Boni.alle_perks`, `Boni.KATEGORIEN`.
- Produces: Bildschirm `"perks"`; Knoten-Namen `perk_<id>` (Knopf je Perk), `punkte` (Label), `zurueck`. Basis-Knopf `perks` mit Text „Perks“ bzw. „Perks (N frei)“. `Ausgang.heimkehr`/`tod` liefern `level_vorher`, `level_nachher`. Ergebnis zeigt bei Aufstieg einen Kasten `aufstieg` mit: „Level X“, „+N kg Tragkraft“, „+N Leben“, „N Perkpunkt(e)“, neu freigeschaltete Sektion und Händlerware (ab Task 8/10 befüllt), Knopf `zu_perks`.

Verhalten: Liste nach Kategorien; je Perk ein Knopf mit Name, Stufe „0/2 · 1/2 · 2/2“ und dem Text der nächsten Stufe; Antippen öffnet ein Fenster mit beiden Stufen, Kosten und „Freischalten“ (Rückfrage über `UI.frage`). Ausgegraut bei „Kommt später“ mit dem Grund im Text. Nach dem Kauf: speichern, Liste an gleicher Rollposition neu.

- [ ] **Step 1: Tests**

```gdscript
func test_perk_screen_lists_all_and_layout_fits() -> void       # 35 Knöpfe, pruefe_layout bei 720x1280 und 720x1600
func test_buying_a_perk_saves_and_updates_points() -> void      # perk_zaeh -> Freischalten -> ja; Stand neu laden: perks.zaeh == 1
func test_later_perks_are_disabled_with_reason() -> void        # perk_waffenwart.disabled, Text enthält "kommt"
func test_no_points_no_purchase() -> void
func test_base_button_shows_free_points() -> void
func test_result_shows_level_up_details() -> void               # xp so, dass Level 1 -> 3: Kasten nennt "Level 3", "+2 kg", "+4 Leben", "2 Perkpunkte"
# Review Focus 5
func test_restart_on_result_screen_does_not_double_credit() -> void
	# Raid mit beendet="heim" und xp=40 gespeichert laden; raid_beenden(); xp merken; Stand erneut laden: xp gleich, raid == null
```

- [ ] **Step 2:** ROT. **Step 3:** implementieren. **Step 4:** GRUEN. **Step 5:** Commit „Perk-Bildschirm und Aufstiegs-Anzeige“.

### Task 8: Geld und Handelsregeln

**Files:** Create `core/handel.gd`, `data/haendler.json`, `tests/test_handel.gd`. Modify `data/items.json` (`bargeld`: `stapel` 9999, `kat` `geld`; jeder Gegenstand hat `wert`), `core/item_stack.gd` (`OHNE_HERKUNFT` + `"geld"`), `core/charakter.gd` (`haendler: Dictionary`, `raid_minuten: int`), `core/ausgang.gd` (Raid-Zeit gutschreiben), `data/beute.json` (Bargeld in passenden Tabellen), `autoload/database.gd`.

**Interfaces:**
- Produces:
  - `data/haendler.json`: `[{id, name, text, gruppen: [kat…], angebot: [{id, n, ab_level}]}]` für `kraemer`, `arzt`, `waffenmeister`.
  - `Handel.geld(c) -> int` (Rucksack + Lager); `Handel.zahle(c, betrag) -> bool` (erst Rucksack, dann Lager; alles oder nichts).
  - `Handel.kaufpreis(c, id) -> int` = `max(1, ceil(wert × 1,0 × Boni.faktor(c,"kauf")))`.
  - `Handel.verkaufspreis(c, haendler_id, s: ItemStack) -> int` je Stück = `floor(wert × anteil × zustand_faktor × material_faktor)`; `anteil` 0,45 in der eigenen Gruppe, sonst 0,30; `zustand_faktor` = Zustand/100 bei Waffen und Rüstung; `material_faktor` = `Boni.faktor(c,"verkauf_material")` bei `kat` `material`. Bargeld ist nicht verkäuflich.
  - `Handel.angebot(c, haendler_id) -> Array` von `{id, n, preis}` (nur Einträge mit `ab_level <= c.level()`, Restbestand aus `c.haendler`).
  - `Handel.kaufe(c, haendler_id, id) -> String` – `""` bei Erfolg, sonst `"Zu wenig Geld"`, `"Kein Platz im Rucksack"`, `"Ausverkauft"`; Gekauftes hat `herkunft ""`.
  - `Handel.verkaufe(c, haendler_id, inv_index, menge := 1) -> int` – erhaltener Betrag; Geld landet im Rucksack, bei vollem Rucksack im Lager.
  - `Handel.AUFFUELLEN_MINUTEN := 900`; `Handel.fuelle_auf(c)` setzt alle Bestände zurück, wenn `c.raid_minuten − c.haendler.zuletzt >= AUFFUELLEN_MINUTEN × Boni.faktor(c,"auffuellen")`; aufgerufen von `Ausgang.heimkehr` und `tod`.

- [ ] **Step 1: Tests**

```gdscript
func test_money_counts_backpack_and_stash() -> void
func test_buy_moves_money_and_item_without_found_mark() -> void
func test_buy_fails_cleanly() -> void   # Review Focus 4: zu wenig Geld / voller Rucksack / ausverkauft -> Geld, Bestand, Inventar unverändert
func test_sell_pays_more_at_matching_trader_and_less_for_worn() -> void
func test_cash_cannot_be_sold_and_has_no_found_mark() -> void
func test_stock_is_limited_and_grows_with_level() -> void
func test_restock_only_after_raid_time_not_sleep() -> void
func test_guter_kontakt_restocks_sooner() -> void
func test_feilscher_schrottkenner_schmuggler_change_prices() -> void
func test_found_cash_is_lost_on_normal_death_brought_cash_stays() -> void
func test_every_item_has_a_value() -> void
# Review Focus 3
func test_buy_then_sell_never_profits() -> void
	var alle := {"feilscher": 2, "schrottkenner": 2}
	for paket in ["streuner", "schmuggler"]:
		for h in Daten.tabelle("haendler"):
			for d in Daten.db().all_items():
				if str(d.id) == "bargeld": continue
				var c := _c(alle, paket)
				assert_true(Handel.verkaufspreis(c, str(h.id), ItemStack.make(str(d.id))) < Handel.kaufpreis(c, str(d.id)), "%s bei %s" % [d.id, h.id])
```

- [ ] **Step 2:** ROT. **Step 3:** implementieren; Angebot je Händler 8–12 Einträge, bessere Ware ab Level 3, 5, 8. **Step 4:** GRUEN. **Step 5:** Commit „Bargeld und Handelsregeln“.

### Task 9: Händler-Bildschirm

**Files:** Create `scenes/handel/handel.gd`. Modify `scenes/main.gd`, `scenes/basis/basis.gd`, `scenes/erstellen/erstellen.gd` + `data/pakete.json` (Schmuggler: `spaeter` ohne `handel_plus`), `tests/test_ui_fortschritt.gd`.

**Interfaces:**
- Produces: Bildschirm `"handel"` mit Mitgabe `{haendler: id}`; Basis-Knopf `handel` öffnet eine Auswahl mit `haendler_kraemer|arzt|waffenmeister`. Knoten: `geld` (Label „Bargeld: N“), Abschnitt `kopf_angebot` mit Knöpfen `kauf_<i>` („+ Name · Preis · noch N“), Abschnitt `kopf_meins` mit `verkauf_<i>` („Name ×N · bringt Preis“, Raidfunde mit dem Zusatz „Raidfund“), `zurueck`. Kaufen sofort bei Antippen; Verkaufen eines Stapels fragt bei mehr als einem Stück „1 / alle“; Verkauf eines Raidfunds oder angelegter Ausrüstung braucht eine Rückfrage. Farben wie im Lager: Angebot blau, Eigenes neutral.

- [ ] **Step 1: Tests** – Layout bei 720×1280 und 720×1600; Kauf verringert Geld-Label und Bestand und ist gespeichert; Fehlermeldungen erscheinen im `meldung`-Label; Verkauf mit „alle“; Rückfrage bei Raidfund; Schmuggler-Beschreibung ohne „späteren Version“ (bestehenden Test anpassen: Mechaniker und Forscher behalten den Hinweis).
- [ ] **Step 2:** ROT. **Step 3:** implementieren. **Step 4:** GRUEN. **Step 5:** Commit „Händler-Bildschirm“.

### Task 10: Sektionen freischalten, neue Gegnerregeln

**Files:** Modify `autoload/database.gd` (`SEKTIONEN` 7, 6, 5), `core/lager_aktionen.gd`, `scenes/basis/basis.gd`, `core/kampf.gd`, `core/ereignis_regeln.gd`, `data/gegner.json`. Create `tests/test_sektionen.gd`, vorläufige `06_kaltwasser.json`/`05_stellwerk.json` (gültig, Inhalte in Task 11/12).

**Interfaces:**
- Produces:
  - Sektionsdaten: `ab_level` (7: 1, 6: 3, 5: 6), `xp_faktor` (1,0 / 1,3 / 1,6).
  - `LagerAktionen.sektion_grund(c, nr) -> String` – `""` wenn offen, sonst „Ab Level N“ bzw. „Noch nicht erreichbar“ für 4–1; `FREIE_SEKTIONEN` entfällt. `aufbruch_grund` nutzt es.
  - Gegnerdaten neu: `tier: bool`, `hinterhalt: float` (Chance, dass ein Kampf mit dieser Gegnerart als Überfall beginnt; Wachsam wirkt), `gruppe: [min, max]` (tritt zu mehreren auf, begrenzt durch `MAX_GEGNER`).
  - Ergebnis-Aufstiegskasten nennt eine neu geöffnete Sektion.

- [ ] **Step 1: Tests**

```gdscript
func test_sections_unlock_by_level() -> void
func test_inner_sections_stay_closed() -> void
func test_section_list_shows_condition() -> void          # UI: Knopf sektion_6 deaktiviert, Text "Ab Level 3"
func test_ambusher_starts_fight_as_ambush_and_wachsam_prevents_first_strike() -> void
func test_group_enemy_spawns_within_bounds() -> void
func test_every_section_file_is_consistent() -> void      # alle Orte, Gegner, Beutetabellen, Ereignisse, auf die verwiesen wird, existieren
func test_save_with_raid_in_section_6_loads() -> void
func test_level_up_box_names_new_section() -> void
```

- [ ] **Step 2:** ROT. **Step 3:** implementieren. **Step 4:** GRUEN. **Step 5:** Commit „Sektionen nach Level, Hinterhalt und Gruppen“.

### Task 11: Sektion 06 Kaltwasser

**Files:** `data/sektionen/06_kaltwasser.json`, `data/orte.json`, `data/gegner.json`, `data/items.json`, `data/beute.json`, `data/ereignisse.json`, `data/texte.json`, `tests/test_sektionen.gd`, `tests/test_simulation.gd`.

Inhalt nach `docs/welt/sektionen.md` Abschnitt 3:
- 7 Schauplätze: Überflutetes Wohnviertel, Wasserwerk, Kanalisation, Kleiner Supermarkt, Autowerkstatt, Schulzentrum, Brückensiedlung – je eigene Beutetabelle und Ankunftstexte.
- Gegner: bewaffneter Plünderer (neu, Schusswaffe), Hund, aggressiver Überlebender (neu), Infizierter (selten), Sumpfläufer als erster Mutant (neu, sehr selten, zäh). Menschen bleiben die Mehrheit.
- 6 besondere Ereignisse aus der Weltbeschreibung, jedes mit mindestens zwei Optionen und sichtbarem Risiko.
- Neue Gegenstände: Ersatzteile, Elektronik, Kabel, Kleidung (wärmer), einfache Schusswaffe, bessere Schutzweste, ein bis zwei Dokumente.
- Wetter: mehr Regen, neue Wetterlage „nebel“ nur als Text und leichter Wärmeabzug über die bestehende Regen-Regel (keine neue Mechanik).
- `gewichte`: mehr Gegner und Orte als Kaiserfeld, Anomalie und Strahlung weiterhin selten.

- [ ] **Step 1: Tests** – 7 Orte, 6 Ereignisse, jede Option jedes Ereignisses führt in einen gültigen Zustand (alle durchspielen); Simulation: Level-3-Streuner (4 kg, +4 Leben, zwei zufällige Perks) Tiefe 10 Heimkehr zwischen 0,70 und 0,95; Infizierte + Mutanten unter 12 % der Gegner; Beutewert pro Raid über Kaiserfeld; kein Bot-Stillstand.
- [ ] **Step 2:** ROT. **Step 3:** Daten schreiben, Zahlen nach Simulation einstellen. **Step 4:** GRUEN. **Step 5:** Commit „Sektion 06 Kaltwasser“.

### Task 12: Sektion 05 Stellwerk

**Files:** wie Task 11 mit `05_stellwerk.json`.

Inhalt nach `docs/welt/sektionen.md` Abschnitt 4:
- 8 Schauplätze: Rangierbahnhof, Containerlager, Lokschuppen, Stellwerk, Logistikzentrum, Schrottplatz, Bahnbetriebswerk, Industriekanal.
- Gegner: Bandit (neu, `gruppe [2,3]`), Sicherheitskraft (neu, gepanzert), Scharfschütze (neu, `hinterhalt` hoch, wenig Leben), bewaffneter Plünderer, Infizierter (regelmäßig), Sumpfläufer/zweiter Mutant (einzeln).
- 7 besondere Ereignisse aus der Weltbeschreibung. „Ein Händler bietet seltene Munition an“ nutzt Bargeld über `Handel.zahle`.
- Neue Gegenstände: einfaches Gewehr, zweites Kaliber falls nötig, Reparaturmaterial (als Material, noch ohne Verwendung außer Verkauf), besserer Rucksack, Schutzkleidung, seltene Handelsware. Keine Aufsätze.
- Viele verschlossene Verstecke (Container): höherer Anteil `verschlossen`.

- [ ] **Step 1: Tests** – 8 Orte, 7 Ereignisse, alle Optionen durchgespielt; Simulation: Level-6-Charakter mit fünf Perks und Händler-Ausrüstung Tiefe 10 Heimkehr zwischen 0,60 und 0,90; Level-1-Streuner deutlich darunter; Gruppen-Kämpfe kommen vor; Auto-Kampf-Massentest mit Stellwerk-Gegnern ohne Tod.
- [ ] **Step 2:** ROT. **Step 3:** Daten, Zahlen einstellen. **Step 4:** GRUEN. **Step 5:** Commit „Sektion 05 Stellwerk“.

### Task 13: Balance-Lauf, Version, Bau

**Files:** `tests/test_simulation.gd`, `tests/sim_bot.gd` (Bot kauft nach jedem Level den billigsten sinnvollen Perk und verkauft Überschuss), `core/erfahrung.gd` (Konstanten), `export_presets.cfg`, `README.md`.

- [ ] **Step 1: Test** `test_progression_pace`: 30 Bot-Karrieren über 40 Raids. Erwartet: Level 2 nach höchstens 2 Raids (Median 1), Level 5 nach 5–8 Raids (Median), danach im Mittel 3–5 Raids pro Level in der höchsten offenen Sektion; Kaltwasser offen nach 3–5 Raids, Stellwerk nach 10–16; Bargeld am Ende nicht mehr als das 20-Fache des teuersten Angebots.
- [ ] **Step 2:** laufen lassen, Werte ansehen. **Step 3:** `ERSTER_SCHRITT`, `ZUWACHS`, `ERSTES_MAL`, `xp_faktor`, `ab_level`, Preise einstellen, bis der Test grün ist; die Startwert-Tests aus Task 2 an die endgültigen Konstanten anpassen.
- [ ] **Step 4:** Version 0.2.0 (`version/name`, `version/code` 2), README-Abschnitt „Stand“.
- [ ] **Step 5:** `bash tools/ct.sh` GRUEN, Commit, Push, GitHub-Tests grün abwarten, `bash tools/install.sh` (App nicht starten).
