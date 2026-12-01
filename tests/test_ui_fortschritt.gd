extends TestCase

const ORDNER := "user://test_ui3"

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

func _k(m: Node, name: String) -> Button:
	return m.find_child(name, true, false) as Button

func _n(m: Node, name: String) -> Node:
	return m.find_child(name, true, false)

func _gespeichert() -> Dictionary:
	return tree.root.get_node("SaveManager").lade(0)

func _mit_level(m: Control, level: int) -> void:
	(m.charakter as Charakter).xp = Erfahrung.fuer_level(level)
	(m.charakter as Charakter).aktualisiere_boni()
	m.zeige("basis")
	await frames(2)

# ---------- Perk-Bildschirm ----------

func test_base_button_shows_free_points() -> void:
	var m := await _main()
	assert_eq(_k(m, "perks").text, "Perks")
	await _mit_level(m, 4)
	assert_eq(_k(m, "perks").text, "Perks (3 frei)")
	assert_eq(pruefe_layout(m, Vector2(720, 1280)), "")

func test_perk_screen_lists_all_and_layout_fits() -> void:
	for groesse in [Vector2(720, 1280), Vector2(720, 1600)]:
		var m := await _main(groesse)
		await _mit_level(m, 3)
		_k(m, "perks").pressed.emit()
		await frames(2)
		assert_eq(m.aktuell_name, "perks")
		var anzahl := 0
		for p in Boni.alle_perks():
			if _k(m, "perk_%s" % p.id) != null:
				anzahl += 1
		assert_eq(anzahl, 35)
		assert_eq((_n(m, "punkte") as Label).text, "Freie Perkpunkte: 2")
		assert_eq(pruefe_layout(m, groesse), "", str(groesse))
		_k(m, "perk_zaeh").pressed.emit()
		await frames(2)
		assert_eq(pruefe_layout(m, groesse), "", "Detail %s" % groesse)
		await cleanup()

func test_perks_show_their_medal_in_list_and_detail() -> void:
	var m := await _main()
	_k(m, "perks").pressed.emit()
	await frames(2)
	var b := _k(m, "perk_zaeh")
	assert_true(b.icon == Bilder.hole("perk", "zaeh"))
	assert_true(b.icon != Bilder.ersatz())
	b.pressed.emit()
	await frames(2)
	var bild := _n(m, "medaille") as TextureRect
	assert_true(bild.texture == Bilder.hole("perk", "zaeh"))
	assert_true(bild.size.y >= 128.0, "Medaille gross genug: %s" % str(bild.size))

func test_buying_a_perk_saves_and_updates_points() -> void:
	var m := await _main()
	await _mit_level(m, 3)
	_k(m, "perks").pressed.emit()
	await frames(2)
	assert_true(_k(m, "perk_zaeh").text.contains("0/2"))
	_k(m, "perk_zaeh").pressed.emit()
	await frames(1)
	assert_true((_n(m, "stufe_1") as Label).text.contains("10 %"))
	assert_true((_n(m, "stufe_2") as Label).text.contains("braucht Stufe 1"))
	_k(m, "freischalten").pressed.emit()
	await frames(2)
	assert_true(_n(m, "PerkDetail") == null)
	assert_eq((m.charakter as Charakter).perk_stufe("zaeh"), 1)
	assert_eq((_n(m, "punkte") as Label).text, "Freie Perkpunkte: 1")
	assert_true(_k(m, "perk_zaeh").text.contains("1/2"))
	assert_eq((_gespeichert().charakter as Charakter).perk_stufe("zaeh"), 1)
	_k(m, "zurueck").pressed.emit()
	await frames(1)
	assert_eq(m.aktuell_name, "basis")

