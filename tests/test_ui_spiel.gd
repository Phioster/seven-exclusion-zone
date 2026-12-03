extends TestCase

const ORDNER := "user://test_ui2"

func _main(groesse := Vector2(720, 1280), paket := "streuner") -> Control:
	var sm := tree.root.get_node("SaveManager")
	sm.ordner = ORDNER
	if DirAccess.dir_exists_absolute(ORDNER):
		for f in DirAccess.get_files_at(ORDNER):
			DirAccess.remove_absolute(ORDNER + "/" + f)
	var host := Control.new()
	host.size = groesse
	spawn(host)
	var m: Control = load("res://scenes/main.tscn").instantiate()
	host.add_child(m)
	await frames(1)
	m.neuer_charakter(0, "Erna", paket, false)
	await frames(2)
	return m

func _raid(groesse := Vector2(720, 1280), paket := "streuner") -> Control:
	var m := await _main(groesse, paket)
	m.raid = SchrittRegeln.start(m.charakter, 7, 4)
	m.zeige("raid")
	await frames(2)
	return m

func _k(m: Node, name: String) -> Button:
	return m.find_child(name, true, false) as Button

func _n(m: Node, name: String) -> Node:
	return m.find_child(name, true, false)

func _gespeichert(_m: Node) -> Dictionary:
	return tree.root.get_node("SaveManager").lade(0)

# ---------- Basis ----------

func test_base_shows_character_and_layout() -> void:
	for groesse in [Vector2(720, 1280), Vector2(720, 1600)]:
		var m := await _main(groesse)
		assert_eq(m.aktuell_name, "basis")
		assert_true((_n(m, "kopf") as Label).text.contains("Erna"))
		assert_true((_n(m, "kopf") as Label).text.contains("Level 1"))
		assert_eq(pruefe_layout(m, groesse), "", str(groesse))
		_k(m, "aufbruch").pressed.emit()
		await frames(2)
		assert_eq(pruefe_layout(m, groesse), "", "Sektionen %s" % groesse)
		await cleanup()

func test_departure_starts_raid_and_saves() -> void:
	var m := await _main()
	_k(m, "aufbruch").pressed.emit()
	await frames(1)
	assert_false(_k(m, "sektion_7").disabled)
	for nr in [6, 5, 4, 3, 2, 1]:
		assert_true(_k(m, "sektion_%d" % nr).disabled, str(nr))
		assert_true(_k(m, "sektion_%d" % nr).text.contains("gesperrt"))
	assert_true(_k(m, "sektion_6").text.contains("Ab Level %d" % int(db().sektion(6).ab_level)))
	assert_true(_k(m, "sektion_5").text.contains("Ab Level %d" % int(db().sektion(5).ab_level)))
	assert_true(_k(m, "sektion_4").text.contains("Noch nicht erreichbar"))
	_k(m, "sektion_7").pressed.emit()
	await frames(2)
	assert_eq(m.aktuell_name, "raid")
	assert_true(_gespeichert(m).raid != null)

func test_departure_blocked_when_overloaded() -> void:
	var m := await _main()
	(m.charakter as Charakter).inventar.bonus_tragkraft = -21.0
	_k(m, "aufbruch").pressed.emit()
	await frames(1)
	assert_true(_k(m, "sektion_7").disabled)
	assert_true(_k(m, "sektion_7").text.contains("schwer"))

func test_sleep_from_base() -> void:
	var m := await _main()
	(m.charakter as Charakter).werte.leben = 20.0
	_k(m, "schlafen").pressed.emit()
	await frames(1)
	_k(m, "bis_abend").pressed.emit()
	await frames(1)
	assert_eq((m.charakter as Charakter).minuten, 20 * 60)
	assert_almost_eq((m.charakter as Charakter).werte.leben, 100.0)
	assert_eq((_gespeichert(m).charakter as Charakter).minuten, 20 * 60)

func test_stash_window_moves_items_both_ways() -> void:
	var m := await _main()
	var c: Charakter = m.charakter
	_k(m, "lager").pressed.emit()
	await frames(1)
	var n := c.inventar.stapel.size()
	_k(m, "inv_0").pressed.emit()
	await frames(1)
	_k(m, "akt_lager").pressed.emit()
	await frames(1)
	assert_eq(c.inventar.stapel.size(), n - 1)
	assert_eq(c.lager.size(), 1)
	assert_eq((_gespeichert(m).charakter as Charakter).lager.size(), 1)
	_k(m, "lager_0").pressed.emit()
	await frames(1)
	_k(m, "akt_holen").pressed.emit()
	await frames(1)
	assert_eq(c.lager.size(), 0)
	assert_eq(c.inventar.stapel.size(), n)
	_k(m, "aus_weste").pressed.emit()
	await frames(1)
	_k(m, "akt_lager").pressed.emit()
	await frames(1)
	assert_true(c.inventar.weste == null)
	_k(m, "schliessen").pressed.emit()
	await frames(1)
	assert_true(_n(m, "Inventar") == null)

func test_switch_character_returns_to_select() -> void:
	var m := await _main()
	_k(m, "auswahl").pressed.emit()
	await frames(1)
	assert_eq(m.aktuell_name, "auswahl")
	assert_true(_k(m, "slot_0").text.contains("Erna"))

# ---------- Raid ----------

func test_raid_layout() -> void:
	for groesse in [Vector2(720, 1280), Vector2(720, 1600)]:
		var m := await _raid(groesse)
		assert_eq(pruefe_layout(m, groesse), "", str(groesse))
		assert_true(_k(m, "weiter").get_global_rect().position.y > groesse.y * 0.5, "Weiter liegt unten")
		assert_true((_n(m, "kopf") as Label).text.contains("Kaiserfeld"))
		await cleanup()

func test_step_button_advances_and_saves() -> void:
	var m := await _raid()
	_k(m, "weiter").pressed.emit()
	await frames(1)
	assert_eq((m.raid as Raid).tiefe, 1)
	assert_true((_n(m, "kopf") as Label).text.contains("Tiefe 1"))
	assert_true(str(_n(m, "log").get("text")).length() > 20)
	assert_eq((_gespeichert(m).raid as Raid).tiefe, 1)

