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

func test_heading_font_has_german_letters() -> void:
	var f := UI.titel_schrift()
	assert_true(f != null)
	for z in "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyzÄÖÜäöüß0123456789·–".to_utf32_buffer().to_int32_array():
		assert_true(f.has_char(z), char(z))
