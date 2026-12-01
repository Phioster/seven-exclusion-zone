extends TestCase
## Tests zu den Funden der Schlusspruefung von Abschnitt 1.

const ORDNER := "user://test_review"

func _sm() -> Node:
	var sm := tree.root.get_node("SaveManager")
	sm.ordner = ORDNER
	if DirAccess.dir_exists_absolute(ORDNER):
		for f in DirAccess.get_files_at(ORDNER):
			DirAccess.remove_absolute(ORDNER + "/" + f)
	return sm

func _main(paket := "streuner") -> Control:
	_sm()
	var host := Control.new()
	host.size = Vector2(720, 1280)
	spawn(host)
	var m: Control = load("res://scenes/main.tscn").instantiate()
	host.add_child(m)
	await frames(1)
	m.neuer_charakter(0, "Erna", paket, false)
	await frames(2)
	return m

func _raid() -> Control:
	var m := await _main()
	m.raid = SchrittRegeln.start(m.charakter, 7, 4)
	m.zeige("raid")
	await frames(2)
	return m

func _k(m: Node, name: String) -> Button:
	return m.find_child(name, true, false) as Button

func _n(m: Node, name: String) -> Node:
	return m.find_child(name, true, false)

func _anzahl(m: Node, anfang: String) -> int:
	var z := 0
	for k in m.aktuell.get_children():
		if str(k.name).begins_with(anfang):
			z += 1
	return z

# 1 – Kampf-Fenster bleibt nicht haengen
func test_item_menu_back_does_not_leave_dead_fight_overlay() -> void:
	var m := await _raid()
	Kampf.beginne(m.raid, m.charakter, ["pluenderer"])
	m.aktuell.aktualisiere()
	await frames(1)
	_k(m, "k_item").pressed.emit()
	await frames(1)
	_k(m, "schliessen").pressed.emit()
	await frames(2)
	assert_eq(_anzahl(m, "Kampf"), 1, "genau ein Kampf-Fenster")
	(m.raid as Raid).kampf = {}
	m.aktuell.aktualisiere()
	await frames(2)
	assert_eq(_anzahl(m, "Kampf"), 0)
	assert_false(_k(m, "weiter").disabled)

func test_overlay_with_same_name_replaces_old_one() -> void:
	var host := Control.new()
	spawn(host)
	UI.ueberlagerung(host, "Fenster")
	UI.ueberlagerung(host, "Fenster")
	await frames(1)
	assert_eq(host.get_child_count(), 1)
	assert_eq(str(host.get_child(0).name), "Fenster")

# 2 – Protokoll zeigt das Neueste
func test_log_follows_newest_line() -> void:
	var m := await _raid()
	var log := _n(m, "log")
	assert_true(log is RichTextLabel)
	assert_true((log as RichTextLabel).scroll_following)
	for i in 30:
		(m.raid as Raid).schreibe("Zeile Nummer %d mit etwas mehr Text, damit sie umbricht und Platz braucht." % i)
	m.aktuell.aktualisiere()
	await frames(1)
	assert_true((log as RichTextLabel).get_parsed_text().contains("Zeile Nummer 29"))

# 3 – Listen lassen sich mit dem Finger rollen
func test_list_rows_pass_drag_to_scroll_and_keep_position() -> void:
	var m := await _main()
	var c: Charakter = m.charakter
	for i in 25:
		c.lager.append(ItemStack.make("armbanduhr"))
	_k(m, "lager").pressed.emit()
	await frames(2)
	assert_eq(_k(m, "lager_0").mouse_filter, Control.MOUSE_FILTER_PASS)
	assert_eq(_k(m, "inv_0").mouse_filter, Control.MOUSE_FILTER_PASS)
	var roll := _n(m, "liste_rollen") as ScrollContainer
	assert_true(roll != null)
	roll.scroll_vertical = 400
	await frames(1)
	_k(m, "lager_20").pressed.emit()
	await frames(3)
	assert_true(roll.scroll_vertical >= 300, "Position bleibt: %d" % roll.scroll_vertical)

