extends TestCase

func test_missing_image_returns_placeholder() -> void:
	var a := Bilder.hole("item", "gibt_es_nicht")
	assert_true(a != null)
	assert_true(a == Bilder.hole("ort", "auch_nicht"), "gleiches Ersatzbild")
	assert_true(a == Bilder.ersatz())

func test_unknown_kind_returns_placeholder() -> void:
	assert_true(Bilder.hole("quatsch", "x") == Bilder.ersatz())
	assert_true(Bilder.hole("item", "") == Bilder.ersatz())

func test_hat_is_false_for_missing() -> void:
	assert_false(Bilder.hat("gegner", "gibt_es_nicht"))
	assert_false(Bilder.hat("quatsch", "x"))

func test_existing_place_image_is_loaded() -> void:
	assert_true(Bilder.hat("ort", "arbeitersiedlung"))
	var t := Bilder.hole("ort", "arbeitersiedlung")
	assert_true(t != Bilder.ersatz())
	assert_eq(t.get_width(), 180)
	assert_eq(t.get_height(), 100)
	assert_true(t == Bilder.hole("ort", "arbeitersiedlung"), "zwischengespeichert")

func test_way_image_uses_two_digits() -> void:
	assert_true(Bilder.weg(7) == Bilder.hole("ort", "weg_07"))
	assert_true(Bilder.weg(7) != Bilder.ersatz())
	assert_true(Bilder.weg(99) == Bilder.ersatz())

func test_enemy_variants_cycle_and_fall_back() -> void:
	assert_true(Bilder.varianten("gegner", "hund") >= 1)
	assert_eq(Bilder.varianten("gegner", "gibt_es_nicht"), 0)
	assert_true(Bilder.gegner_bild("hund", 0) == Bilder.hole("gegner", "hund"))
	var n := Bilder.varianten("gegner", "hund")
	assert_true(Bilder.gegner_bild("hund", n) == Bilder.gegner_bild("hund", 0), "nach der letzten Variante wieder die erste")
	assert_true(Bilder.gegner_bild("gibt_es_nicht", 3) == Bilder.ersatz())

func test_logo_font_has_the_letters_of_the_title() -> void:
	var f := UI.titel_schrift()
	assert_true(f != null)
	for z in "SEVEN".to_utf32_buffer().to_int32_array():
		assert_true(f.has_char(z), char(z))

func test_every_perk_has_a_medal() -> void:
	assert_true(Boni.alle_perks().size() >= 35)
	for p in Boni.alle_perks():
		var id := str(p.id)
		assert_true(Bilder.hat("perk", id), "Medaille fehlt: %s" % id)
		assert_eq(_mass("perk", id), Vector2i(32, 32), id)

# --- Vollstaendigkeit: zu allem, was das Spiel kennt, gibt es ein Bild im richtigen Mass ---

func _mass(art: String, id: String) -> Vector2i:
	var t := Bilder.hole(art, id)
	return Vector2i(t.get_width(), t.get_height())

func test_every_place_has_image() -> void:
	for o in db().tabelle("orte"):
		assert_true(Bilder.hat("ort", str(o.id)), str(o.id))
		assert_eq(_mass("ort", str(o.id)), Vector2i(180, 100), str(o.id))
	for id in ["basis", "weg_05", "weg_06", "weg_07"]:
		assert_true(Bilder.hat("ort", id), id)
		assert_eq(_mass("ort", id), Vector2i(180, 100), id)

func test_every_enemy_has_image() -> void:
	for g in db().tabelle("gegner"):
		var id := str(g.id)
		assert_true(Bilder.hat("gegner", id), id)
		var m := _mass("gegner", id)
		assert_true(m.x <= 64 and m.y <= 64 and m.x >= 32 and m.y >= 32, "%s: %s" % [id, m])
	assert_eq(Bilder.varianten("gegner", "bewohner"), 4)
	assert_eq(Bilder.varianten("gegner", "pluenderer"), 2)

func test_every_item_has_image() -> void:
	for i in db().tabelle("items"):
		assert_true(Bilder.hat("item", str(i.id)), str(i.id))
		assert_eq(_mass("item", str(i.id)), Vector2i(32, 32), str(i.id))

func test_every_package_has_figure() -> void:
	for p in db().tabelle("pakete"):
		assert_true(Bilder.hat("figur", str(p.id)), str(p.id))
		assert_eq(_mass("figur", str(p.id)), Vector2i(48, 64), str(p.id))

func test_app_icon_exists() -> void:
	assert_eq(str(ProjectSettings.get_setting("application/config/icon")), "res://icon.png")
	assert_true(ResourceLoader.exists("res://icon.png"))