func test_open_event_shows_panel_and_blocks_walking() -> void:
	var m := await _raid()
	EreignisRegeln.ort(m.raid, m.charakter, "dorfkern")
	m.aktuell.aktualisiere()
	await frames(1)
	assert_true(_n(m, "Ereignis") != null)
	assert_true(_k(m, "weiter").disabled)
	assert_true(_k(m, "opt_durchsuchen") != null)
	_k(m, "opt_weiter").pressed.emit()
	await frames(1)
	assert_true(_n(m, "Ereignis") == null)
	assert_false(_k(m, "weiter").disabled)

func test_event_layout_with_many_options() -> void:
	for groesse in [Vector2(720, 1280), Vector2(720, 1600)]:
		var m := await _raid(groesse)
		EreignisRegeln.ueberlebender(m.raid, m.charakter, false, 0, 1)
		m.aktuell.aktualisiere()
		await frames(2)
		assert_eq(pruefe_layout(m, groesse), "", str(groesse))
		await cleanup()

func test_risky_option_shows_risk_and_inactive_is_disabled() -> void:
	var m := await _raid()
	EreignisRegeln.versteck(m.raid, m.charakter, "verschlossen")
	m.aktuell.aktualisiere()
	await frames(1)
	assert_true(_k(m, "opt_dietrich").disabled)
	assert_true(_k(m, "opt_aufbrechen").text.contains("! "))
	assert_false(_k(m, "opt_lassen").disabled)

func test_loot_window_take_full_and_partial_messages() -> void:
	var m := await _raid()
	var c: Charakter = m.charakter
	c.inventar.stapel.clear()
	c.inventar.add("verband", 3)
	while c.inventar.frei() > 0:
		c.inventar.stapel.append(ItemStack.make("werkzeugkasten"))
	var b: Array[ItemStack] = [ItemStack.make("verband", 4), ItemStack.make("armbanduhr")]
	(m.raid as Raid).offen = EreignisRegeln.beute_fenster("Test", "x", b)
	m.aktuell.aktualisiere()
	await frames(1)
	assert_true(_n(m, "Inventar") != null)
	_k(m, "beute_0").pressed.emit()
	await frames(1)
	assert_true((_n(m, "meldung") as Label).text.contains("Nur 2 von 4"))
	_k(m, "beute_1").pressed.emit()
	await frames(1)
	assert_true((_n(m, "meldung") as Label).text.contains("Kein Platz"))
	assert_eq((m.raid as Raid).offen.beute.size(), 2, "nichts verloren")
	_k(m, "schliessen").pressed.emit()
	await frames(1)
	assert_true((m.raid as Raid).offen.is_empty())
	assert_true(_n(m, "Inventar") == null)

func test_take_all_closes_window() -> void:
	var m := await _raid()
	var b: Array[ItemStack] = [ItemStack.make("armbanduhr")]
	(m.raid as Raid).offen = EreignisRegeln.beute_fenster("Test", "x", b)
	m.aktuell.aktualisiere()
	await frames(1)
	_k(m, "alles_nehmen").pressed.emit()
	await frames(1)
	assert_eq((m.charakter as Charakter).inventar.count_of("armbanduhr"), 1)
	assert_true(_n(m, "Inventar") == null)
	assert_eq((_gespeichert(m).charakter as Charakter).inventar.count_of("armbanduhr"), 1)

## Im Beute-Fenster steht das Gefundene klar getrennt ueber dem eigenen Besitz.
func test_loot_window_separates_found_from_own() -> void:
	var m := await _raid()
	var b: Array[ItemStack] = [ItemStack.make("armbanduhr"), ItemStack.make("verband")]
	(m.raid as Raid).offen = EreignisRegeln.beute_fenster("Test", "x", b)
	m.aktuell.aktualisiere()
	await frames(1)
	var gefunden := _n(m, "kopf_gefunden") as Label
	var meins := _n(m, "kopf_meins") as Label
	var angelegt := _n(m, "kopf_angelegt") as Label
	assert_true(gefunden.text.contains("Gefunden") and gefunden.text.contains("mitnehmen"))
	assert_true(meins.text.contains("Dein Rucksack"))
	var fund := _n(m, "raster_fund") as Raster
	var eigen := _n(m, "raster_meins") as Raster
	assert_true(fund != null and eigen != null and fund != eigen)
	assert_true(_k(m, "beute_0").get_parent() == fund)
	assert_true(_k(m, "inv_0").get_parent() == eigen)
	assert_true(gefunden.global_position.y < _k(m, "beute_0").global_position.y)
	assert_true(_k(m, "beute_1").global_position.y < meins.global_position.y)
	assert_true(meins.global_position.y < _k(m, "inv_0").global_position.y)
	assert_true(_k(m, "inv_0").global_position.y < angelegt.global_position.y, "Angelegtes steht im Beute-Fenster ganz unten")
	assert_true(_k(m, "aus_waffe").global_position.y > angelegt.global_position.y)

func test_taking_last_loot_item_closes_window() -> void:
	var m := await _raid()
	var b: Array[ItemStack] = [ItemStack.make("armbanduhr"), ItemStack.make("verband")]
	(m.raid as Raid).offen = EreignisRegeln.beute_fenster("Test", "x", b)
	m.aktuell.aktualisiere()
	await frames(1)
	_k(m, "beute_0").pressed.emit()
	await frames(1)
	assert_true(_n(m, "Inventar") != null, "es liegt noch etwas da")
	_k(m, "beute_0").pressed.emit()
	await frames(1)
	assert_true(_n(m, "Inventar") == null)
	assert_true((m.raid as Raid).offen.is_empty())
	assert_eq((_gespeichert(m).charakter as Charakter).inventar.count_of("armbanduhr"), 1)

func test_backpack_keeps_equipped_first_outside_loot() -> void:
	var m := await _raid()
	_k(m, "rucksack").pressed.emit()
	await frames(1)
	assert_true(_n(m, "kopf_gefunden") == null)
	assert_true((_n(m, "kopf_angelegt") as Label).global_position.y < (_n(m, "kopf_meins") as Label).global_position.y)

