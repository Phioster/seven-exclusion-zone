extends TestCase

const ORDNER := "user://test_ui"

func _main(groesse := Vector2(720, 1280)) -> Control:
	var sm := tree.root.get_node("SaveManager")
	sm.ordner = ORDNER
	var host := Control.new()
	host.size = groesse
	spawn(host)
	var m: Control = load("res://scenes/main.tscn").instantiate()
	host.add_child(m)
	await frames(2)
	return m

func _leeren() -> void:
	if DirAccess.dir_exists_absolute(ORDNER):
		for f in DirAccess.get_files_at(ORDNER):
			DirAccess.remove_absolute(ORDNER + "/" + f)

func _k(m: Node, name: String) -> Button:
	return m.find_child(name, true, false) as Button

func test_start_shows_three_free_slots() -> void:
	_leeren()
	var m := await _main()
	assert_eq(m.aktuell_name, "auswahl")
	for i in 3:
		assert_true(_k(m, "slot_%d" % i) != null)
		assert_true(_k(m, "slot_%d" % i).text.contains("Neuer Charakter"))
	assert_true(_k(m, "loeschen_0") == null)

func test_layout_fits_common_screens() -> void:
	_leeren()
	for groesse in [Vector2(720, 1280), Vector2(720, 1600), Vector2(720, 1680)]:
		var m := await _main(groesse)
		assert_eq(pruefe_layout(m, groesse), "", "Auswahl %s" % groesse)
		_k(m, "slot_1").pressed.emit()
		await frames(2)
		assert_eq(m.aktuell_name, "erstellen")
		assert_eq(pruefe_layout(m, groesse), "", "Erstellen %s" % groesse)
		await cleanup()

func test_create_character_saves_and_goes_to_base() -> void:
	_leeren()
	var m := await _main()
	_k(m, "slot_1").pressed.emit()
	await frames(1)
	(m.find_child("name_feld", true, false) as LineEdit).text = "  Erna  "
	_k(m, "paket_soldat").pressed.emit()
	assert_true(str(m.aktuell.detail_text()).contains("Sperrring"))
	(m.find_child("hart", true, false) as CheckButton).button_pressed = true
	_k(m, "anlegen").pressed.emit()
	await frames(1)
	assert_eq(m.aktuell_name, "basis")
	assert_eq(m.slot, 1)
	assert_eq((m.charakter as Charakter).name, "Erna")
	assert_eq((m.charakter as Charakter).paket, "soldat")
	assert_true((m.charakter as Charakter).hart)
	var s: Dictionary = tree.root.get_node("SaveManager").slots()[1]
	assert_eq(s.status, "ok")
	assert_eq(s.name, "Erna")

func test_all_eight_packages_selectable_with_description() -> void:
	_leeren()
	var m := await _main()
	_k(m, "slot_0").pressed.emit()
	await frames(1)
	for p in db().tabelle("pakete"):
		_k(m, "paket_%s" % p.id).pressed.emit()
		var t := str(m.aktuell.detail_text())
		assert_true(t.contains(str(p.geschichte)), p.id)
		assert_true(t.contains("Ausrüstung"), p.id)
		assert_true(t.contains(str(p.vorteil_text)), p.id)
		assert_true(t.contains(str(p.nachteil_text)), p.id)
		assert_true(_k(m, "paket_%s" % p.id).button_pressed, p.id)
	_k(m, "paket_mechaniker").pressed.emit()
	assert_true(str(m.aktuell.detail_text()).contains("späteren Version"))
	_k(m, "paket_streuner").pressed.emit()
	assert_false(str(m.aktuell.detail_text()).contains("späteren Version"))
	_k(m, "paket_schmuggler").pressed.emit()
	assert_false(str(m.aktuell.detail_text()).contains("späteren Version"), "Händler gibt es jetzt")

## Auf einem 20:9-Handy (abzueglich Kamera-Aussparung) passt jede Paket-Beschreibung ohne Rollen.
func test_package_description_fits_without_scrolling() -> void:
	_leeren()
	var m := await _main(Vector2(720, 1500))
	_k(m, "slot_0").pressed.emit()
	await frames(2)
	var roll := m.find_child("detail_rollen", true, false) as ScrollContainer
	assert_true(roll != null)
	for p in db().tabelle("pakete"):
		_k(m, "paket_%s" % p.id).pressed.emit()
		await frames(2)
		var inhalt := roll.get_child(0) as Control
		assert_true(inhalt.size.y <= roll.size.y + 0.5, "%s: Inhalt %s > Platz %s" % [p.id, inhalt.size.y, roll.size.y])
	assert_eq(pruefe_layout(m, Vector2(720, 1500)), "")

