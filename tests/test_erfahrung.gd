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
	assert_true(Erfahrung.fuer_level(71) < 90000)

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
	assert_eq(int(Spielstand.packe(neu, null).version), Spielstand.VERSION)

# ---------- Quellen ----------

func _neu(hart := false) -> Array:
	var c := Charakter.neu("T", "streuner", hart)
	return [SchrittRegeln.start(c, 7, 1), c]

func test_home_section_is_no_discovery() -> void:
	var a := _neu()
	assert_eq((a[0] as Raid).xp, 0)

func test_first_time_pays_once_and_is_saved() -> void:
	var a := _neu()
	var r: Raid = a[0]
	var c: Charakter = a[1]
	assert_eq(Erfahrung.erstes_mal(r, c, "gegner", "hund"), 10)
	assert_eq(Erfahrung.erstes_mal(r, c, "gegner", "hund"), 0)
	assert_eq(Erfahrung.erstes_mal(r, c, "unsinn", "x"), 0)
	assert_eq(r.xp, 10)
	assert_true(r.log[r.log.size() - 1].contains("+10 Erfahrung"))
	var c2 := Charakter.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	assert_eq(Erfahrung.erstes_mal(r, c2, "gegner", "hund"), 0)

func test_hard_mode_multiplies_first_time() -> void:
	var a := _neu(true)
	assert_eq(Erfahrung.erstes_mal(a[0], a[1], "gegner", "hund"), 13)

func test_return_bonus_by_depth() -> void:
	var a := _neu()
	var r: Raid = a[0]
	r.max_tiefe = 20
	r.xp = 5
	var e := Ausgang.heimkehr(a[1], r)
	assert_eq(int(e.bonus), 10)
	assert_eq(int(e.xp), 15)
	assert_eq((a[1] as Charakter).xp, 15)

func test_death_gives_no_return_bonus() -> void:
	var a := _neu()
	var r: Raid = a[0]
	r.max_tiefe = 20
	r.xp = 8
	var e := Ausgang.tod(a[1], r)
	assert_eq(int(e.bonus), 0)
	assert_eq((a[1] as Charakter).xp, 4)

func test_depth_marks_once_per_section() -> void:
	var a := _neu()
	var r: Raid = a[0]
	var c: Charakter = a[1]
	r.tiefe = 9
	r.max_tiefe = 9
	c.werte.hunger = 100.0
	SchrittRegeln.weiter(r, c)
	assert_true(c.entdeckt.has("tiefe:7:10"))
	var r2 := SchrittRegeln.start(c, 7, 2)
	r2.tiefe = 9
	r2.max_tiefe = 9
	var vorher := r2.xp
	assert_eq(Erfahrung.erstes_mal(r2, c, "tiefe", "7:10"), 0)
	assert_eq(r2.xp, vorher)

func test_place_first_visit() -> void:
	var a := _neu()
	var r: Raid = a[0]
	var id := str(r.daten().orte[0])
	EreignisRegeln.ort(r, a[1], id)
	assert_eq(r.xp, 8)
	r.offen = {}
	EreignisRegeln.ort(r, a[1], id)
	assert_eq(r.xp, 8)

func test_first_win_against_enemy_type_in_real_fight() -> void:
	var a := _neu()
	var r: Raid = a[0]
	var c: Charakter = a[1]
	Kampf.beginne(r, c, ["hund"])
	r.kampf.gegner[0].leben = 0.0
	Kampf._sieg(r, c)
	var erster := r.xp
	assert_eq(erster, int(db().gegner("hund").xp) + 10)
	r.offen = {}
	Kampf.beginne(r, c, ["hund"])
	r.kampf.gegner[0].leben = 0.0
	Kampf._sieg(r, c)
	assert_eq(r.xp - erster, int(db().gegner("hund").xp))

func test_document_counts_when_picked_up_in_raid() -> void:
	var a := _neu()
	var r: Raid = a[0]
	var c: Charakter = a[1]
	var dok := ""
	for d in db().all_items():
		if str(d.kat) == "dokument":
			dok = str(d.id)
			break
	var b: Array[ItemStack] = [ItemStack.make(dok)]
	r.offen = EreignisRegeln.beute_fenster("Test", "", b)
	assert_eq(EreignisRegeln.nimm(r, c, 0), 1)
	assert_eq(r.xp, 6)
	EreignisRegeln.lege_ab(r, c, c.inventar.stapel.size() - 1)
	EreignisRegeln.nimm(r, c, 0)
	assert_eq(r.xp, 6, "nur beim ersten Mal")

func test_no_xp_from_sleep_or_stash() -> void:
	var c := Charakter.neu("T", "streuner", false)
	LagerAktionen.schlafen(c, "morgen")
	LagerAktionen.ins_lager(c, 0)
	LagerAktionen.ins_inventar(c, 0)
	assert_eq(c.xp, 0)

func test_section_factor_scales_everything() -> void:
	var a := _neu()
	var r: Raid = a[0]
	assert_almost_eq(float(r.daten().xp_faktor), 1.0)
	r.xp_plus(10, a[1])
	assert_eq(r.xp, 10)