func test_backpack_use_equip_drop_read() -> void:
	var m := await _raid()
	var c: Charakter = m.charakter
	c.werte.hunger = 40.0
	c.inventar.add("dok_brief", 1)
	_k(m, "rucksack").pressed.emit()
	await frames(1)
	var idx := -1
	var brief := -1
	for i in c.inventar.stapel.size():
		if c.inventar.stapel[i].id == "dosenbohnen":
			idx = i
		if c.inventar.stapel[i].id == "dok_brief":
			brief = i
	_k(m, "inv_%d" % brief).pressed.emit()
	await frames(1)
	_k(m, "akt_lesen").pressed.emit()
	await frames(1)
	assert_true(_n(m, "Hinweis") != null)
	_k(m, "ok").pressed.emit()
	await frames(1)
	_k(m, "inv_%d" % idx).pressed.emit()
	await frames(1)
	_k(m, "akt_benutzen").pressed.emit()
	await frames(1)
	assert_almost_eq(c.werte.hunger, 70.0)
	var n := c.inventar.stapel.size()
	_k(m, "inv_0").pressed.emit()
	await frames(1)
	_k(m, "akt_ablegen").pressed.emit()
	await frames(1)
	assert_eq(c.inventar.stapel.size(), n - 1)
	assert_eq(str((m.raid as Raid).offen.typ), "beute", "liegt am Boden und ist rueckholbar")

func test_lethal_warning_visible() -> void:
	var m := await _raid()
	var c: Charakter = m.charakter
	c.werte.leben = 2.0
	c.werte.setze("blutung_schwer")
	m.aktuell.aktualisiere()
	await frames(1)
	assert_true((_n(m, "hinweis") as Label).text.contains("tödlich"))
	assert_true((_n(m, "Zustaende") as Label).text.contains("Starke Blutung"))

func test_rest_asks_when_lethal() -> void:
	var m := await _raid()
	var c: Charakter = m.charakter
	c.werte.leben = 10.0
	c.werte.setze("blutung_schwer")
	_k(m, "rasten").pressed.emit()
	await frames(1)
	assert_true(_n(m, "Frage") != null)
	assert_eq(c.minuten, 480, "noch nicht gerastet")
	_k(m, "nein").pressed.emit()
	await frames(1)
	assert_eq(m.aktuell_name, "raid")

func test_return_home_shows_result_then_base() -> void:
	var m := await _raid()
	var c: Charakter = m.charakter
	c.inventar.add("armbanduhr", 1, false)
	(m.raid as Raid).tiefe = 2
	(m.raid as Raid).xp = 60
	_k(m, "umkehren").pressed.emit()
	await frames(1)
	assert_true(_k(m, "weiter").text.contains("Zurück"))
	_k(m, "weiter").pressed.emit()
	await frames(2)
	assert_eq(m.aktuell_name, "ergebnis")
	assert_true((_n(m, "titel") as Label).text.contains("Zurück"))
	assert_true((_n(m, "liste") as Label).text.contains("Armbanduhr"))
	assert_true((_n(m, "info") as Label).text.contains("LEVEL 2"))
	assert_true(_gespeichert(m).raid == null)
	assert_eq(pruefe_layout(m, Vector2(720, 1280)), "")
	_k(m, "weiter").pressed.emit()
	await frames(1)
	assert_eq(m.aktuell_name, "basis")

func test_death_shows_result_with_losses() -> void:
	var m := await _raid()
	var c: Charakter = m.charakter
	c.inventar.add("armbanduhr", 1, false)
	c.werte.leben = 2.0
	c.werte.setze("blutung_schwer")
	_k(m, "weiter").pressed.emit()
	await frames(2)
	assert_eq(m.aktuell_name, "ergebnis")
	assert_true((_n(m, "titel") as Label).text.contains("gestorben"))
	assert_true((_n(m, "liste") as Label).text.contains("Armbanduhr"))
	assert_eq(c.inventar.count_of("armbanduhr"), 0)
	assert_true(_gespeichert(m).raid == null)

# ---------- Kampf ----------

func _kampf(gegner := ["pluenderer"], groesse := Vector2(720, 1280)) -> Control:
	var m := await _raid(groesse)
	Kampf.beginne(m.raid, m.charakter, gegner)
	m.aktuell.aktualisiere()
	await frames(2)
	return m

func test_fight_panel_layout_and_buttons() -> void:
	for groesse in [Vector2(720, 1280), Vector2(720, 1600)]:
		var m := await _kampf(["pluenderer", "hund", "einzelgaenger"], groesse)
		assert_true(_n(m, "Kampf") != null)
		assert_eq(pruefe_layout(m, groesse), "", str(groesse))
		assert_true(_k(m, "k_schuss_koerper").text.contains("70"))
		assert_true(_k(m, "k_fliehen").text.contains("%"))
		assert_true(_k(m, "k_nachladen").disabled)
		await cleanup()

func test_fight_action_button_plays_round_and_saves() -> void:
	var m := await _kampf()
	(m.raid as Raid).kampf.gegner[0].leben = 100000.0
	_k(m, "k_schuss_koerper").pressed.emit()
	await frames(1)
	assert_eq((m.charakter as Charakter).inventar.waffe.geladen, 6)
	assert_eq(int((_gespeichert(m).raid as Raid).kampf.runde), 1)
	assert_true((_n(m, "kampf_log") as Label).text.length() > 5)

func test_auto_runs_and_stops_with_message() -> void:
	var m := await _kampf()
	var c: Charakter = m.charakter
	(m.raid as Raid).kampf.gegner[0].leben = 100000.0
	_k(m, "k_auto").pressed.emit()
	await frames(1)
	assert_true(bool((m.raid as Raid).kampf.auto))
	assert_true(_k(m, "k_auto").text.contains("AN"))
	m.aktuell.auto_tick()
	await frames(1)
	assert_eq(int((m.raid as Raid).kampf.runde), 1)
	c.werte.leben = 30.0
	m.aktuell.auto_tick()
	await frames(1)
	assert_false(bool((m.raid as Raid).kampf.auto))
	assert_true((_n(m, "auto_meldung") as Label).visible)
	assert_true((_n(m, "auto_meldung") as Label).text.contains("Auto gestoppt"))
	assert_almost_eq(c.werte.leben, 30.0, 0.001, "beim Halt keine Aktion")
	assert_eq(int((m.raid as Raid).kampf.runde), 1)

func test_manual_action_turns_auto_off() -> void:
	var m := await _kampf()
	(m.raid as Raid).kampf.gegner[0].leben = 100000.0
	_k(m, "k_auto").pressed.emit()
	await frames(1)
	_k(m, "k_nahkampf").pressed.emit()
	await frames(1)
	assert_false(bool((m.raid as Raid).kampf.auto))