func test_later_perks_are_disabled_with_reason() -> void:
	var m := await _main()
	await _mit_level(m, 3)
	_k(m, "perks").pressed.emit()
	await frames(2)
	assert_true(_k(m, "perk_waffenwart").disabled)
	assert_true(_k(m, "perk_waffenwart").text.contains("kommt mit der Werkbank"))
	assert_true(_k(m, "perk_funkexperte").text.contains("Funkstation"))

func test_no_points_no_purchase() -> void:
	var m := await _main()
	_k(m, "perks").pressed.emit()
	await frames(2)
	_k(m, "perk_zaeh").pressed.emit()
	await frames(1)
	assert_true(_k(m, "freischalten") == null)
	assert_true((_n(m, "grund") as Label).text.contains("Keine Perkpunkte"))
	_k(m, "perk_zu").pressed.emit()
	await frames(1)
	assert_true(_n(m, "PerkDetail") == null)

func test_back_gesture_closes_perk_detail() -> void:
	var m := await _main()
	_k(m, "perks").pressed.emit()
	await frames(2)
	_k(m, "perk_zaeh").pressed.emit()
	await frames(1)
	m.zurueck()
	await frames(1)
	assert_true(_n(m, "PerkDetail") == null)
	assert_eq(m.aktuell_name, "perks")

# ---------- Aufstieg ----------

func _beende_raid(m: Control, xp: int, art := "heim") -> void:
	m.raid = SchrittRegeln.start(m.charakter, 7, 4)
	(m.raid as Raid).xp = xp
	(m.raid as Raid).beendet = art
	m.raid_beenden()
	await frames(2)

func test_result_shows_level_up_details() -> void:
	var m := await _main()
	await _beende_raid(m, Erfahrung.fuer_level(3))
	assert_eq(m.aktuell_name, "ergebnis")
	assert_true(_n(m, "aufstieg") != null)
	var t := (_n(m, "aufstieg_text") as Label).text
	assert_true(t.contains("+2 kg Tragkraft"), t)
	assert_true(t.contains("+4 maximales Leben"), t)
	assert_true(t.contains("+2 Perkpunkte"), t)
	assert_eq(pruefe_layout(m, Vector2(720, 1280)), "")
	_k(m, "zu_perks").pressed.emit()
	await frames(2)
	assert_eq(m.aktuell_name, "perks")

func test_result_without_level_up_has_no_box() -> void:
	var m := await _main()
	await _beende_raid(m, 3)
	assert_true(_n(m, "aufstieg") == null)

func test_death_can_level_up_too() -> void:
	var m := await _main()
	await _beende_raid(m, Erfahrung.fuer_level(2) * 2, "tot")
	assert_eq((m.charakter as Charakter).level(), 2)
	assert_true(_n(m, "aufstieg") != null)

## Review Focus: Die App wird genau beim Ergebnis beendet. Nichts wird doppelt gutgeschrieben.
func test_restart_on_result_screen_does_not_double_credit() -> void:
	var m := await _main()
	await _beende_raid(m, 40)
	var xp := (m.charakter as Charakter).xp
	assert_eq(xp, 40)
	var e := _gespeichert()
	assert_true(e.raid == null)
	assert_eq((e.charakter as Charakter).xp, xp)
	assert_eq((e.charakter as Charakter).perk_punkte(), (m.charakter as Charakter).perk_punkte())
	m.raid_beenden()
	assert_eq((m.charakter as Charakter).xp, xp)

func test_restart_before_result_credits_exactly_once() -> void:
	var m := await _main()
	m.raid = SchrittRegeln.start(m.charakter, 7, 4)
	(m.raid as Raid).xp = 40
	(m.raid as Raid).beendet = "heim"
	m.speichern()
	assert_true(m.lade_slot(0))
	await frames(2)
	assert_eq((m.charakter as Charakter).xp, 40)
	assert_true(_gespeichert().raid == null)

# ---------- Haendler ----------

func _zum_haendler(m: Control, id: String) -> void:
	m.zeige("basis")
	await frames(2)
	_k(m, "handel").pressed.emit()
	await frames(1)
	_k(m, "haendler_%s" % id).pressed.emit()
	await frames(2)

