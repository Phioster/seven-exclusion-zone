extends TestCase

func _c() -> Charakter:
	return Charakter.neu("T", "streuner", false)

func test_use_item_from_backpack() -> void:
	var c := _c()
	c.werte.hunger = 50.0
	var idx := -1
	for i in c.inventar.stapel.size():
		if c.inventar.stapel[i].id == "dosenbohnen":
			idx = i
	assert_eq(c.benutze(idx, Rng.new(1)), "Dosenbohnen")
	assert_almost_eq(c.werte.hunger, 80.0)
	assert_eq(c.inventar.count_of("dosenbohnen"), 0)

func test_use_useless_or_wrong_item_does_nothing() -> void:
	var c := _c()
	for i in c.inventar.stapel.size():
		var id := c.inventar.stapel[i].id
		if id == "verband" or id == "muni_9mm" or id == "feuerzeug":
			assert_eq(c.benutze(i, Rng.new(1)), "", id)
	assert_eq(c.inventar.count_of("verband"), 2)
	assert_eq(c.benutze(99, Rng.new(1)), "")

func test_reload_outside_fight() -> void:
	var c := _c()
	c.inventar.waffe.geladen = 1
	assert_true(Kampf.lade(c))
	assert_eq(c.inventar.waffe.geladen, 8)
	assert_eq(c.inventar.count_of("muni_9mm"), 17)
	assert_false(Kampf.lade(c), "voll")

func test_move_to_stash_and_back() -> void:
	var c := _c()
	var n := c.inventar.stapel.size()
	var id := c.inventar.stapel[0].id
	var menge := c.inventar.stapel[0].n
	assert_true(LagerAktionen.ins_lager(c, 0))
	assert_eq(c.inventar.stapel.size(), n - 1)
	assert_eq(c.lager.size(), 1)
	assert_eq(LagerAktionen.ins_inventar(c, 0), menge)
	assert_eq(c.lager.size(), 0)
	assert_eq(c.inventar.count_of(id), menge)

func test_stash_merges_stacks() -> void:
	var c := _c()
	c.lager.append(ItemStack.make("verband", 4))
	c.inventar.stapel.clear()
	c.inventar.add("verband", 3)
	assert_true(LagerAktionen.ins_lager(c, 0))
	assert_eq(c.lager.size(), 2)
	assert_eq(c.lager[0].n, 5)
	assert_eq(c.lager[1].n, 2)

func test_stash_full_refuses() -> void:
	var c := _c()
	for i in Charakter.LAGER_PLAETZE:
		c.lager.append(ItemStack.make("armbanduhr"))
	assert_false(LagerAktionen.ins_lager(c, 0))
	assert_eq(c.lager.size(), Charakter.LAGER_PLAETZE)

func test_from_stash_partial_when_backpack_full() -> void:
	var c := _c()
	c.inventar.stapel.clear()
	c.inventar.add("verband", 3)
	while c.inventar.frei() > 0:
		c.inventar.stapel.append(ItemStack.make("werkzeugkasten"))
	c.lager.append(ItemStack.make("verband", 4))
	c.lager.append(ItemStack.make("armbanduhr"))
	assert_eq(LagerAktionen.ins_inventar(c, 0), 2)
	assert_eq(c.lager[0].n, 2)
	assert_eq(LagerAktionen.ins_inventar(c, 1), 0)
	assert_eq(c.lager.size(), 2)

func test_equipment_to_stash() -> void:
	var c := _c()
	assert_true(LagerAktionen.ausruestung_ins_lager(c, "weste"))
	assert_true(c.inventar.weste == null)
	assert_eq(c.lager[0].id, "arbeitsjacke")
	assert_false(LagerAktionen.ausruestung_ins_lager(c, "helm"), "kein Helm angelegt")

func test_sleep_until_morning_and_evening() -> void:
	var c := _c()
	c.minuten = 14 * 60
	c.werte.leben = 30.0
	c.werte.energie = 10.0
	c.werte.setze("blutung_leicht")
	c.werte.hunger = 80.0
	c.werte.durst = 80.0
	LagerAktionen.schlafen(c, "abend")
	assert_eq(c.minuten, 20 * 60)
	assert_almost_eq(c.werte.leben, 100.0)
	assert_almost_eq(c.werte.energie, 100.0)
	assert_false(c.werte.blutet())
	assert_almost_eq(c.werte.hunger, 80.0 - 36 * 0.35)
	assert_almost_eq(c.werte.durst, 80.0 - 36 * 0.5)
	LagerAktionen.schlafen(c, "morgen")
	assert_eq(c.minuten, 1440 + 6 * 60)

func test_sleep_never_starves() -> void:
	var c := _c()
	c.werte.hunger = 12.0
	c.werte.durst = 3.0
	LagerAktionen.schlafen(c, "morgen")
	assert_almost_eq(c.werte.hunger, 10.0)
	assert_almost_eq(c.werte.durst, 3.0, 0.001, "sinkt nicht unter 10, steigt aber auch nicht")
	assert_false(c.werte.tot())

func test_departure_allowed() -> void:
	var c := _c()
	assert_eq(LagerAktionen.aufbruch_grund(c, 7), "")
	assert_true(LagerAktionen.aufbruch_grund(c, 6) != "", "Sektion 6 gesperrt")
	c.inventar.bonus_tragkraft = -21.0
	assert_true(LagerAktionen.aufbruch_grund(c, 7) != "")