func test_item_in_fight_via_panel() -> void:
	var m := await _kampf()
	var c: Charakter = m.charakter
	(m.raid as Raid).kampf.gegner[0].leben = 100000.0
	c.werte.setze("blutung_leicht")
	_k(m, "k_item").pressed.emit()
	await frames(1)
	var idx := -1
	for i in c.inventar.stapel.size():
		if c.inventar.stapel[i].id == "verband":
			idx = i
	assert_true(_k(m, "inv_%d" % idx) != null)
	_k(m, "inv_%d" % idx).pressed.emit()
	await frames(1)
	assert_eq(c.inventar.count_of("verband"), 1)
	assert_eq(int((m.raid as Raid).kampf.runde), 1)
	assert_true(_n(m, "Kampf") != null)

func test_victory_shows_loot_window() -> void:
	var m := await _kampf()
	(m.raid as Raid).kampf.gegner[0].leben = 0.1
	for i in 30:
		if (m.raid as Raid).kampf.is_empty():
			break
		(m.charakter as Charakter).inventar.waffe.geladen = 8
		(m.charakter as Charakter).werte.leben = 100.0
		_k(m, "k_schuss_koerper").pressed.emit()
		await frames(1)
	assert_true((m.raid as Raid).kampf.is_empty())
	assert_true(_n(m, "Kampf") == null)
	assert_true(_n(m, "Inventar") != null, "Beute-Fenster")

func test_death_in_fight_goes_to_result() -> void:
	var m := await _kampf(["einzelgaenger", "einzelgaenger", "einzelgaenger"])
	(m.charakter as Charakter).werte.leben = 3.0
	for i in 40:
		if m.aktuell_name != "raid":
			break
		for g in (m.raid as Raid).kampf.gegner:
			g.leben = 100000.0
		_k(m, "k_nahkampf").pressed.emit()
		await frames(1)
	assert_eq(m.aktuell_name, "ergebnis")

func test_settings_slider_changes_threshold() -> void:
	var m := await _raid()
	var e := tree.root.get_node("Einstellungen")
	var alt: int = e.auto_schwelle
	_k(m, "einstellungen").pressed.emit()
	await frames(1)
	(_n(m, "schwelle") as HSlider).value = 60
	assert_eq(e.auto_schwelle, 60)
	assert_true((_n(m, "schwelle_text") as Label).text.contains("60"))
	assert_eq(pruefe_layout(m, Vector2(720, 1280)), "")
	_k(m, "einst_zu").pressed.emit()
	e.setze_schwelle(alt)

func test_resume_running_fight_from_save() -> void:
	var m := await _kampf(["pluenderer", "hund"])
	_k(m, "k_schuss_koerper").pressed.emit()
	await frames(1)
	var vorher := JSON.stringify((m.raid as Raid).to_dict(), "", true)
	m.zur_auswahl()
	await frames(1)
	_k(m, "slot_0").pressed.emit()
	await frames(2)
	assert_eq(m.aktuell_name, "raid")
	assert_true(_n(m, "Kampf") != null)
	assert_eq(JSON.stringify((m.raid as Raid).to_dict(), "", true), vorher)

# --- Buehne im Raid ---

func test_raid_stage_is_edge_to_edge() -> void:
	var m := await _raid()
	var b := _n(m, "Buehne") as Control
	assert_true(b != null)
	var rect := b.get_global_rect()
	assert_almost_eq(rect.position.x, 0.0, 0.5)
	assert_almost_eq(rect.size.x, 720.0, 0.5)
	assert_almost_eq(rect.size.y, Buehne.HOEHE + Buehne.SCHILD_UEBERHANG, 0.5)
	assert_true((_n(m, "hintergrund") as TextureRect).texture == Bilder.hole("ort", "weg_07"))

func test_raid_stage_follows_place_and_weather() -> void:
	var m := await _raid()
	EreignisRegeln.ort(m.raid, m.charakter, "bahnhof")
	m.raid.wetter = "regen"
	(_n(m, "Raid") as Control).aktualisiere()
	await frames(1)
	assert_true((_n(m, "hintergrund") as TextureRect).texture == Bilder.hole("ort", "bahnhof"))
	assert_true((_n(m, "regen") as CanvasItem).visible)

func test_log_keeps_nine_lines_at_720x1280() -> void:
	var m := await _raid()
	var l := _n(m, "log") as RichTextLabel
	var zeile := l.get_theme_font("normal_font").get_height(UI.SCHRIFT_KLEIN)
	assert_true(l.size.y >= 9.0 * zeile, "Protokoll %s hoch, Zeile %s" % [l.size.y, zeile])

func test_values_are_in_two_columns() -> void:
	var m := await _raid()
	var w := _n(m, "Raid").find_child("Werte", true, false) as WerteAnzeige
	assert_almost_eq(w.leben.global_position.y, w.energie.global_position.y, 0.5)
	assert_true(w.energie.global_position.x > w.leben.global_position.x + 200.0)
	assert_true(w.hunger.global_position.y > w.leben.global_position.y)

func test_fast_steps_are_not_delayed() -> void:
	var m := await _raid()
	var raid := _n(m, "Raid")
	var zaehler := [0]
	raid._tue(func() -> void: zaehler[0] += 1)
	raid._tue(func() -> void: zaehler[0] += 1)
	assert_eq(zaehler[0], 2)

func test_settings_window_has_effects_switch() -> void:
	var m := await _raid()
	var e := tree.root.get_node("Einstellungen")
	_k(m, "einstellungen").pressed.emit()
	await frames(1)
	var s := _n(m, "effekte") as CheckButton
	assert_true(s != null)
	s.toggled.emit(false)
	assert_false(e.effekte)
	s.toggled.emit(true)
	assert_true(e.effekte)

# --- Kampf auf der Buehne ---

func _kampf_b(gegner := ["hund", "pluenderer"]) -> Control:
	var m := await _raid()
	Kampf.beginne(m.raid, m.charakter, gegner)
	(_n(m, "Raid") as Control).aktualisiere()
	await frames(2)
	return m

func _frei(m: Control, fenster: String) -> bool:
	var b := (_n(m, "Buehne") as Control).get_global_rect()
	var f := _n(m, fenster) as Control
	return f != null and f.get_global_rect().position.y >= b.end.y - 0.5

func test_fight_window_leaves_stage_uncovered() -> void:
	var m := await _kampf_b()
	assert_true(_frei(m, "Kampf"))
	assert_eq(pruefe_layout(m, Vector2(720, 1280)), "")