func test_trader_choice_and_layout() -> void:
	for groesse in [Vector2(720, 1280), Vector2(720, 1600)]:
		var m := await _main(groesse)
		_k(m, "handel").pressed.emit()
		await frames(1)
		for id in ["kraemer", "arzt", "waffenmeister"]:
			assert_true(_k(m, "haendler_%s" % id) != null, id)
		assert_eq(pruefe_layout(m, groesse), "", "Auswahl %s" % groesse)
		_k(m, "haendler_arzt").pressed.emit()
		await frames(2)
		assert_eq(m.aktuell_name, "handel")
		assert_eq(pruefe_layout(m, groesse), "", "Handel %s" % groesse)
		await cleanup()

func test_buying_updates_money_stock_and_save() -> void:
	var m := await _main()
	(m.charakter as Charakter).inventar.add("bargeld", 50)
	await _zum_haendler(m, "kraemer")
	assert_eq((_n(m, "geld") as Label).text, "Bargeld: 50")
	assert_true(_k(m, "kauf_0").text.contains("Dosenbohnen"))
	assert_true(_k(m, "kauf_0").text.contains("noch 4"))
	_k(m, "kauf_0").pressed.emit()
	await frames(2)
	assert_eq((_n(m, "geld") as Label).text, "Bargeld: 38")
	assert_true(_k(m, "kauf_0").text.contains("noch 3"))
	assert_true((_n(m, "meldung") as Label).text.contains("Gekauft"))
	var e := _gespeichert()
	assert_eq(Handel.geld(e.charakter), 38)
	assert_eq((e.charakter as Charakter).inventar.count_of("dosenbohnen"), 2)

func test_unaffordable_goods_are_disabled() -> void:
	var m := await _main()
	await _zum_haendler(m, "waffenmeister")
	assert_eq((_n(m, "geld") as Label).text, "Bargeld: 0")
	assert_true(_k(m, "kauf_0").disabled)

func test_selling_asks_first_and_warns_for_found_items() -> void:
	var m := await _main()
	var c: Charakter = m.charakter
	c.inventar.stapel.clear()
	c.inventar.add("schrott", 6, false, 100.0, "fund")
	c.inventar.add("dok_brief", 1)
	await _zum_haendler(m, "kraemer")
	assert_true(_k(m, "verkauf_0").text.contains("Raidfund"))
	assert_true(_k(m, "verkauf_1") == null, "Dokumente nimmt er nicht")
	_k(m, "verkauf_0").pressed.emit()
	await frames(1)
	assert_true(_n(m, "warnung") != null)
	assert_eq(c.inventar.count_of("schrott"), 6, "noch nichts verkauft")
	_k(m, "verkauf_alle").pressed.emit()
	await frames(2)
	assert_eq(c.inventar.count_of("schrott"), 0)
	assert_eq(Handel.geld(c), 8)
	assert_true((_n(m, "meldung") as Label).text.contains("Verkauft"))
	assert_eq(Handel.geld(_gespeichert().charakter), 8)
	assert_true(_n(m, "kopf_nichts") != null)

func test_back_from_trader_returns_to_base() -> void:
	var m := await _main()
	await _zum_haendler(m, "arzt")
	_k(m, "zurueck").pressed.emit()
	await frames(1)
	assert_eq(m.aktuell_name, "basis")

func test_level_up_box_names_new_trader_goods() -> void:
	var m := await _main()
	await _beende_raid(m, Erfahrung.fuer_level(2))
	assert_true((_n(m, "aufstieg_text") as Label).text.contains("Neu bei den Händlern"))


# --- Haendler als Karten-Raster ---