func test_back_from_create() -> void:
	_leeren()
	var m := await _main()
	_k(m, "slot_0").pressed.emit()
	await frames(1)
	_k(m, "zurueck").pressed.emit()
	await frames(1)
	assert_eq(m.aktuell_name, "auswahl")

func test_existing_slot_shows_info_and_delete_asks() -> void:
	_leeren()
	var sm := tree.root.get_node("SaveManager")
	sm.ordner = ORDNER
	sm.speichere(0, Charakter.neu("Karl", "jaeger", false), null)
	var m := await _main()
	assert_true(_k(m, "slot_0").text.contains("Karl"))
	assert_true(_k(m, "slot_0").text.contains("Level 1"))
	_k(m, "loeschen_0").pressed.emit()
	await frames(1)
	assert_eq(sm.slots()[0].status, "ok", "erst nach Rueckfrage")
	assert_true(m.find_child("Frage", true, false) != null)
	_k(m, "nein").pressed.emit()
	await frames(1)
	assert_eq(sm.slots()[0].status, "ok")
	_k(m, "loeschen_0").pressed.emit()
	await frames(1)
	_k(m, "ja").pressed.emit()
	await frames(2)
	assert_eq(sm.slots()[0].status, "frei")
	assert_true(_k(m, "slot_0").text.contains("Neuer Charakter"))

func test_load_slot_goes_to_base_or_running_raid() -> void:
	_leeren()
	var sm := tree.root.get_node("SaveManager")
	sm.ordner = ORDNER
	var c := Charakter.neu("Karl", "jaeger", false)
	sm.speichere(0, c, null)
	var c2 := Charakter.neu("Rita", "streuner", false)
	sm.speichere(1, c2, SchrittRegeln.start(c2, 7, 5))
	var m := await _main()
	_k(m, "slot_0").pressed.emit()
	await frames(1)
	assert_eq(m.aktuell_name, "basis")
	m.zur_auswahl()
	await frames(1)
	assert_true(_k(m, "slot_1").text.contains("im Raid"))
	_k(m, "slot_1").pressed.emit()
	await frames(1)
	assert_eq(m.aktuell_name, "raid")
	assert_true(m.raid != null)

func test_finished_raid_in_save_is_resolved_once_on_load() -> void:
	_leeren()
	var sm := tree.root.get_node("SaveManager")
	sm.ordner = ORDNER
	var c := Charakter.neu("Rita", "streuner", false)
	var r := SchrittRegeln.start(c, 7, 5)
	r.xp = 40
	r.beendet = "tot"
	sm.speichere(2, c, r)
	var m := await _main()
	_k(m, "slot_2").pressed.emit()
	await frames(1)
	assert_eq(m.aktuell_name, "ergebnis")
	assert_eq((m.charakter as Charakter).xp, 20)
	assert_true(m.raid == null)
	var e: Dictionary = sm.lade(2)
	assert_true(e.raid == null, "Ergebnis und 'kein Raid' in einem Speichervorgang")
	assert_eq((e.charakter as Charakter).xp, 20)

func test_damaged_slot_needs_confirmation() -> void:
	_leeren()
	var sm := tree.root.get_node("SaveManager")
	sm.ordner = ORDNER
	DirAccess.make_dir_recursive_absolute(ORDNER)
	var f := FileAccess.open(ORDNER + "/slot_0.json", FileAccess.WRITE)
	f.store_string("kaputt")
	f.close()
	var m := await _main()
	assert_true(_k(m, "slot_0").text.contains("beschädigt"))
	_k(m, "slot_0").pressed.emit()
	await frames(1)
	assert_eq(m.aktuell_name, "auswahl")
	_k(m, "ja").pressed.emit()
	await frames(2)
	assert_true(_k(m, "slot_0").text.contains("Neuer Charakter"))

func test_pause_notification_saves() -> void:
	_leeren()
	var sm := tree.root.get_node("SaveManager")
	var m := await _main()
	m.neuer_charakter(0, "Karl", "streuner", false)
	(m.charakter as Charakter).xp = 123
	m.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	assert_eq((sm.lade(0).charakter as Charakter).xp, 123)

# --- Erstellung mit Figur und Tasche ---

func _erstellen(groesse := Vector2(720, 1280)) -> Control:
	_leeren()
	var m := await _main(groesse)
	_k(m, "slot_0").pressed.emit()
	await frames(2)
	return m

func test_eight_packages_in_two_rows() -> void:
	var m := await _erstellen()
	var reihen := {}
	for p in db().tabelle("pakete"):
		var b := _k(m, "paket_%s" % p.id)
		reihen[int(round(b.global_position.y))] = int(reihen.get(int(round(b.global_position.y)), 0)) + 1
		assert_true(b.icon != null, p.id)
	assert_eq(reihen.size(), 2)
	for y in reihen:
		assert_eq(reihen[y], 4)