func test_fight_with_three_enemies_fits_small_screen() -> void:
	var m := await _raid(Vector2(720, 1280), "soldat")
	Kampf.beginne(m.raid, m.charakter, ["pluenderer", "pluenderer", "hund"])
	m.charakter.werte.setze("blutung_leicht")
	(_n(m, "Raid") as Control).aktualisiere()
	await frames(2)
	assert_true(_frei(m, "Kampf"))
	assert_eq(pruefe_layout(m, Vector2(720, 1280)), "")

func test_enemy_bars_on_stage_match_fight() -> void:
	var m := await _kampf_b()
	m.raid.kampf.gegner[1].leben = float(m.raid.kampf.gegner[1].max) / 4.0
	(_n(m, "Raid") as Control).aktualisiere()
	await frames(1)
	var balken := _n(m, "gegner_1").get_node("leben") as ProgressBar
	assert_almost_eq(balken.value / balken.max_value, 0.25, 0.01)
	assert_eq((_n(m, "gegner_1").get_node("name") as Label).text, str(m.raid.kampf.gegner[1].name))

func test_tapping_enemy_selects_target() -> void:
	var m := await _kampf_b()
	var raid := _n(m, "Raid")
	assert_eq(raid.ziel(), -1)
	_k(m, "gegner_1").pressed.emit()
	await frames(1)
	assert_eq(raid.ziel(), 1)
	assert_true((_n(m, "gegner_1").get_node("ziel") as CanvasItem).visible)
	assert_false((_n(m, "gegner_0").get_node("ziel") as CanvasItem).visible)
	m.raid.kampf.gegner[1].leben = 0.0
	raid.aktualisiere()
	assert_eq(raid.ziel(), -1, "tote Ziele werden abgewaehlt")

func test_selected_target_takes_the_hit() -> void:
	for versuch in 30:
		var m := await _kampf_b(["pluenderer", "pluenderer"])
		_k(m, "gegner_1").pressed.emit()
		var vor0 := float(m.raid.kampf.gegner[0].leben)
		var vor1 := float(m.raid.kampf.gegner[1].leben)
		m.raid.rng = Rng.new(versuch)
		_k(m, "k_nahkampf").pressed.emit()
		await frames(1)
		if m.raid == null or m.raid.kampf.is_empty():
			await cleanup()
			continue
		assert_almost_eq(float(m.raid.kampf.gegner[0].leben), vor0, 0.001, "der andere bleibt unberuehrt")
		if float(m.raid.kampf.gegner[1].leben) < vor1:
			return
		await cleanup()
	assert_true(false, "in 30 Versuchen kein Treffer auf das gewaehlte Ziel")

func test_fight_buttons_unchanged() -> void:
	var m := await _kampf_b()
	for id in ["k_schuss_koerper", "k_schuss_kopf", "k_nahkampf", "k_nachladen", "k_item", "k_fliehen", "k_auto"]:
		assert_true(_k(m, id) != null, id)
	assert_true(_n(m, "eigenes_leben") != null)
	assert_true(_n(m, "kampf_log") != null)

func test_event_window_leaves_stage_uncovered() -> void:
	var m := await _raid()
	EreignisRegeln.ort(m.raid, m.charakter, "dorfkern")
	(_n(m, "Raid") as Control).aktualisiere()
	await frames(2)
	assert_true(_frei(m, "Ereignis"))
	assert_eq(pruefe_layout(m, Vector2(720, 1280)), "")

func test_fight_ends_and_stage_is_empty_again() -> void:
	var m := await _kampf_b(["hund"])
	m.raid.kampf = {}
	(_n(m, "Raid") as Control).aktualisiere()
	await frames(1)
	assert_true(_n(m, "Kampf") == null)
	assert_false((_n(m, "gegner_0") as CanvasItem).visible)


# --- Inventar als Raster ---

func test_loot_window_leaves_stage_uncovered() -> void:
	var m := await _raid()
	var b: Array[ItemStack] = [ItemStack.make("armbanduhr")]
	(m.raid as Raid).offen = EreignisRegeln.beute_fenster("Test", "x", b)
	m.aktuell.aktualisiere()
	await frames(2)
	assert_true(_frei(m, "Inventar"))
	assert_eq(pruefe_layout(m, Vector2(720, 1280)), "")

func test_backpack_grid_has_one_slot_per_place() -> void:
	var m := await _raid()
	var c: Charakter = m.charakter
	_k(m, "rucksack").pressed.emit()
	await frames(1)
	var g := _n(m, "raster_meins") as Raster
	assert_eq(g.get_child_count(), c.inventar.plaetze())
	assert_true((_n(m, "kopf_meins") as Label).text.contains("%d/%d" % [c.inventar.stapel.size(), c.inventar.plaetze()]))

func test_28_places_scroll_without_overflow() -> void:
	var m := await _raid()
	var c: Charakter = m.charakter
	c.inventar.rucksack = ItemStack.make("armeerucksack")
	assert_eq(c.inventar.plaetze(), 28)
	_k(m, "rucksack").pressed.emit()
	await frames(2)
	assert_eq((_n(m, "raster_meins") as Raster).get_child_count(), 28)
	assert_eq(pruefe_layout(m, Vector2(720, 1280)), "")
	var roll := _n(m, "liste_rollen") as ScrollContainer
	assert_true(roll.get_global_rect().end.y <= 1281.0)

func test_storage_grid_grows_beyond_limit() -> void:
	var m := await _main()
	var c: Charakter = m.charakter
	for i in Charakter.LAGER_PLAETZE + 3:
		c.lager.append(ItemStack.make("armbanduhr"))
	_k(m, "lager").pressed.emit()
	await frames(2)
	assert_eq((_n(m, "raster_lager") as Raster).get_child_count(), Charakter.LAGER_PLAETZE + 3)
	assert_true(_k(m, "lager_%d" % (Charakter.LAGER_PLAETZE + 2)) != null)

func test_equipment_slots_show_equipped_and_empty_names() -> void:
	var m := await _raid(Vector2(720, 1280), "soldat")
	var c: Charakter = m.charakter
	_k(m, "rucksack").pressed.emit()
	await frames(1)
	assert_true(_n(m, "ausruestung") != null)
	for platz in Inventar.AUSRUESTUNG:
		var f := _k(m, "aus_%s" % platz) as Fach
		assert_eq(f.leer(), c.inventar.get(platz) == null, platz)
		assert_eq(f.disabled, c.inventar.get(platz) == null, platz)

