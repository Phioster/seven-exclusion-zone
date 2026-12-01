extends TestCase

func _raster(stapel: Array, plaetze: int, spalten := 5, kante := 128) -> Raster:
	var host := Control.new()
	host.size = Vector2(720, 1280)
	spawn(host)
	var g := Raster.new(spalten, kante)
	host.add_child(g)
	g.zeige(stapel, plaetze)
	await frames(2)
	return g

func _fach(g: Raster, i: int) -> Fach:
	return g.get_node("fach_%d" % i) as Fach

func test_grid_has_one_slot_per_place() -> void:
	var g := await _raster([ItemStack.make("verband", 2)], 8)
	assert_eq(g.get_child_count(), 8)
	assert_false(_fach(g, 0).leer())
	assert_true(_fach(g, 1).leer())
	assert_true(_fach(g, 7).leer())

func test_grid_grows_beyond_places() -> void:
	var stapel := []
	for i in 33:
		stapel.append(ItemStack.make("verband"))
	var g := await _raster(stapel, 30)
	assert_eq(g.get_child_count(), 33)
	assert_false(_fach(g, 32).leer())

func test_grid_shrinks_again() -> void:
	var g := await _raster([ItemStack.make("verband"), ItemStack.make("verband")], 12)
	g.zeige([ItemStack.make("verband")], 8)
	await frames(1)
	assert_eq(g.get_child_count(), 8)
	assert_true(_fach(g, 1).leer())

func test_slot_shows_count_only_above_one() -> void:
	var g := await _raster([ItemStack.make("verband", 3), ItemStack.make("verband", 1)], 8)
	var m0 := _fach(g, 0).get_node("menge") as Label
	assert_true(m0.visible)
	assert_eq(m0.text, "3")
	assert_false((_fach(g, 1).get_node("menge") as Label).visible)

func test_slot_marks_raid_find_but_not_meds() -> void:
	var fund := ItemStack.make("werkzeugkasten").als_fund()
	var med := ItemStack.make("verband").als_fund()
	var g := await _raster([fund, med, ItemStack.make("werkzeugkasten")], 8)
	assert_true((_fach(g, 0).get_node("fund") as CanvasItem).visible)
	assert_false((_fach(g, 1).get_node("fund") as CanvasItem).visible)
	assert_false((_fach(g, 2).get_node("fund") as CanvasItem).visible)

func test_condition_bar_only_for_weapons_and_armour() -> void:
	var waffe := ItemStack.make("pistole_9mm", 1, true, 40.0)
	var g := await _raster([waffe, ItemStack.make("verband")], 8)
	var z := _fach(g, 0).get_node("zustand") as ProgressBar
	assert_true(z.visible)
	assert_almost_eq(z.value, 40.0)
	assert_false((_fach(g, 1).get_node("zustand") as CanvasItem).visible)

func test_slot_without_image_shows_name() -> void:
	var g := await _raster([ItemStack.make("werkzeugkasten")], 8)
	var n := _fach(g, 0).get_node("kurz") as Label
	assert_eq(n.visible, not Bilder.hat("item", "werkzeugkasten"))
	assert_eq(n.text, str(Daten.item("werkzeugkasten").name))

func test_only_filled_slots_emit() -> void:
	var g := await _raster([ItemStack.make("verband")], 8)
	var treffer := []
	g.gewaehlt.connect(func(i: int) -> void: treffer.append(i))
	_fach(g, 3).pressed.emit()
	_fach(g, 0).pressed.emit()
	assert_eq(treffer, [0])

func test_five_columns_fit_672() -> void:
	var g := await _raster([], 28)
	assert_eq(g.columns, 5)
	assert_true(g.get_combined_minimum_size().x <= 672.0, str(g.get_combined_minimum_size()))
	assert_almost_eq(_fach(g, 0).size.x, 128.0, 0.5)
	assert_almost_eq(_fach(g, 0).size.y, 128.0, 0.5)

func test_seven_small_columns_fit_672() -> void:
	var g := await _raster([], 14, 7, 88)
	assert_true(g.get_combined_minimum_size().x <= 672.0, str(g.get_combined_minimum_size()))

func test_selection_marks_one_slot() -> void:
	var g := await _raster([ItemStack.make("verband"), ItemStack.make("verband")], 8)
	g.markiere(1)
	assert_true((_fach(g, 1).get_node("wahl") as CanvasItem).visible)
	assert_false((_fach(g, 0).get_node("wahl") as CanvasItem).visible)
	g.markiere(-1)
	assert_false((_fach(g, 1).get_node("wahl") as CanvasItem).visible)

# --- Oberflaeche: Faecher sind Mulden ---

func _stil_bild(f: Fach) -> String:
	var s := f.get_theme_stylebox("normal") as StyleBoxTexture
	return s.texture.resource_path.get_file() if s != null and s.texture != null else ""

func test_slot_is_a_hollow() -> void:
	var voll := Fach.new(124)
	spawn(voll)
	voll.zeige(ItemStack.make("verband", 2))
	assert_eq(_stil_bild(voll), "fach.png")
	var leer := Fach.new(124)
	spawn(leer)
	leer.zeige(null)
	assert_eq(_stil_bild(leer), "fach_leer.png")

func test_coloured_slot_border_only_when_filled() -> void:
	var f := Fach.new(124)
	spawn(f)
	f.setze_rand(UI.ROT)
	f.zeige(null)
	assert_false((f.get_node("rand") as Panel).visible)
	f.zeige(ItemStack.make("verband", 1))
	assert_true((f.get_node("rand") as Panel).visible)