func test_offer_cards_stand_in_two_columns() -> void:
	var m := await _main()
	m.zeige("handel", {"haendler": "kraemer"})
	await frames(2)
	var a := _k(m, "kauf_0")
	var b := _k(m, "kauf_1")
	assert_true(a.get_parent() is GridContainer and a.get_parent().name == "raster_angebot")
	assert_almost_eq(a.global_position.y, b.global_position.y, 0.5)
	assert_true(b.global_position.x > a.global_position.x + 200.0)
	assert_eq(a.mouse_filter, Control.MOUSE_FILTER_PASS)
	assert_eq(pruefe_layout(m, Vector2(720, 1280)), "")

func test_offer_card_shows_item_image_when_there_is_one() -> void:
	var m := await _main()
	m.zeige("handel", {"haendler": "kraemer"})
	await frames(2)
	var angebot := Handel.angebot(m.charakter, "kraemer")
	for i in angebot.size():
		var id := str(angebot[i].id)
		assert_eq(_k(m, "kauf_%d" % i).icon != null, Bilder.hat("item", id), id)

# --- Rueckmeldung 0.3.0: lange Namen brachen mitten im Wort um ---

func _laengstes_wort(b: Button) -> float:
	var f := b.get_theme_font("font")
	var g := b.get_theme_font_size("font_size")
	var breit := 0.0
	for wort in b.text.replace("\n", " ").split(" ", false):
		breit = maxf(breit, f.get_string_size(wort, HORIZONTAL_ALIGNMENT_LEFT, -1, g).x)
	return breit

func test_font_shrinks_until_longest_word_fits() -> void:
	var f := UI.schrift()
	var breit := f.get_string_size("Kleinkaliberpatronen", HORIZONTAL_ALIGNMENT_LEFT, -1, UI.SCHRIFT).x
	assert_eq(UI.schrift_fuer("Kleinkaliberpatronen ×15", breit - 1.0, UI.SCHRIFT), UI.SCHRIFT_KLEIN)
	assert_eq(UI.schrift_fuer("Verband ×2", 208.0, UI.SCHRIFT), UI.SCHRIFT, "kurze Namen bleiben gross")
	assert_eq(UI.schrift_fuer("Donaudampfschifffahrtsgesellschaftskapitaen", 60.0, UI.SCHRIFT), UI.SCHRIFT_KLEIN, "nie kleiner als lesbar")
	assert_eq(UI.schrift_fuer("Donaudampfschifffahrtsgesellschaftskapitaen", 60.0, UI.SCHRIFT, UI.SCHRIFT_WINZIG), UI.SCHRIFT_WINZIG)
	assert_eq(UI.schrift_fuer("Ja", 500.0, UI.SCHRIFT_KLEIN), UI.SCHRIFT_KLEIN, "nie groesser als verlangt")

func test_no_trade_card_breaks_inside_a_word() -> void:
	var m := await _main()
	m.charakter.xp = Erfahrung.fuer_level(30)
	for h in ["kraemer", "arzt", "waffenmeister"]:
		m.zeige("handel", {"haendler": h})
		await frames(2)
		var n := Handel.angebot(m.charakter, h).size()
		assert_true(n > 0, h)
		for i in n:
			var b := _k(m, "kauf_%d" % i)
			assert_false(b.text.begins_with("+"), "%s: kein einzelnes Plus vor dem Namen" % b.text)
			var platz := b.size.x - 28.0 - 80.0 - 8.0
			assert_true(_laengstes_wort(b) <= platz, "%s passt nicht in %d" % [b.text.split("\n")[0], int(platz)])

func test_trader_screen_shows_the_trader() -> void:
	var m := await _main()
	for h in ["kraemer", "arzt", "waffenmeister"]:
		assert_true(Bilder.hat("haendler", h), h)
		m.zeige("handel", {"haendler": h})
		await frames(2)
		var bild := _n(m, "haendler_bild") as TextureRect
		assert_eq(bild.texture, Bilder.hole("haendler", h), h)
		assert_eq(pruefe_layout(m, Vector2(720, 1280)), "", h)