func test_weapon_detail_shows_magazine() -> void:
	var m := await _raid(Vector2(720, 1280), "soldat")
	var c: Charakter = m.charakter
	_k(m, "rucksack").pressed.emit()
	await frames(1)
	_k(m, "aus_waffe").pressed.emit()
	await frames(1)
	var d := _n(m, "detail") as Label
	assert_true(d.text.contains(str(c.inventar.waffe.data().name)))
	assert_true(d.text.contains("%d/%d" % [c.inventar.waffe.geladen, int(c.inventar.waffe.data().magazin)]))
	assert_true(_k(m, "akt_abnehmen") != null and _k(m, "akt_nachladen") != null)

func test_fight_mode_only_allows_food_drink_meds() -> void:
	var m := await _kampf_b(["hund"])
	var c: Charakter = m.charakter
	c.inventar.stapel.clear()
	c.inventar.add("verband", 1)
	c.inventar.add("werkzeugkasten", 1)
	_k(m, "k_item").pressed.emit()
	await frames(1)
	assert_false(_k(m, "inv_0").disabled)
	assert_true(_k(m, "inv_1").disabled)
	assert_true(_n(m, "ausruestung") == null or not (_n(m, "ausruestung") as CanvasItem).visible)

# --- Schnellfaecher ---

func _reihe(m: Node, name := "schnellreihe") -> Schnellreihe:
	return m.find_child(name, true, false) as Schnellreihe

func test_raid_shows_six_quick_slots_with_bag_items() -> void:
	var m := await _raid()
	var reihe := _reihe(m)
	assert_eq(reihe.get_child_count(), 6)
	assert_eq(reihe.menge(0), 2, "zwei Verbaende")
	assert_eq(reihe.menge(1), 1)
	assert_eq(reihe.menge(3), 0)
	assert_true((_n(m, "schnell_1") as Fach).stapel.id == "dosenbohnen")
	assert_true((_n(m, "schnell_3") as Fach).leer())
	assert_eq(pruefe_layout(m, Vector2(720, 1280)), "")

func test_tapping_quick_slot_uses_one_item() -> void:
	var m := await _raid()
	m.charakter.werte.hunger = 40.0
	(_n(m, "schnell_1") as Fach).pressed.emit()
	await frames(2)
	assert_eq(m.charakter.inventar.count_of("dosenbohnen"), 0)
	assert_true(m.charakter.werte.hunger > 40.0)
	assert_true(m.raid.log[m.raid.log.size() - 1].begins_with("Du benutzt: Dosenbohnen"), m.raid.log[m.raid.log.size() - 1])
	assert_eq(_reihe(m).menge(1), 0)

func test_used_up_quick_slot_stays_assigned_and_greyed() -> void:
	var m := await _raid()
	m.charakter.werte.hunger = 40.0
	(_n(m, "schnell_1") as Fach).pressed.emit()
	await frames(2)
	var f := _n(m, "schnell_1") as Fach
	assert_eq(m.charakter.schnell[1], "dosenbohnen")
	assert_true(f.modulate.a < 0.5)
	assert_false(f.leer(), "das Bild bleibt stehen")
	var zeilen: int = m.raid.log.size()
	f.pressed.emit()
	await frames(2)
	assert_eq((_n(m, "hinweis") as Label).text, "Davon hast du nichts mehr.")
	assert_eq(m.raid.log.size(), zeilen)
	m.charakter.inventar.add("dosenbohnen", 2)
	m.aktuell.aktualisiere()
	assert_eq(_reihe(m).menge(1), 2, "fuellt sich wieder")
	assert_almost_eq((_n(m, "schnell_1") as Fach).modulate.a, 1.0)

func test_quick_slot_without_effect_consumes_nothing() -> void:
	var m := await _raid()
	(_n(m, "schnell_0") as Fach).pressed.emit()   # Verband bei voller Gesundheit
	await frames(2)
	assert_eq(m.charakter.inventar.count_of("verband"), 2)
	assert_eq((_n(m, "hinweis") as Label).text, "Das würde gerade nichts bringen.")
	_k(m, "weiter").pressed.emit()
	await frames(2)
	assert_true((_n(m, "hinweis") as Label).text != "Das würde gerade nichts bringen.", "Meldung verschwindet mit der naechsten Aktion")

func test_empty_quick_slot_opens_backpack() -> void:
	var m := await _raid()
	(_n(m, "schnell_5") as Fach).pressed.emit()
	await frames(2)
	assert_true(_n(m, "Inventar") != null)

func test_quick_slot_in_fight_costs_the_round_and_stops_auto() -> void:
	var m := await _kampf()
	m.charakter.werte.hunger = 40.0
	m.raid.kampf.auto = true
	var runde := int(m.raid.kampf.runde)
	assert_eq(_reihe(m, "k_schnellreihe").get_child_count(), 6)
	(_n(m, "k_schnell_1") as Fach).pressed.emit()
	await frames(2)
	assert_eq(m.charakter.inventar.count_of("dosenbohnen"), 0)
	assert_true(m.raid.kampf.is_empty() or int(m.raid.kampf.runde) > runde, "die Runde ist verbraucht")
	assert_true(m.raid.kampf.is_empty() or not bool(m.raid.kampf.auto), "Auto haelt an")

func test_quick_slot_in_fight_without_effect_keeps_the_round() -> void:
	var m := await _kampf()
	var runde := int(m.raid.kampf.runde)
	(_n(m, "k_schnell_0") as Fach).pressed.emit()
	await frames(2)
	assert_eq(int(m.raid.kampf.runde), runde)
	assert_eq(m.charakter.inventar.count_of("verband"), 2)
	assert_eq((_n(m, "auto_meldung") as Label).text, "Das würde gerade nichts bringen.")

func test_fight_window_with_quick_slots_fits() -> void:
	for groesse in [Vector2(720, 1280), Vector2(720, 1600), Vector2(1000, 1280)]:
		var m := await _kampf(["pluenderer_bewaffnet", "hund", "bandit"], groesse)
		assert_eq(pruefe_layout(m, groesse), "", str(groesse))
		var reihe := _reihe(m, "k_schnellreihe")
		var fenster := (_n(m, "Kampf") as Control).get_global_rect()
		assert_true(reihe.get_global_rect().position.x >= fenster.position.x - 0.5 and reihe.get_global_rect().end.x <= fenster.end.x + 0.5, "Reihe im Fenster %s" % groesse)
		await cleanup()

