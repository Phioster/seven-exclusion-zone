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
