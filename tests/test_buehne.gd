extends TestCase

func _neu(seed := 1) -> Array:
	var c := Charakter.neu("T", "streuner", false)
	var r := SchrittRegeln.start(c, 7, seed)
	return [r, c]

# --- Was die Buehne zeigt (reine Rechnung) ---

func test_light_night_matches_rule_for_every_minute() -> void:
	for m in range(0, 1440, 7):
		assert_eq(BuehneZustand.licht(m) == "nacht", SchrittRegeln.ist_nacht(m), "Minute %d" % m)

func test_light_morning_and_dusk_bounds() -> void:
	assert_eq(BuehneZustand.licht(5 * 60 + 59), "nacht")
	assert_eq(BuehneZustand.licht(6 * 60), "morgen")
	assert_eq(BuehneZustand.licht(7 * 60 + 59), "morgen")
	assert_eq(BuehneZustand.licht(8 * 60), "tag")
	assert_eq(BuehneZustand.licht(18 * 60 + 59), "tag")
	assert_eq(BuehneZustand.licht(19 * 60), "daemmerung")
	assert_eq(BuehneZustand.licht(20 * 60 + 59), "daemmerung")
	assert_eq(BuehneZustand.licht(21 * 60), "nacht")
	assert_eq(BuehneZustand.licht(1440 + 12 * 60), "tag", "zweiter Tag")

func test_stage_uses_way_image_without_place() -> void:
	var a := _neu()
	var z := BuehneZustand.aus(a[0], a[1])
	assert_eq(z.ort, "weg_07")
	assert_eq(z.ort_name, "")
	assert_eq(z.sektion, "Kaiserfeld")
	assert_eq(z.tiefe, 0)
	assert_eq(z.licht, "tag")
	assert_eq((z.gegner as Array).size(), 0)

func test_stage_uses_place_when_set() -> void:
	var a := _neu()
	EreignisRegeln.ort(a[0], a[1], "zechenhof")
	var z := BuehneZustand.aus(a[0], a[1])
	assert_eq(z.ort, "zechenhof")
	assert_eq(z.ort_name, "Alter Zechenhof")

func test_stage_lists_only_living_enemies_with_their_index() -> void:
	var a := _neu()
	var r: Raid = a[0]
	Kampf.beginne(r, a[1], ["hund", "pluenderer", "hund"])
	r.kampf.gegner[0].leben = 0.0
	var z := BuehneZustand.aus(r, a[1])
	var g: Array = z.gegner
	assert_eq(g.size(), 2)
	assert_eq(g[0].index, 1)
	assert_eq(g[0].id, "pluenderer")
	assert_eq(g[1].index, 2)
	assert_true(float(g[1].leben) > 0.0 and float(g[1].max) >= float(g[1].leben))

func test_radiation_flag_follows_sickness_threshold() -> void:
	var a := _neu()
	var c: Charakter = a[1]
	assert_eq(BuehneZustand.STRAHLUNG_AB, Werte.STRAHLENKRANK_AB)
	c.werte.strahlung = Werte.STRAHLENKRANK_AB - 0.5
	assert_false(BuehneZustand.aus(a[0], c).strahlung)
	c.werte.strahlung = Werte.STRAHLENKRANK_AB
	assert_true(BuehneZustand.aus(a[0], c).strahlung)

func test_all_four_weather_kinds_pass_through() -> void:
	var a := _neu()
	for w in ["klar", "regen", "nebel", "kaelte"]:
		(a[0] as Raid).wetter = w
		assert_eq(BuehneZustand.aus(a[0], a[1]).wetter, w)
	(a[0] as Raid).wetter = "quatsch"
	assert_eq(BuehneZustand.aus(a[0], a[1]).wetter, "klar")

func test_stage_for_base() -> void:
	var z := BuehneZustand.basis()
	assert_eq(z.ort, "basis")
	assert_eq(z.wetter, "klar")
	assert_eq((z.gegner as Array).size(), 0)

# --- Die Buehne selbst ---

func _buehne() -> Buehne:
	var host := Control.new()
	host.size = Vector2(720, 1280)
	spawn(host)
	var b := Buehne.new()
	host.add_child(b)
	b.size = Vector2(720, 400)
	await frames(1)
	return b

func _sichtbar(b: Buehne, name: String) -> bool:
	return (b.get_node(name) as CanvasItem).visible

func test_stage_shows_place_texture() -> void:
	var a := _neu()
	var b := await _buehne()
	b.zeige(BuehneZustand.aus(a[0], a[1]), true)
	assert_true((b.get_node("hintergrund") as TextureRect).texture == Bilder.hole("ort", "weg_07"))
	EreignisRegeln.ort(a[0], a[1], "zechenhof")
	b.zeige(BuehneZustand.aus(a[0], a[1]), true)
	assert_true((b.get_node("hintergrund") as TextureRect).texture == Bilder.hole("ort", "zechenhof"))
	assert_eq((b.find_child("kopfzeile", true, false) as Label).text, "Alter Zechenhof")
	assert_true(_sichtbar(b, "figur"))
	assert_almost_eq(b.custom_minimum_size.y, Buehne.HOEHE + Buehne.SCHILD_UEBERHANG)

