extends TestCase
## Nichts ragt aus dem Bildschirm, auf dem kleinen, einem hohen und einem breiten Format.

const ORDNER := "user://test_layout"
const FORMATE := [Vector2(720, 1280), Vector2(720, 1600)]

func _main(groesse: Vector2, paket := "soldat") -> Control:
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

func _pruefe(m: Control, groesse: Vector2, was: String) -> void:
	await frames(2)
	assert_eq(pruefe_layout(m, groesse), "", "%s %s" % [was, groesse])
	var b := m.find_child("Buehne", true, false) as Control
	if b != null and b.is_visible_in_tree():
		assert_true(b.get_global_rect().end.x <= groesse.x + 0.5 and b.get_global_rect().position.x >= -0.5, "%s Buehne %s" % [was, groesse])

func test_nothing_leaves_screen() -> void:
	for groesse in FORMATE:
		var m := await _main(groesse)
		await _pruefe(m, groesse, "Basis")
		_k(m, "aufbruch").pressed.emit()
		await _pruefe(m, groesse, "Sektionen")
		_k(m, "sektionen_zu").pressed.emit()
		_k(m, "lager").pressed.emit()
		await _pruefe(m, groesse, "Lager")
		_k(m, "schliessen").pressed.emit()
		m.zeige("perks")
		await _pruefe(m, groesse, "Perks")
		m.zeige("handel", {"haendler": "waffenmeister"})
		await _pruefe(m, groesse, "Haendler")
		m.raid = SchrittRegeln.start(m.charakter, 7, 4)
		m.zeige("raid")
		await _pruefe(m, groesse, "Raid")
		_k(m, "rucksack").pressed.emit()
		await _pruefe(m, groesse, "Rucksack")
		_k(m, "schliessen").pressed.emit()
		await frames(1)
		var b: Array[ItemStack] = [ItemStack.make("armbanduhr"), ItemStack.make("verband", 2)]
		m.raid.offen = EreignisRegeln.beute_fenster("Test", "Ein laengerer Text, der ueber dem Gefundenen steht.", b)
		m.aktuell.aktualisiere()
		await _pruefe(m, groesse, "Beute")
		_k(m, "schliessen").pressed.emit()
		await frames(1)
		Kampf.beginne(m.raid, m.charakter, ["pluenderer_bewaffnet", "hund", "bandit"])
		m.aktuell.aktualisiere()
		await _pruefe(m, groesse, "Kampf")
		_k(m, "k_item").pressed.emit()
		await _pruefe(m, groesse, "Kampf-Item")
		m.zur_auswahl()
		await _pruefe(m, groesse, "Auswahl")
		m.zeige("erstellen", {"slot": 1})
		await _pruefe(m, groesse, "Erstellen")
		await cleanup()

func test_wide_device_centres_stage() -> void:
	var m := await _main(Vector2(900, 1280))
	m.raid = SchrittRegeln.start(m.charakter, 7, 4)
	m.zeige("raid")
	await frames(2)
	var b := m.find_child("Buehne", true, false) as Buehne
	var h := b.get_node("hintergrund") as TextureRect
	assert_almost_eq(b.get_global_rect().size.x, 900.0, 0.5)
	assert_almost_eq(h.global_position.x, 90.0, 0.5)
	assert_almost_eq(h.size.x, 720.0, 0.5)
	assert_eq(pruefe_layout(m, Vector2(900, 1280)), "")

func test_enemy_sprites_stay_inside_stage() -> void:
	var m := await _main(Vector2(720, 1280))
	m.raid = SchrittRegeln.start(m.charakter, 7, 4)
	m.zeige("raid")
	Kampf.beginne(m.raid, m.charakter, ["hund", "hund", "hund"])
	m.aktuell.aktualisiere()
	await frames(2)
	var b := m.find_child("Buehne", true, false) as Buehne
	for i in 3:
		var g := b.get_node("gegner_%d" % i) as Control
		assert_true(g.visible)
		assert_true(g.get_global_rect().position.x >= 0.0 and g.get_global_rect().end.x <= 720.5, "Gegner %d: %s" % [i, g.get_global_rect()])

func test_three_enemies_are_smaller_and_do_not_cover_the_figure() -> void:
	var m := await _main(Vector2(720, 1280))
	m.raid = SchrittRegeln.start(m.charakter, 7, 4)
	m.zeige("raid")
	Kampf.beginne(m.raid, m.charakter, ["bandit", "pluenderer_bewaffnet"])
	m.aktuell.aktualisiere()
	await frames(2)
	var b := m.find_child("Buehne", true, false) as Buehne
	var zu_zweit := (b.get_node("gegner_0") as Control).size.x
	Kampf.beginne(m.raid, m.charakter, ["bandit", "pluenderer_bewaffnet", "einzelgaenger"])
	m.aktuell.aktualisiere()
	await frames(2)
	assert_true((b.get_node("gegner_0") as Control).size.x < zu_zweit)
	var figur := (b.get_node("figur") as Control).get_global_rect()
	for i in 3:
		var g := (b.get_node("gegner_%d" % i) as Control).get_global_rect()
		assert_false(g.intersects(figur), "Gegner %d verdeckt die Figur" % i)
		assert_true(g.position.x >= 0.0 and g.end.x <= 720.5)
