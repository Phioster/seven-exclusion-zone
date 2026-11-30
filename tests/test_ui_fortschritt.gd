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