# 4 – Rucksack waehrend eines Ereignisses, Optionen werden neu berechnet
func test_backpack_reachable_during_event_and_risk_refreshes() -> void:
	var m := await _raid()
	var c: Charakter = m.charakter
	c.werte.leben = 5.0
	c.werte.setze("blutung_schwer")
	c.inventar.add("druckverband", 1)
	EreignisRegeln.beginne("anomalie", m.raid, c)
	m.aktuell.aktualisiere()
	await frames(1)
	assert_true(_k(m, "opt_umgehen").text.contains("nicht überleben"))
	assert_true(_k(m, "ereignis_rucksack") != null)
	_k(m, "ereignis_rucksack").pressed.emit()
	await frames(1)
	var idx := -1
	for i in c.inventar.stapel.size():
		if c.inventar.stapel[i].id == "druckverband":
			idx = i
	_k(m, "inv_%d" % idx).pressed.emit()
	await frames(1)
	assert_true(_k(m, "akt_ablegen") == null, "im Ereignis nichts ablegen")
	_k(m, "akt_benutzen").pressed.emit()
	await frames(1)
	_k(m, "schliessen").pressed.emit()
	await frames(2)
	assert_false(c.werte.blutet())
	assert_true(_n(m, "Ereignis") != null, "Ereignis ist noch offen")
	assert_false(_k(m, "opt_umgehen").text.contains("nicht überleben"))

func test_option_rechecked_when_item_gone() -> void:
	var c := Charakter.neu("T", "streuner", false)
	var r := SchrittRegeln.start(c, 7, 1)
	EreignisRegeln.ueberlebender(r, c, false, 0, -1)   # will Dosenbohnen
	c.inventar.remove("dosenbohnen", 1)
	EreignisRegeln.waehle(r, c, "tauschen")
	assert_eq(str(r.offen.get("typ", "")), "ueberlebender", "Tausch ohne Ware geht nicht")
	assert_eq(c.inventar.count_of("wasser"), 1)
	EreignisRegeln.besonders(r, c, "mechaniker")
	c.inventar.add("schrott", 3)
	EreignisRegeln.erneuere(r, c)
	var aktiv := false
	for o in r.offen.optionen:
		if o.id == "tauschen":
			aktiv = bool(o.aktiv)
	assert_true(aktiv)

func test_place_search_shows_encounter_risk() -> void:
	var c := Charakter.neu("T", "streuner", false)
	var r := SchrittRegeln.start(c, 7, 1)
	EreignisRegeln.ort(r, c, "zechenhof")
	assert_true(str(r.offen.optionen[0].risiko) != "")

# 5 – Auto laeuft nach Neustart nicht "halb" weiter
func test_auto_flag_off_after_reload_and_when_item_menu_opens() -> void:
	var m := await _raid()
	Kampf.beginne(m.raid, m.charakter, ["pluenderer"])
	(m.raid as Raid).kampf.auto = true
	m.speichern()
	m.zur_auswahl()
	await frames(1)
	_k(m, "slot_0").pressed.emit()
	await frames(2)
	assert_false(bool((m.raid as Raid).kampf.auto))
	assert_true(_k(m, "k_auto").text.contains("starten"))
	_k(m, "k_auto").pressed.emit()
	await frames(1)
	assert_true(bool((m.raid as Raid).kampf.auto))
	_k(m, "k_item").pressed.emit()
	await frames(1)
	assert_false(bool((m.raid as Raid).kampf.auto))

# 6 – Ueberfall ist ueberlebbar
func test_ambush_strike_is_capped_and_never_heavy_bleeding() -> void:
	for seed in 300:
		var c := Charakter.neu("T", "streuner", false)
		c.inventar.weste = null
		var r := SchrittRegeln.start(c, 7, seed)
		Kampf.beginne(r, c, ["einzelgaenger", "einzelgaenger", "infizierter"], true)
		assert_true(c.werte.leben >= 100.0 * 0.5 * 0.5 * 0.5 - 0.01, "Seed %d: %f" % [seed, c.werte.leben])
		assert_false(c.werte.hat("blutung_schwer"))
		assert_false(c.werte.hat("krank"))