func test_backpack_can_assign_and_remove_quick_slot() -> void:
	var m := await _raid()
	m.charakter.inventar.add("schokolade", 1)
	_k(m, "rucksack").pressed.emit()
	await frames(2)
	var index := -1
	for i in m.charakter.inventar.stapel.size():
		if m.charakter.inventar.stapel[i].id == "schokolade":
			index = i
	(_n(m, "Inventar") as InventarPanel)._aktionen_stapel(index)
	await frames(1)
	assert_eq(_k(m, "akt_schnell").text, "Auf Schnellfach legen")
	_k(m, "akt_schnell").pressed.emit()
	await frames(2)
	assert_true(m.charakter.schnell_hat("schokolade"))
	assert_eq(_reihe(m).menge(3), 1, "die Reihe im Raid zeigt es sofort")
	(_n(m, "Inventar") as InventarPanel)._aktionen_stapel(index)
	await frames(1)
	assert_eq(_k(m, "akt_schnell").text, "Vom Schnellfach nehmen")
	_k(m, "akt_schnell").pressed.emit()
	await frames(2)
	assert_false(m.charakter.schnell_hat("schokolade"))

func test_weapons_have_no_quick_slot_action() -> void:
	var m := await _raid()
	_k(m, "rucksack").pressed.emit()
	await frames(2)
	(_n(m, "Inventar") as InventarPanel)._aktionen_stapel(0)   # 9-mm-Patronen
	await frames(1)
	assert_true(_k(m, "akt_schnell") == null)

# --- Rucksack: Schnellfaecher, Zustand, Waffenwerte ---

func test_backpack_shows_quick_slots_and_vitals() -> void:
	for groesse in [Vector2(720, 1280), Vector2(720, 1600)]:
		var m := await _raid(groesse)
		var c: Charakter = m.charakter
		c.schnell_lege("verband")
		_k(m, "rucksack").pressed.emit()
		await frames(2)
		var p := _n(m, "Inventar")
		var reihe := p.find_child("schnell", true, false) as Schnellreihe
		assert_eq(reihe.menge(c.schnell.find("verband")), c.inventar.count_of("verband"))
		assert_true(p.find_child("inv_zustand", true, false) is WerteAnzeige)
		assert_true((_n(m, "kopf_meins") as Control).global_position.y < reihe.global_position.y, "Schnellfaecher unter dem Rucksack")
		assert_eq(pruefe_layout(m, groesse), "", str(groesse))
		await cleanup()

func test_quick_slot_in_backpack_opens_the_item_actions() -> void:
	var m := await _raid()
	var c: Charakter = m.charakter
	c.schnell_lege("verband")
	var platz := c.schnell.find("verband")
	_k(m, "rucksack").pressed.emit()
	await frames(2)
	var p := _n(m, "Inventar")
	(p.find_child("invschnell_%d" % platz, true, false) as Button).pressed.emit()
	await frames(1)
	assert_true((_n(m, "detail") as Label).text.begins_with("Verband"))
	_k(m, "akt_schnell").pressed.emit()
	await frames(1)
	assert_false(c.schnell_hat("verband"))
	var leer := c.schnell.find("")
	(p.find_child("invschnell_%d" % leer, true, false) as Button).pressed.emit()
	await frames(1)
	assert_true((p.find_child("meldung", true, false) as Label).text.contains("Schnellfach"))

func test_weapon_details_show_damage_and_hit_chance() -> void:
	var pistole := ItemStack.make("pistole_9mm")
	var t := InventarPanel.daten_text(pistole)
	assert_true(t.contains("Schaden 14 ×2 Schuss"), t)
	assert_true(t.contains("Treffer 70 %"), t)
	assert_true(t.contains("laut"), t)
	assert_true(InventarPanel.daten_text(ItemStack.make("beil")).contains("Schaden 20"))
	assert_true(InventarPanel.daten_text(ItemStack.make("lederjacke")).contains("Schutz 10 %"))
	assert_true(InventarPanel.daten_text(ItemStack.make("wanderrucksack")).contains("10 Plätze"))
	assert_eq(InventarPanel.daten_text(ItemStack.make("verband")), "")
	assert_true(InventarPanel.daten_kurz("pistole_9mm").contains("Schaden 14 ×2"))
	assert_true(InventarPanel.wirkung_text(Daten.item("verband")).contains("bremst: Starke Blutung"))
	assert_false(InventarPanel.wirkung_text(Daten.item("druckverband")).contains("bremst"))

func test_equipped_weapon_actions_show_its_damage() -> void:
	var m := await _raid()
	var c: Charakter = m.charakter
	_k(m, "rucksack").pressed.emit()
	await frames(2)
	assert_true((_n(m, "kopf_angelegt") as Label).text.contains("Schutz"))
	if c.inventar.waffe != null:
		(_n(m, "aus_waffe") as Button).pressed.emit()
		await frames(1)
		assert_true((_n(m, "daten") as Label).text.contains("Schaden"))

# --- Lager: direkt benutzen; Ziehen und Ablegen ---

func _lager_fenster() -> Array:
	var m := await _main()
	var c: Charakter = m.charakter
	c.lager.append(ItemStack.make("dosenbohnen", 2))
	c.lager.append(ItemStack.make("beil"))
	_k(m, "lager").pressed.emit()
	await frames(2)
	return [m, c, _n(m, "Inventar") as InventarPanel]

func _inv_index(c: Charakter, id: String) -> int:
	for i in c.inventar.stapel.size():
		if c.inventar.stapel[i].id == id:
			return i
	return -1

func test_stash_items_can_be_used_without_moving_them() -> void:
	var a := await _lager_fenster()
	var m: Control = a[0]
	var c: Charakter = a[1]
	c.werte.hunger = 30.0
	var im_rucksack := c.inventar.count_of("dosenbohnen")
	_k(m, "lager_0").pressed.emit()
	await frames(1)
	assert_true((_n(m, "detail") as Label).text.begins_with("Dosenbohnen"))
	_k(m, "akt_benutzen").pressed.emit()
	await frames(1)
	assert_true(c.werte.hunger > 30.0)
	assert_eq(c.lager[0].n, 1)
	assert_eq(c.inventar.count_of("dosenbohnen"), im_rucksack)
	assert_eq((_gespeichert(m).charakter as Charakter).lager[0].n, 1)
	_k(m, "lager_0").pressed.emit()
	await frames(1)
	c.werte.hunger = 30.0
	_k(m, "akt_benutzen").pressed.emit()
	await frames(1)
	assert_eq(c.lager.size(), 1, "der leere Stapel ist weg")
	assert_eq(c.lager[0].id, "beil")