func test_selected_package_shows_figure_and_bag() -> void:
	var m := await _erstellen()
	_k(m, "paket_soldat").pressed.emit()
	await frames(1)
	var figur := m.find_child("figur", true, false) as TextureRect
	assert_true(figur != null and figur.texture != null)
	assert_almost_eq(figur.size.x, 192.0, 0.5)
	assert_true(m.find_child("tasche", true, false) is Raster)

func test_bag_lists_everything_the_package_brings() -> void:
	var m := await _erstellen()
	for p in db().tabelle("pakete"):
		_k(m, "paket_%s" % p.id).pressed.emit()
		await frames(1)
		var soll := {}
		for id in (p.get("ausruestung", {}) as Dictionary).values():
			soll[str(id)] = 1
		for id in (p.get("mods", {}) as Dictionary).values():
			soll[str(id)] = 1
		for e in p.get("items", []):
			soll[str(e[0])] = int(e[1])
		var ist := {}
		for f in (m.find_child("tasche", true, false) as Raster).get_children():
			if not (f as Fach).leer():
				ist[(f as Fach).stapel.id] = (f as Fach).stapel.n
		assert_eq(ist, soll, str(p.id))

func test_creation_fits_720x1280_without_scrolling() -> void:
	var m := await _erstellen()
	var roll := m.find_child("detail_rollen", true, false) as ScrollContainer
	for p in db().tabelle("pakete"):
		_k(m, "paket_%s" % p.id).pressed.emit()
		await frames(2)
		var inhalt := roll.get_child(0) as Control
		assert_true(inhalt.size.y <= roll.size.y + 0.5, "%s: Inhalt %s > Platz %s" % [p.id, inhalt.size.y, roll.size.y])
	assert_eq(pruefe_layout(m, Vector2(720, 1280)), "")

# --- Bilder auf Auswahl und Basis, gemeinsames Aussehen ---

func test_start_screen_shows_stage_without_figure() -> void:
	_leeren()
	var m := await _main()
	var b := m.find_child("Buehne", true, false) as Buehne
	assert_true(b != null)
	assert_true((b.get_node("hintergrund") as TextureRect).texture != Bilder.ersatz())
	assert_false((b.get_node("figur") as CanvasItem).visible)
	assert_eq(pruefe_layout(m, Vector2(720, 1280)), "")

func test_slot_shows_package_figure() -> void:
	_leeren()
	var m := await _main()
	assert_true(_k(m, "slot_0").icon == null, "leerer Platz ohne Figur")
	m.neuer_charakter(0, "Erna", "soldat", false)
	await frames(1)
	m.zur_auswahl()
	await frames(2)
	assert_true(_k(m, "slot_0").icon != null)
	assert_true(_k(m, "slot_1").icon == null)

func test_base_shows_cellar_image_and_figure() -> void:
	_leeren()
	var m := await _main()
	m.neuer_charakter(0, "Erna", "streuner", false)
	await frames(2)
	var b := m.find_child("Buehne", true, false) as Buehne
	assert_true((b.get_node("hintergrund") as TextureRect).texture == Bilder.hole("ort", "basis"))
	assert_true((b.get_node("figur") as CanvasItem).visible)
	assert_true((m.find_child("kopf", true, false) as Label).text.contains("Erna"))
	assert_eq(pruefe_layout(m, Vector2(720, 1280)), "")

func test_section_list_shows_way_images() -> void:
	_leeren()
	var m := await _main()
	m.neuer_charakter(0, "Erna", "streuner", false)
	await frames(2)
	_k(m, "aufbruch").pressed.emit()
	await frames(1)
	assert_true(_k(m, "sektion_7").icon == Bilder.weg(7))
	assert_true(_k(m, "sektion_4").icon == null, "noch kein Bild fuer Dornwald")

func test_theme_colours_come_from_palette() -> void:
	var palette := ["0e1110", "171c1a", "222a26", "2e3833", "3c4841", "4d5a50", "606d60", "788374", "929a88", "aeb3a2"]
	for f in [UI.HINTERGRUND, UI.FLAECHE, UI.FLAECHE_HELL, UI.KANTE]:
		assert_true(palette.has(f.to_html(false)), f.to_html(false))

func test_pressed_button_looks_different() -> void:
	var t := UI.thema()
	var normal := t.get_stylebox("normal", "Button") as StyleBoxFlat
	var gedrueckt := t.get_stylebox("pressed", "Button") as StyleBoxFlat
	assert_true(normal.bg_color != gedrueckt.bg_color)
	assert_true(normal.border_color != gedrueckt.border_color)