func test_stage_hides_dead_and_absent_enemies() -> void:
	var a := _neu()
	var r: Raid = a[0]
	var b := await _buehne()
	b.zeige(BuehneZustand.aus(r, a[1]), true)
	for i in 3:
		assert_false(_sichtbar(b, "gegner_%d" % i))
	Kampf.beginne(r, a[1], ["hund", "pluenderer", "hund"])
	r.kampf.gegner[0].leben = 0.0
	r.kampf.gegner[1].leben = float(r.kampf.gegner[1].max) / 2.0
	b.zeige(BuehneZustand.aus(r, a[1]), true)
	assert_true(_sichtbar(b, "gegner_0"))
	assert_true(_sichtbar(b, "gegner_1"))
	assert_false(_sichtbar(b, "gegner_2"))
	var balken := b.get_node("gegner_0/leben") as ProgressBar
	assert_almost_eq(balken.value / balken.max_value, 0.5, 0.01)

func test_tapping_enemy_reports_its_fight_index() -> void:
	var a := _neu()
	var r: Raid = a[0]
	var b := await _buehne()
	Kampf.beginne(r, a[1], ["hund", "pluenderer"])
	r.kampf.gegner[0].leben = 0.0
	b.zeige(BuehneZustand.aus(r, a[1]), true)
	var getippt := [-9]
	b.gegner_getippt.connect(func(i: int) -> void: getippt[0] = i)
	(b.get_node("gegner_0") as Button).pressed.emit()
	assert_eq(getippt[0], 1, "der zweite Gegner des Kampfs steht vorn")

func test_weather_layers_follow_state() -> void:
	var a := _neu()
	var b := await _buehne()
	for w in ["klar", "regen", "nebel", "kaelte"]:
		(a[0] as Raid).wetter = w
		b.zeige(BuehneZustand.aus(a[0], a[1]), true)
		assert_eq(_sichtbar(b, "regen"), w == "regen", w)
		assert_eq(_sichtbar(b, "nebel"), w == "nebel", w)
		assert_eq(_sichtbar(b, "kaelte"), w == "kaelte", w)
		assert_false(_sichtbar(b, "rauschen"), w)

func test_radiation_layer_follows_state() -> void:
	var a := _neu()
	var b := await _buehne()
	(a[1] as Charakter).werte.strahlung = 70.0
	b.zeige(BuehneZustand.aus(a[0], a[1]), true)
	assert_true(_sichtbar(b, "rauschen"))

func test_light_layer_colour_differs_per_stage() -> void:
	var a := _neu()
	var c: Charakter = a[1]
	var b := await _buehne()
	var farben := {}
	for m in [12 * 60, 7 * 60, 20 * 60, 23 * 60]:
		c.minuten = m
		b.zeige(BuehneZustand.aus(a[0], c), true)
		farben[(b.get_node("licht") as ColorRect).color.to_html()] = true
	assert_eq(farben.size(), 4)
	c.minuten = 12 * 60
	b.zeige(BuehneZustand.aus(a[0], c), true)
	assert_eq((b.get_node("licht") as ColorRect).color, Color.WHITE, "Tag veraendert das Bild nicht")

func test_effects_off_stops_motion_but_keeps_layers() -> void:
	var a := _neu()
	var e := tree.root.get_node("Einstellungen")
	var b := await _buehne()
	(a[0] as Raid).wetter = "nebel"
	e.effekte = false
	b.zeige(BuehneZustand.aus(a[0], a[1]), true)
	assert_true(_sichtbar(b, "nebel"))
	assert_false(b.get_node("nebel").is_processing())
	e.effekte = true
	b.zeige(BuehneZustand.aus(a[0], a[1]), true)
	assert_true(b.get_node("nebel").is_processing())

func test_unknown_ids_show_placeholder_without_crash() -> void:
	var b := await _buehne()
	var z := BuehneZustand.basis()
	z.ort = "gibt_es_nicht"
	z.gegner = [{"index": 0, "id": "auch_nicht", "name": "?", "leben": 1.0, "max": 1.0}]
	b.zeige(z, true)
	assert_true((b.get_node("hintergrund") as TextureRect).texture == Bilder.ersatz())
	assert_true(_sichtbar(b, "gegner_0"))

func test_settings_effects_are_saved() -> void:
	var e := tree.root.get_node("Einstellungen")
	e.setze_effekte(false)
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(e.PFAD))
	assert_eq(d.get("effekte"), false)
	e.setze_effekte(true)
	d = JSON.parse_string(FileAccess.get_file_as_string(e.PFAD))
	assert_eq(d.get("effekte"), true)

# --- Rueckmeldung 0.3.0: der Nebel ruckelte ---