# 7 – Wirkung und Risiko stehen dabei
func test_effect_text_shows_values_and_risk() -> void:
	var t := InventarPanel.wirkung_text(db().item("rohes_fleisch"))
	assert_true(t.contains("Hunger +25"))
	assert_true(t.contains("50 %") and t.contains("! "))
	assert_true(InventarPanel.wirkung_text(db().item("jodtabletten")).contains("Strahlung −30"))
	assert_true(InventarPanel.wirkung_text(db().item("druckverband")).contains("Starke Blutung"))
	assert_eq(InventarPanel.wirkung_text(db().item("schrott")), "")

# 8 – Wegwerfen in der Basis
func test_discard_in_base_asks_first() -> void:
	var m := await _main()
	var c: Charakter = m.charakter
	_k(m, "lager").pressed.emit()
	await frames(1)
	var n := c.inventar.stapel.size()
	_k(m, "inv_0").pressed.emit()
	await frames(1)
	_k(m, "akt_wegwerfen").pressed.emit()
	await frames(1)
	assert_eq(c.inventar.stapel.size(), n, "erst nach Rueckfrage")
	_k(m, "ja").pressed.emit()
	await frames(2)
	assert_eq(c.inventar.stapel.size(), n - 1)
	assert_eq(c.lager.size(), 0)

# 9 – Speichern: Ersatzdatei, neuere Version, Fehlermeldung
func test_truncated_save_falls_back_to_previous() -> void:
	var sm := _sm()
	var c := Charakter.neu("Erna", "streuner", false)
	sm.speichere(0, c, null)
	c.xp = 50
	sm.speichere(0, c, null)
	var f := FileAccess.open(ORDNER + "/slot_0.json", FileAccess.WRITE)
	f.store_string("{\"version\": 1, \"char")
	f.close()
	var e: Dictionary = sm.lade(0)
	assert_eq(e.status, "ok")
	assert_eq((e.charakter as Charakter).xp, 0, "der vorige Stand")
	assert_eq(sm.slots()[0].status, "ok")
	assert_true(sm.speichere(0, e.charakter, null))

