extends TestCase

func test_curve_is_monotonic_and_starts_fast() -> void:
	assert_eq(Erfahrung.fuer_level(1), 0)
	assert_eq(Erfahrung.fuer_level(2), Erfahrung.ERSTER_SCHRITT)
	assert_eq(Erfahrung.fuer_level(3), 2 * Erfahrung.ERSTER_SCHRITT + Erfahrung.ZUWACHS)
	for l in range(1, 80):
		assert_true(Erfahrung.fuer_level(l + 1) > Erfahrung.fuer_level(l))
		assert_eq(Erfahrung.level(Erfahrung.fuer_level(l)), l)
		assert_eq(Erfahrung.level(Erfahrung.fuer_level(l + 1) - 1), l)
	assert_eq(Erfahrung.level(0), 1)
	assert_eq(Erfahrung.level(-5), 1)

func test_all_70_points_reachable() -> void:
	assert_true(Erfahrung.fuer_level(71) < 60000)

func test_level_gives_carry_life_and_point() -> void:
	var c := Charakter.neu("T", "streuner", false)
	var leben := c.werte.max_leben()
	var trag := c.inventar.tragkraft()
	c.xp = Erfahrung.fuer_level(4)
	c.aktualisiere_boni()
	assert_almost_eq(c.inventar.tragkraft(), trag + 3.0)
	assert_almost_eq(c.werte.max_leben(), leben + 6.0)
	assert_eq(c.perk_punkte(), 3)

func test_buy_perk_spends_point_and_needs_stage_one() -> void:
	var c := Charakter.neu("T", "streuner", false)
	assert_eq(c.kann_kaufen("zaeh"), "Keine Perkpunkte")
	assert_false(c.kaufe_perk("zaeh"))
	c.xp = Erfahrung.fuer_level(3)
	assert_true(c.kaufe_perk("zaeh"))
	assert_eq(c.perk_stufe("zaeh"), 1)
	assert_true(c.kaufe_perk("zaeh"))
	assert_eq(c.perk_stufe("zaeh"), 2)
	assert_eq(c.perk_punkte(), 0)
	c.xp = Erfahrung.fuer_level(9)
	assert_eq(c.kann_kaufen("zaeh"), "Schon voll ausgebaut")
	assert_eq(c.kann_kaufen("waffenwart"), "Kommt später")
	assert_eq(c.kann_kaufen("gibt_es_nicht"), "Unbekannt")
	assert_false(c.kaufe_perk("gibt_es_nicht"))

func test_packesel_raises_carry() -> void:
	var c := Charakter.neu("T", "streuner", false)
	c.xp = Erfahrung.fuer_level(3)
	c.aktualisiere_boni()
	var trag := c.inventar.tragkraft()
	c.kaufe_perk("packesel")
	c.kaufe_perk("packesel")
	assert_almost_eq(c.inventar.tragkraft(), trag + 4.0)

func test_perks_survive_save_and_unknown_ones_are_dropped() -> void:
	var c := Charakter.neu("T", "streuner", false)
	c.xp = Erfahrung.fuer_level(5)
	c.kaufe_perk("zaeh")
	c.kaufe_perk("wachsam")
	var d: Dictionary = JSON.parse_string(JSON.stringify(c.to_dict()))
	d.perks["gibt_es_nicht"] = 2
	d.perks["zaeh"] = 7
	var back := Charakter.from_dict(d)
	assert_eq(back.perk_stufe("wachsam"), 1)
	assert_eq(back.perk_stufe("zaeh"), 2, "auf 2 begrenzt")
	assert_false(back.perks.has("gibt_es_nicht"))
	assert_eq(back.perk_punkte(), 1)

## Ein Stand aus Abschnitt 1: keine Perk-Felder, Erfahrung nach der alten Kurve gesammelt.
func test_v1_save_migrates_with_points_from_new_curve() -> void:
	var c := Charakter.neu("Alt", "soldat", true)
	c.xp = 800
	var cd := c.to_dict()
	for feld in ["perks", "entdeckt", "haendler", "raid_minuten"]:
		cd.erase(feld)
	var roh: Dictionary = JSON.parse_string(JSON.stringify({"version": 1, "charakter": cd, "raid": null}))
	var e := Spielstand.entpacke(roh)
	assert_true(bool(e.ok), str(e.grund))
	var neu: Charakter = e.charakter
	assert_eq(neu.xp, 800)
	assert_eq(neu.level(), Erfahrung.level(800))
	assert_true(neu.level() > 5)
	assert_eq(neu.perk_punkte(), neu.level() - 1)
	assert_true(neu.perks.is_empty())
	assert_true(neu.hart)
	assert_almost_eq(neu.werte.bonus_leben, 2.0 * (neu.level() - 1))
	assert_eq(int(Spielstand.packe(neu, null).version), 2)
