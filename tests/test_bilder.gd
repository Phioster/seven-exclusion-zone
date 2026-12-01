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