func test_newer_version_left_alone_and_not_overwritten() -> void:
	var sm := _sm()
	var d: Dictionary = JSON.parse_string(JSON.stringify(Spielstand.packe(Charakter.neu("Neu", "streuner", false), null)))
	d.version = 99
	DirAccess.make_dir_recursive_absolute(ORDNER)
	var f := FileAccess.open(ORDNER + "/slot_1.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	assert_eq(sm.lade(1).status, "neuer")
	assert_eq(sm.slots()[1].status, "neuer")
	assert_false(sm.speichere(1, Charakter.neu("X", "streuner", false), null))
	assert_true(FileAccess.get_file_as_string(ORDNER + "/slot_1.json").contains("99"))
	assert_false(FileAccess.file_exists(ORDNER + "/slot_1.json.bak"))

func test_newer_slot_shown_and_not_startable() -> void:
	var sm := _sm()
	var d: Dictionary = JSON.parse_string(JSON.stringify(Spielstand.packe(Charakter.neu("Neu", "streuner", false), null)))
	d.version = 99
	DirAccess.make_dir_recursive_absolute(ORDNER)
	var f := FileAccess.open(ORDNER + "/slot_2.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	var host := Control.new()
	host.size = Vector2(720, 1280)
	spawn(host)
	var m: Control = load("res://scenes/main.tscn").instantiate()
	host.add_child(m)
	await frames(2)
	assert_true(_k(m, "slot_2").text.contains("neueren Version"))
	_k(m, "slot_2").pressed.emit()
	await frames(1)
	assert_eq(m.aktuell_name, "auswahl")

func test_failed_save_is_reported() -> void:
	var m := await _main()
	var sm := tree.root.get_node("SaveManager")
	var f := FileAccess.open(ORDNER + "/blocker", FileAccess.WRITE)
	f.store_string("x")
	f.close()
	sm.ordner = ORDNER + "/blocker/unterordner"   # eine Datei steht im Weg: Ordner laesst sich nicht anlegen
	m.speichern()
	await frames(1)
	assert_true(m.speicher_fehler)
	assert_true(_n(m, "Hinweis") != null)
	sm.ordner = ORDNER

# Kleinere Punkte, die ein Spieler schnell merkt
func test_cold_night_without_clothes_can_freeze() -> void:
	var c := Charakter.neu("T", "streuner", false)
	c.inventar.weste = null
	var r := SchrittRegeln.start(c, 7, 1)
	c.minuten = 23 * 60
	r.wetter = "kaelte"
	assert_almost_eq(SchrittRegeln.ziel_waerme(r, c), 0.0)
	c.inventar.weste = ItemStack.make("arbeitsjacke")
	assert_true(SchrittRegeln.ziel_waerme(r, c) > 0.0)

func test_burst_does_not_waste_rounds_after_kill() -> void:
	for seed in 60:
		var c := Charakter.neu("T", "streuner", false)
		var r := SchrittRegeln.start(c, 7, seed)
		Kampf.beginne(r, c, ["hund"])
		r.kampf.gegner[0].leben = 0.1
		var vorher := c.inventar.waffe.geladen
		var res := Kampf.tue(r, c, "schuss_koerper")
		if res == "sieg" and c.inventar.waffe.geladen == vorher - 1:
			return
		if res == "sieg":
			assert_eq(c.inventar.waffe.geladen, vorher - 2, "Treffer erst mit dem zweiten Schuss")
	assert_true(false, "kein Sieg mit dem ersten Schuss in 60 Versuchen")

func test_back_gesture_closes_overlay_instead_of_quitting() -> void:
	assert_false(bool(ProjectSettings.get_setting("application/config/quit_on_go_back")))
	var m := await _main()
	_k(m, "schlafen").pressed.emit()
	await frames(1)
	assert_true(_n(m, "Schlafen") != null)
	m.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await frames(1)
	assert_true(_n(m, "Schlafen") == null)
	assert_eq(m.aktuell_name, "basis")

func test_useless_item_in_fight_gives_message() -> void:
	var m := await _raid()
	var c: Charakter = m.charakter
	Kampf.beginne(m.raid, c, ["pluenderer"])
	m.aktuell.aktualisiere()
	await frames(1)
	_k(m, "k_item").pressed.emit()
	await frames(1)
	var idx := -1
	for i in c.inventar.stapel.size():
		if c.inventar.stapel[i].id == "verband":
			idx = i
	_k(m, "inv_%d" % idx).pressed.emit()
	await frames(1)
	assert_eq(int((m.raid as Raid).kampf.runde), 0)
	assert_true((_n(m, "auto_meldung") as Label).text.contains("nichts bringen"))

# ---------- Schrift ----------

func _dateien(ordner: String, endung: String, out: Array) -> void:
	for f in DirAccess.get_files_at(ordner):
		if f.ends_with(endung):
			out.append(ordner + "/" + f)
	for d in DirAccess.get_directories_at(ordner):
		_dateien(ordner + "/" + d, endung, out)

## Jedes Zeichen, das im Spiel vorkommen kann, muss die Schrift auch zeichnen koennen.
## Sonst erscheint auf dem Handy ein Kaestchen mit Zahlen.
func test_font_can_draw_every_character_used() -> void:
	var schrift := UI.schrift()
	var dateien := []
	for o in ["res://scenes", "res://core", "res://autoload"]:
		_dateien(o, ".gd", dateien)
	_dateien("res://data", ".json", dateien)
	assert_true(dateien.size() > 20)
	var fehlend := {}
	for pfad in dateien:
		var text := FileAccess.get_file_as_string(pfad)
		for i in text.length():
			var cp := text.unicode_at(i)
			if cp > 127 and not schrift.has_char(cp):
				fehlend[String.chr(cp)] = pfad
	assert_eq(fehlend.size(), 0, "Zeichen ohne Schriftbild: %s" % str(fehlend))

# ---------- Schlusspruefung Abschnitt 2 ----------

func _c2(perks := {}, paket := "streuner", level := 12) -> Charakter:
	var c := Charakter.neu("T", paket, false)
	c.xp = Erfahrung.fuer_level(level)
	c.perks = perks.duplicate()
	c.aktualisiere_boni()
	return c

## Zwei angebrochene Stapel derselben Sache und kein freier Platz: der Kauf darf nicht Geld nehmen und nichts liefern.
func test_purchase_with_mergeable_partial_stacks_and_full_backpack_fails_cleanly() -> void:
	var c := _c2()
	c.inventar.stapel.clear()
	c.inventar.stapel.append(ItemStack.make("dosenbohnen", 1))
	c.inventar.stapel.append(ItemStack.make("dosenbohnen", 1))
	c.inventar.add("bargeld", 500)
	while c.inventar.frei() > 0:
		c.inventar.stapel.append(ItemStack.make("werkzeugkasten"))
	var vorher := JSON.stringify(c.to_dict())
	assert_eq(Handel.kaufe(c, "waffenmeister", "brecheisen"), "Kein Platz im Rucksack")
	assert_eq(JSON.stringify(c.to_dict()), vorher)

func test_purchase_never_loses_money_without_goods() -> void:
	for seed in 60:
		var w := Rng.new(seed)
		var c := _c2()
		c.inventar.stapel.clear()
		for i in w.randi_range(0, 3):
			c.inventar.stapel.append(ItemStack.make("verband", w.randi_range(1, 3)))
		c.inventar.add("bargeld", 300)
		while c.inventar.frei() > w.randi_range(0, 1):
			c.inventar.stapel.append(ItemStack.make("werkzeugkasten"))
		var geld := Handel.geld(c)
		var hatte := c.inventar.count_of("brecheisen")
		var grund := Handel.kaufe(c, "waffenmeister", "brecheisen")
		if grund == "":
			assert_eq(c.inventar.count_of("brecheisen"), hatte + 1, "Seed %d" % seed)
			assert_true(Handel.geld(c) < geld)
		else:
			assert_eq(Handel.geld(c), geld, "Seed %d: %s" % [seed, grund])

func test_tracks_avoid_option_warns_when_the_step_would_kill() -> void:
	var c := _c2({"jaegerblick": 2})
	var r := SchrittRegeln.start(c, 7, 1)
	c.werte.setze("blutung_schwer")
	c.werte.leben = 2.0
	EreignisRegeln.spuren(r, c, ["hund"])
	var o: Dictionary = (r.offen.optionen as Array).filter(func(x: Dictionary) -> bool: return x.id == "ausweichen")[0]
	assert_true(str(o.risiko).contains("nicht überleben"), str(o.risiko))
	c.werte.heile("blutung_schwer")
	c.werte.leben = 80.0
	EreignisRegeln.erneuere(r, c)
	o = (r.offen.optionen as Array).filter(func(x: Dictionary) -> bool: return x.id == "ausweichen")[0]
	assert_eq(str(o.risiko), "", "nach dem Verbinden ist die Warnung weg")

## Altes Bargeld war 5 wert, neues 1: beim Umstellen wird die Menge angepasst.
func test_v1_cash_keeps_its_worth() -> void:
	var c := Charakter.neu("Alt", "streuner", false)
	var cd := c.to_dict()
	for feld in ["perks", "entdeckt", "haendler", "raid_minuten"]:
		cd.erase(feld)
	cd.inventar.stapel.append({"id": "bargeld", "n": 30, "z": 100.0, "b": true, "l": 0, "lf": 0, "m": {}})
	cd.inventar.stapel.append({"id": "bargeld", "n": 4, "z": 100.0, "b": false, "h": "fund", "l": 0, "lf": 0, "m": {}})
	cd.lager.append({"id": "bargeld", "n": 10, "z": 100.0, "b": false, "l": 0, "lf": 0, "m": {}})
	var e := Spielstand.entpacke(JSON.parse_string(JSON.stringify({"version": 1, "charakter": cd, "raid": null})))
	assert_true(bool(e.ok), str(e.grund))
	var neu: Charakter = e.charakter
	assert_eq(Handel.geld(neu), (30 + 4 + 10) * 5)
	var stapel := 0
	for s in neu.inventar.stapel:
		if s.id == "bargeld":
			stapel += 1
			assert_eq(s.herkunft, "")
	assert_eq(stapel, 1, "ein Geldstapel im Rucksack")
	var e2 := Spielstand.entpacke(JSON.parse_string(JSON.stringify(Spielstand.packe(neu, null))))
	assert_eq(Handel.geld(e2.charakter), 220, "ein Stand der Version 2 wird nicht noch einmal umgerechnet")

func test_resteverwerter_rolls_once_for_cache_with_fight() -> void:
	var c := _c2({"resteverwerter": 2})
	for seed in 200:
		var r := SchrittRegeln.start(c, 7, seed)
		var liste: Array[ItemStack] = [ItemStack.make("schrott", 1)]
		EreignisRegeln._kampf_mit_beute(r, c, ["hund"], liste)
		assert_eq(int(r.kampf.danach[0].n), 1, "die Beute wurde schon beim Würfeln behandelt")
		r.kampf = {}

func test_krankheitsresistent_also_against_wound_infection() -> void:
	var krank := {false: 0, true: 0}
	for mit in [false, true]:
		for seed in 2500:
			var c := _c2({"krankheitsresistent": 2} if mit else {})
			var r := SchrittRegeln.start(c, 7, seed)
			Kampf.beginne(r, c, ["infizierter"])
			Kampf.gegner_zug(r, c, true)
			if c.werte.hat("krank"):
				krank[mit] += 1
	assert_true(int(krank[false]) > 150, str(krank))
	assert_between(float(krank[true]) / int(krank[false]), 0.55, 0.85)

func test_selling_a_loaded_weapon_returns_the_rounds() -> void:
	var c := _c2()
	var w := ItemStack.make("pistole_9mm")
	w.geladen = 5
	c.inventar.stapel.append(w)
	var vorher := c.inventar.count_of("muni_9mm")
	assert_true(Handel.verkaufe(c, "waffenmeister", c.inventar.stapel.size() - 1) > 0)
	assert_eq(c.inventar.count_of("muni_9mm"), vorher + 5)

func test_back_gesture_leaves_perk_and_trader_screens() -> void:
	var m := await _main()
	for ziel in [["perks", {}], ["handel", {"haendler": "arzt"}]]:
		m.zeige(str(ziel[0]), ziel[1])
		await frames(2)
		m.zurueck()
		await frames(2)
		assert_eq(m.aktuell_name, "basis", str(ziel[0]))

# --- Schlusspruefung Abschnitt 3 ---

func test_font_licence_is_exported() -> void:
	var t := FileAccess.get_file_as_string("res://export_presets.cfg")
	assert_true(t.contains("assets/schrift/*.txt"), "OFL-Text muss mit in die APK")
	assert_true(FileAccess.file_exists("res://assets/schrift/OFL.txt"))

func test_place_name_follows_stage_on_wide_screen() -> void:
	var host := Control.new()
	host.size = Vector2(900, 1280)
	spawn(host)
	var b := Buehne.new()
	var z := BuehneZustand.basis("streuner")
	b.zeige(z, true)   # wie in der Basis: vor dem ersten Anordnen
	host.add_child(b)
	b.size = Vector2(900, 400)
	await frames(2)
	var schild := b.get_node("schild") as Control
	assert_almost_eq(schild.position.x + schild.size.x / 2.0, 90.0 + 360.0, 0.5, "Ortsschild sitzt mittig am Bild")

func test_tapping_enemy_keeps_fight_inventory_open() -> void:
	var m := await _main()
	m.raid = SchrittRegeln.start(m.charakter, 7, 4)
	m.zeige("raid")
	Kampf.beginne(m.raid, m.charakter, ["hund", "hund"])
	m.aktuell.aktualisiere()
	await frames(2)
	_k(m, "k_item").pressed.emit()
	await frames(1)
	assert_true(_n(m, "Inventar") != null)
	_k(m, "gegner_1").pressed.emit()
	await frames(1)
	assert_true(_n(m, "Inventar") != null, "Zielwahl darf das Inventar nicht schliessen")
	assert_eq(m.aktuell.ziel(), 1)

func test_auto_fight_clears_chosen_target() -> void:
	var m := await _main()
	m.raid = SchrittRegeln.start(m.charakter, 7, 4)
	m.zeige("raid")
	Kampf.beginne(m.raid, m.charakter, ["hund", "hund"])
	m.aktuell.aktualisiere()
	await frames(2)
	_k(m, "gegner_1").pressed.emit()
	assert_eq(m.aktuell.ziel(), 1)
	_k(m, "k_auto").pressed.emit()
	await frames(1)
	assert_eq(m.aktuell.ziel(), -1, "Auto waehlt selbst; ein stehender Rahmen wuerde taeuschen")
	m.raid.kampf.auto = false

func test_same_enemies_get_different_variants_even_when_not_adjacent() -> void:
	var c := Charakter.neu("T", "streuner", false)
	var r := SchrittRegeln.start(c, 7, 1)
	Kampf.beginne(r, c, ["pluenderer", "hund", "pluenderer"])
	var g: Array = BuehneZustand.aus(r, c).gegner
	assert_eq(g[0].variante, 0)
	assert_eq(g[1].variante, 0)
	assert_eq(g[2].variante, 1)
	assert_true(Bilder.gegner_bild("pluenderer", 0) != Bilder.gegner_bild("pluenderer", 1))

func test_old_save_inside_place_event_shows_the_place() -> void:
	var c := Charakter.neu("T", "streuner", false)
	var r := SchrittRegeln.start(c, 7, 1)
	EreignisRegeln.ort(r, c, "bahnhof")
	r.ort_bild = ""   # so kommt ein Spielstand aus 0.2 an
	assert_eq(BuehneZustand.aus(r, c).ort, "bahnhof")

# ---------- Schlusspruefung Abschnitt 3b ----------

func _raid_3b() -> Control:
	var m := await _main()
	m.raid = SchrittRegeln.start(m.charakter, 7, 4)
	m.zeige("raid")
	await frames(2)
	return m

func test_quick_slot_hint_never_hides_the_reason_or_warning() -> void:
	var m := await _raid_3b()
	m.charakter.werte.setze("erschoepft")
	m.aktuell.aktualisiere()
	var h := _n(m, "hinweis") as Label
	assert_true(h.text.contains("erschöpft"))
	(_n(m, "schnell_0") as Fach).pressed.emit()   # Verband bringt nichts
	await frames(2)
	assert_true(h.text.contains("erschöpft"), "Grund bleibt sichtbar: %s" % h.text)
	assert_true(h.text.contains("nichts bringen"), "und die Meldung zum Fach auch: %s" % h.text)

func test_quick_slot_hint_goes_away_when_backpack_closes() -> void:
	var m := await _raid_3b()
	(_n(m, "schnell_0") as Fach).pressed.emit()
	await frames(2)
	assert_true((_n(m, "hinweis") as Label).text.contains("nichts bringen"))
	_k(m, "rucksack").pressed.emit()
	await frames(2)
	_k(m, "schliessen").pressed.emit()
	await frames(2)
	assert_false((_n(m, "hinweis") as Label).text.contains("nichts bringen"))

func test_used_up_quick_slot_in_fight_stops_auto() -> void:
	var m := await _raid_3b()
	Kampf.beginne(m.raid, m.charakter, ["pluenderer"])
	m.charakter.inventar.remove("dosenbohnen", 9)
	m.aktuell.aktualisiere()
	await frames(2)
	_k(m, "k_auto").pressed.emit()
	await frames(1)
	assert_true(bool(m.raid.kampf.auto))
	assert_false((m.aktuell._timer as Timer).is_stopped())
	(_n(m, "k_schnell_1") as Fach).pressed.emit()
	await frames(2)
	assert_false(bool(m.raid.kampf.get("auto", false)), "Auto haelt an")
	assert_true((m.aktuell._timer as Timer).is_stopped())
	assert_eq((_n(m, "auto_meldung") as Label).text, "Davon hast du nichts mehr.")

func test_filled_slot_shows_that_it_is_pressed() -> void:
	var f := Fach.new(100)
	spawn(f)
	f.zeige(ItemStack.make("verband", 2))
	var normal := f.get_theme_stylebox("normal") as StyleBoxTexture
	var gedrueckt := f.get_theme_stylebox("pressed") as StyleBoxTexture
	assert_true(normal.texture != gedrueckt.texture, "ein Tipp ist sichtbar")
