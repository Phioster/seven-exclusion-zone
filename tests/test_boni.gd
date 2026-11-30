extends TestCase

func test_perk_data_complete() -> void:
	var alle := Boni.alle_perks()
	assert_eq(alle.size(), 35)
	var spaeter := 0
	var ids := {}
	for p in alle:
		ids[p.id] = true
		assert_true(Boni.KATEGORIEN.has(str(p.kat)), p.id)
		assert_eq((p.text as Array).size(), 2, p.id)
		if str(p.get("ab", "")) != "":
			spaeter += 1
			assert_true((p.get("boni", []) as Array).is_empty(), p.id)
			assert_true(Boni.AB_TEXT.has(str(p.ab)), p.id)
		else:
			assert_false((p.boni as Array).is_empty(), p.id)
			for b in p.boni:
				assert_eq((b.werte as Array).size(), 2, p.id)
				assert_true(float(b.werte[1]) > float(b.werte[0]), p.id)
				assert_true(["punkte", "chance", "senkung", "mehr"].has(str(b.art)), p.id)
	assert_eq(ids.size(), 35, "keine doppelten IDs")
	assert_eq(spaeter, 6)
	assert_true(Boni.perk("guter_schlaf").is_empty())
	for k in Boni.KATEGORIEN:
		assert_true(Boni.KATEGORIE_NAMEN.has(k))

func test_every_package_advantage_is_known_or_reserved() -> void:
	var vt: Dictionary = db().tabelle("vorteile")
	for p in db().tabelle("pakete"):
		for v in p.vorteile:
			assert_true(vt.has(v) or ["jagd_plus", "basteln_plus", "artefakt_plus"].has(v), str(v))

func test_no_perks_means_neutral() -> void:
	var c := Charakter.neu("T", "streuner", false)
	assert_eq(Boni.summe(c, "flucht"), 0.0)
	assert_eq(Boni.faktor(c, "hunger_durst"), 1.0)
	assert_eq(Boni.faktor(c, "heilung"), 1.0)

func test_levels_use_document_values() -> void:
	var c := Charakter.neu("T", "streuner", false)
	c.perks = {"zaeh": 1, "leichtfuss": 2, "feldscher": 1}
	assert_almost_eq(Boni.faktor(c, "hunger_durst"), 0.9)
	assert_eq(Boni.summe(c, "flucht"), 15.0)
	assert_almost_eq(Boni.faktor(c, "heilung"), 1.15)

func test_package_advantage_and_perk_combine() -> void:
	var s := Charakter.neu("T", "schmuggler", false)
	s.perks = {"leichtfuss": 2}
	assert_eq(Boni.summe(s, "flucht"), 30.0)
	var f := Charakter.neu("T", "forscher", false)
	f.perks = {"strahlenkundig": 2}
	assert_almost_eq(Boni.faktor(f, "strahlung"), 0.4)
	var san := Charakter.neu("T", "sanitaeter", false)
	san.perks = {"feldscher": 2}
	assert_almost_eq(Boni.faktor(san, "heilung"), 1.55)

func test_reduction_has_floor() -> void:
	var c := Charakter.neu("T", "forscher", false)
	c.vorteile.append_array(["strahlung_minus", "strahlung_minus"])
	assert_almost_eq(Boni.faktor(c, "strahlung"), 0.3)

func test_wachsam_gives_two_boni() -> void:
	var c := Charakter.neu("T", "streuner", false)
	c.perks = {"wachsam": 1}
	assert_eq(Boni.summe(c, "falle_bemerken"), 25.0)
	assert_almost_eq(Boni.summe(c, "ueberfall_abwehr"), 0.5)
	c.perks = {"wachsam": 2}
	assert_almost_eq(Boni.summe(c, "ueberfall_abwehr"), 1.0)