func test_fog_drifts_smoothly_between_two_frames() -> void:
	for lage in 2:
		var a := BuehneSchicht.nebel_x(3.0, lage)
		var b := BuehneSchicht.nebel_x(3.0 + 1.0 / 60.0, lage)
		assert_true(absf(b - a) > 0.0, "Lage %d bewegt sich in jedem Bild" % lage)
		assert_true(absf(b - a) < 1.0, "Lage %d springt nicht um ganze Bloecke" % lage)

func test_fog_position_stays_left_of_the_stage() -> void:
	for lage in 2:
		for t in [0.0, 17.3, 400.0, 9999.5]:
			var x := BuehneSchicht.nebel_x(t, lage)
			assert_true(x < 0.0 and x >= -BuehneSchicht.NEBEL_BREITE, "Lage %d bei %s" % [lage, t])

# --- Oberflaeche: Blechrahmen und Ortsschild ---

func _buehne_in(groesse: Vector2) -> Buehne:
	var host := Control.new()
	host.size = groesse
	spawn(host)
	var b := Buehne.new()
	host.add_child(b)
	b.size = Vector2(groesse.x, Buehne.HOEHE + Buehne.SCHILD_UEBERHANG)
	await frames(1)
	return b

func test_stage_has_frame_over_the_picture() -> void:
	var a := _neu()
	var b := await _buehne_in(Vector2(720, 1280))
	b.zeige(BuehneZustand.aus(a[0], a[1]), true)
	var r := b.get_node("rahmen") as NinePatchRect
	var h := b.get_node("hintergrund") as TextureRect
	assert_true(r.texture != null)
	assert_eq(r.position, h.position)
	assert_eq(r.size, Vector2(720, Buehne.HOEHE))
	assert_true(r.get_index() > b.get_node("licht").get_index(), "Rahmen liegt ueber Licht und Wetter")

func test_frame_follows_centred_picture_on_wide_screens() -> void:
	var a := _neu()
	var b := await _buehne_in(Vector2(1000, 1280))
	b.zeige(BuehneZustand.aus(a[0], a[1]), true)
	var r := b.get_node("rahmen") as NinePatchRect
	assert_almost_eq(r.position.x, 140.0, 0.5)
	assert_almost_eq(r.size.x, 720.0, 0.5)

func test_frame_and_sign_fit_narrow_screens() -> void:
	var a := _neu()
	EreignisRegeln.ort(a[0], a[1], "zechenhof")
	var b := await _buehne_in(Vector2(600, 1400))
	b.zeige(BuehneZustand.aus(a[0], a[1]), true)
	var r := b.get_node("rahmen") as NinePatchRect
	var s := b.get_node("schild") as Control
	assert_almost_eq(r.size.x, 600.0, 0.5)
	assert_true(s.position.x >= 0.0 and s.position.x + s.size.x <= 600.0)

func test_place_sign_shows_name_in_capitals_below_the_picture() -> void:
	var a := _neu()
	EreignisRegeln.ort(a[0], a[1], "zechenhof")
	var b := await _buehne_in(Vector2(720, 1280))
	b.zeige(BuehneZustand.aus(a[0], a[1]), true)
	var s := b.get_node("schild") as Control
	var l := b.find_child("kopfzeile", true, false) as Label
	assert_true(s.visible)
	assert_true(l.uppercase)
	assert_eq(l.get_theme_font_size("font_size"), UI.SCHRIFT_SCHILD)
	assert_almost_eq(s.position.y + s.size.y, Buehne.HOEHE + Buehne.SCHILD_UEBERHANG, 0.5)
	assert_almost_eq(s.position.x + s.size.x / 2.0, 360.0, 0.5)

func test_long_place_name_stays_inside_the_sign() -> void:
	var b := await _buehne_in(Vector2(720, 1280))
	var z := BuehneZustand.basis("streuner")
	z["ort_name"] = "Ein unglaublich langer Name fuer einen Ort, der nie auf ein Schild passt"
	b.zeige(z, true)
	var s := b.get_node("schild") as Control
	assert_true(s.size.x <= Buehne.SCHILD_BREITE + 0.5)
	assert_true((b.find_child("kopfzeile", true, false) as Label).clip_text)

func test_no_sign_without_a_name() -> void:
	var b := await _buehne_in(Vector2(720, 1280))
	var z := BuehneZustand.basis("streuner")
	z["ort_name"] = ""
	b.zeige(z, true)
	assert_false((b.get_node("schild") as Control).visible)

func test_light_and_weather_cover_only_the_picture() -> void:
	var a := _neu()
	(a[0] as Raid).wetter = "nebel"
	var b := await _buehne_in(Vector2(720, 1280))
	b.zeige(BuehneZustand.aus(a[0], a[1]), true)
	await frames(1)
	for n in ["licht", "nebel", "regen", "kaelte", "rauschen", "blende"]:
		assert_almost_eq((b.get_node(n) as Control).size.y, Buehne.HOEHE, 0.5, n)
