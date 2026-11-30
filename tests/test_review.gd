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
	var schrift := ThemeDB.fallback_font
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