func test_stash_weapon_shows_its_damage_before_taking_it() -> void:
	var a := await _lager_fenster()
	var m: Control = a[0]
	_k(m, "lager_1").pressed.emit()
	await frames(1)
	assert_true((_n(m, "daten") as Label).text.contains("Schaden 20"))
	assert_true(_k(m, "akt_benutzen") == null)

func test_dropping_moves_between_backpack_and_stash() -> void:
	var a := await _lager_fenster()
	var c: Charakter = a[1]
	var p: InventarPanel = a[2]
	var n := c.inventar.stapel.size()
	p.lasse_fallen("lager", 1, "inv", 3)
	assert_eq(c.lager.size(), 1)
	assert_eq(_inv_index(c, "beil"), n)
	p.lasse_fallen("inv", n, "lager", 7)
	assert_eq(c.inventar.stapel.size(), n)
	assert_eq(c.lager.size(), 2)
	assert_eq((_gespeichert(a[0]).charakter as Charakter).lager.size(), 2)

func test_dropping_on_a_quick_slot_assigns_it() -> void:
	var a := await _lager_fenster()
	var c: Charakter = a[1]
	var p: InventarPanel = a[2]
	for i in Charakter.SCHNELL_PLAETZE:
		c.schnell[i] = ""
	p.lasse_fallen("inv", _inv_index(c, "verband"), "schnell", 4)
	assert_eq(c.schnell[4], "verband")
	p.lasse_fallen("inv", _inv_index(c, "wasser"), "schnell", 4)
	assert_eq(c.schnell[4], "wasser")
	assert_false(c.schnell_hat("verband"), "ein Fach haelt genau eine Art")
	p.lasse_fallen("inv", _inv_index(c, "verband"), "schnell", 0)
	p.lasse_fallen("inv", _inv_index(c, "verband"), "schnell", 4)
	assert_eq(c.schnell[4], "verband")
	assert_eq(c.schnell[0], "wasser", "liegt die Art schon woanders, tauschen die Faecher")
	p.lasse_fallen("schnell", 4, "schnell", 2)
	assert_eq(c.schnell[2], "verband")
	p.lasse_fallen("schnell", 2, "", -1)
	assert_false(c.schnell_hat("verband"), "aus der Leiste gezogen")
	p.lasse_fallen("inv", _inv_index(c, "muni_9mm"), "schnell", 5)
	assert_eq(c.schnell[5], "")
	assert_true((p.find_child("meldung", true, false) as Label).text.contains("Schnellfach"))
	p.lasse_fallen("lager", 0, "schnell", 5)
	assert_eq(c.schnell[5], "", "aus dem Lager geht es nicht direkt aufs Schnellfach")

func test_dropping_equips_unequips_and_reorders() -> void:
	var a := await _lager_fenster()
	var c: Charakter = a[1]
	var p: InventarPanel = a[2]
	p.lasse_fallen("lager", 1, "inv", 0)
	var alt: ItemStack = c.inventar.nahkampf
	p.lasse_fallen("inv", _inv_index(c, "beil"), "aus", "nahkampf")
	assert_eq(c.inventar.nahkampf.id, "beil")
	p.lasse_fallen("aus", "nahkampf", "inv", 2)
	assert_true(c.inventar.nahkampf == null)
	assert_true(_inv_index(c, "beil") >= 0)
	if alt != null:
		assert_true(_inv_index(c, alt.id) >= 0)
	var erste := c.inventar.stapel[0].id
	var zweite := c.inventar.stapel[1].id
	p.lasse_fallen("inv", 0, "inv", 1)
	assert_eq(c.inventar.stapel[0].id, zweite)
	assert_eq(c.inventar.stapel[1].id, erste)
	var vorher := c.inventar.stapel.size()
	p.lasse_fallen("inv", _inv_index(c, "verband"), "aus", "waffe")
	assert_eq(c.inventar.stapel.size(), vorher, "ein Verband laesst sich nicht anlegen")
	p.lasse_fallen("inv", 0, "", -1)
	assert_eq(c.inventar.stapel.size(), vorher, "ins Leere fallen lassen aendert nichts")

func _maus(m: Control, ort: Vector2, gedrueckt: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = gedrueckt
	e.position = ort
	e.global_position = ort
	m.get_viewport().push_input(e, true)

func _maus_nach(m: Control, ort: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = ort
	e.global_position = ort
	e.button_mask = MOUSE_BUTTON_MASK_LEFT
	m.get_viewport().push_input(e, true)

func test_hold_and_drag_with_the_finger_moves_an_item() -> void:
	var a := await _lager_fenster()
	var m: Control = a[0]
	var c: Charakter = a[1]
	var p: InventarPanel = a[2]
	var von := _k(m, "lager_1")
	var nach := _k(m, "inv_%d" % c.inventar.stapel.size())
	var start := von.get_global_rect().get_center()
	var ziel := nach.get_global_rect().get_center()
	_maus(m, start, true)
	await tree.create_timer(Fach.HALTE_ZEIT + 0.15).timeout
	assert_true(p.get_node_or_null("geist") != null, "nach dem Halten haengt das Bild am Finger")
	_maus_nach(m, ziel)
	await frames(1)
	_maus(m, ziel, false)
	await tree.create_timer(0.15).timeout
	assert_true(_inv_index(c, "beil") >= 0, "das Beil liegt im Rucksack")
	assert_eq(c.lager.size(), 1)
	assert_true(_n(m, "Aktionen") == null, "das Loslassen zaehlt nicht als Tipp")
	assert_true(p.get_node_or_null("geist") == null)

func test_short_tap_and_swipe_do_not_start_a_drag() -> void:
	var a := await _lager_fenster()
	var m: Control = a[0]
	var p: InventarPanel = a[2]
	var ort := _k(m, "lager_1").get_global_rect().get_center()
	_maus(m, ort, true)
	await frames(2)
	_maus(m, ort, false)
	await tree.create_timer(Fach.HALTE_ZEIT + 0.15).timeout
	assert_true(p.get_node_or_null("geist") == null, "ein kurzer Tipp zieht nicht")
	UI.schliesse(p, "Aktionen")
	_maus(m, ort, true)
	_maus_nach(m, ort + Vector2(0, 60))
	await tree.create_timer(Fach.HALTE_ZEIT + 0.15).timeout
	assert_true(p.get_node_or_null("geist") == null, "ein Wischen rollt die Liste und zieht nicht")
	_maus(m, ort + Vector2(0, 60), false)
