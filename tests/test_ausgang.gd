extends TestCase

func _neu(hart := false, paket := "streuner") -> Array:
	var c := Charakter.neu("T", paket, hart)
	var r := SchrittRegeln.start(c, 7, 1)
	return [r, c]

func _ids(liste: Array) -> Array:
	var out := []
	for s in liste:
		out.append(s.id)
	return out

func test_return_keeps_everything_and_clears_flags() -> void:
	var a := _neu()
	var r: Raid = a[0]
	var c: Charakter = a[1]
	c.inventar.add("armbanduhr", 1, false)
	c.inventar.waffe.geladen_gefunden = 2
	r.xp = 30
	var e := Ausgang.heimkehr(c, r)
	assert_eq(c.inventar.count_of("armbanduhr"), 1)
	assert_eq(c.xp, 30)
	assert_eq(int(e.xp), 30)
	assert_eq(_ids(e.gefunden), ["armbanduhr"])
	for s in c.inventar.stapel + c.inventar.ausruestung():
		assert_false(s.gebracht)
		assert_eq(s.geladen_gefunden, 0)

func test_return_reports_level_up_and_raises_carry() -> void:
	var a := _neu()
	var c: Charakter = a[1]
	var trag := c.inventar.tragkraft()
	(a[0] as Raid).xp = 60
	var e := Ausgang.heimkehr(c, a[0])
	assert_eq(int(e.level_vorher), 1)
	assert_eq(int(e.level_nachher), 2)
	assert_almost_eq(c.inventar.tragkraft(), trag + 1.0)

func test_death_normal_loses_found_food_and_drink() -> void:
	var a := _neu()
	var r: Raid = a[0]
	var c: Charakter = a[1]
	c.inventar.add("armbanduhr", 1, false)
	c.inventar.add("verband", 1, false)
	var e := Ausgang.tod(c, r)
	assert_eq(c.inventar.count_of("armbanduhr"), 0)
	assert_eq(c.inventar.count_of("verband"), 2, "mitgebrachte Verbaende bleiben")
	assert_eq(c.inventar.count_of("dosenbohnen"), 0)
	assert_eq(c.inventar.count_of("wasser"), 0)
	assert_eq(c.inventar.count_of("muni_9mm"), 24)
	assert_eq(c.inventar.waffe.id, "pistole_9mm")
	var verloren := _ids(e.verloren)
	for id in ["armbanduhr", "verband", "dosenbohnen", "wasser"]:
		assert_true(verloren.has(id), id)
	assert_false(verloren.has("pistole_9mm"))

func test_death_keeps_consumption_and_wear() -> void:
	var a := _neu()
	var c: Charakter = a[1]
	c.inventar.remove("muni_9mm", 10)
	c.inventar.waffe.zustand = 71.5
	c.inventar.waffe.geladen = 3
	Ausgang.tod(c, a[0])
	assert_eq(c.inventar.count_of("muni_9mm"), 14)
	assert_almost_eq(c.inventar.waffe.zustand, 71.5)
	assert_eq(c.inventar.waffe.geladen, 3)

func test_death_removes_found_rounds_from_magazine() -> void:
	var a := _neu()
	var c: Charakter = a[1]
	c.inventar.waffe.geladen = 8
	c.inventar.waffe.geladen_gefunden = 5
	Ausgang.tod(c, a[0])
	assert_eq(c.inventar.waffe.geladen, 3)
	assert_eq(c.inventar.waffe.geladen_gefunden, 0)

func test_death_found_equipment_lost_and_brought_reequipped() -> void:
	var a := _neu()
	var c: Charakter = a[1]
	# Im Raid gefundenes Gewehr und grossen Rucksack angelegt; die mitgebrachten Sachen liegen im Rucksack.
	c.inventar.add_stack(ItemStack.make("jagdgewehr", 1, false, 60.0))
	assert_true(c.inventar.anlegen(c.inventar.stapel.size() - 1))
	c.inventar.add_stack(ItemStack.make("grosser_rucksack", 1, false))
	assert_true(c.inventar.anlegen(c.inventar.stapel.size() - 1))
	assert_eq(c.inventar.waffe.id, "jagdgewehr")
	Ausgang.tod(c, a[0])
	assert_eq(c.inventar.waffe.id, "pistole_9mm", "Mitgebrachtes wieder angelegt")
	assert_eq(c.inventar.rucksack.id, "stoffbeutel")
	assert_eq(c.inventar.count_of("jagdgewehr"), 0)
	assert_true(c.inventar.stapel.size() <= c.inventar.plaetze())

func test_death_overflow_goes_to_stash() -> void:
	var a := _neu(false, "pluenderer")   # grosser Rucksack mitgebracht
	var c: Charakter = a[1]
	c.inventar.ablegen("rucksack")       # Rucksack liegt jetzt im Inventar ... geht nur mit Platz
	assert_true(c.inventar.rucksack == null)
	Ausgang.tod(c, a[0])
	assert_eq(c.inventar.rucksack.id, "grosser_rucksack")

func test_death_hard_empties_inventory_keeps_stash() -> void:
	var a := _neu(true)
	var c: Charakter = a[1]
	c.lager.append(ItemStack.make("verband", 2))
	var e := Ausgang.tod(c, a[0])
	assert_eq(c.inventar.stapel.size(), 0)
	assert_true(c.inventar.waffe == null and c.inventar.weste == null and c.inventar.rucksack == null)
	assert_eq(c.lager.size(), 1)
	assert_true(_ids(e.verloren).has("pistole_9mm"))
	assert_eq(c.inventar.nahkampf.id, "kuechenmesser", "Notmesser, damit es weitergeht")

func test_no_emergency_knife_when_weapon_in_stash() -> void:
	var a := _neu(true)
	var c: Charakter = a[1]
	c.lager.append(ItemStack.make("beil"))
	Ausgang.tod(c, a[0])
	assert_true(c.inventar.nahkampf == null)

func test_death_gives_half_xp() -> void:
	var a := _neu()
	(a[0] as Raid).xp = 31
	var e := Ausgang.tod(a[1], a[0])
	assert_eq((a[1] as Charakter).xp, 15)
	assert_eq(int(e.xp), 15)

func test_death_resets_vitals() -> void:
	var a := _neu()
	var c: Charakter = a[1]
	c.werte.leben = 0.0
	c.werte.hunger = 5.0
	c.werte.durst = 80.0
	c.werte.strahlung = 30.0
	c.werte.energie = 0.0
	c.werte.setze("blutung_schwer")
	c.werte.setze("vergiftet")
	c.werte.setze("krank")
	c.minuten = 2 * 1440 + 15 * 60
	Ausgang.tod(c, a[0])
	assert_almost_eq(c.werte.leben, c.werte.max_leben() * 0.5)
	assert_almost_eq(c.werte.hunger, 40.0)
	assert_almost_eq(c.werte.durst, 80.0)
	assert_almost_eq(c.werte.strahlung, 30.0)
	assert_true(c.werte.energie >= 50.0)
	assert_false(c.werte.blutet())
	assert_false(c.werte.hat("vergiftet"))
	assert_false(c.werte.hat("erschoepft"))
	assert_true(c.werte.hat("krank"), "Krankheit bleibt")
	assert_eq(c.minuten, 3 * 1440 + 8 * 60, "Aufwachen am naechsten Morgen")

func test_flags_cleared_after_death() -> void:
	var a := _neu()
	var c: Charakter = a[1]
	Ausgang.tod(c, a[0])
	for s in c.inventar.stapel + c.inventar.ausruestung():
		assert_false(s.gebracht)

## Streuner bringt 2 Verbaende und 24 Patronen mit; Gefundenes landet im selben Stapel.
func test_death_normal_keeps_only_brought_share_of_mixed_stack() -> void:
	var a := _neu()
	var c: Charakter = a[1]
	c.inventar.add("verband", 2, false)
	c.inventar.add("muni_9mm", 10, false)
	var plaetze := c.inventar.stapel.size()
	assert_eq(c.inventar.count_of("verband"), 4)
	var e := Ausgang.tod(c, a[0])
	assert_eq(c.inventar.count_of("verband"), 2)
	assert_eq(c.inventar.count_of("muni_9mm"), 24)
	var verloren := {}
	for s in e.verloren:
		verloren[s.id] = int(verloren.get(s.id, 0)) + s.n
	assert_eq(int(verloren.get("verband", 0)), 2)
	assert_eq(int(verloren.get("muni_9mm", 0)), 10)
	assert_true(plaetze > c.inventar.stapel.size())

func test_return_reports_only_found_share_of_mixed_stack() -> void:
	var a := _neu()
	var c: Charakter = a[1]
	c.inventar.add("verband", 3, false)
	var e := Ausgang.heimkehr(c, a[0])
	assert_eq(_ids(e.gefunden), ["verband"])
	assert_eq((e.gefunden[0] as ItemStack).n, 3)
	assert_eq(c.inventar.count_of("verband"), 5)
	for s in c.inventar.stapel:
		assert_eq(s.mit, 0)

func test_found_mark_stays_after_return_and_in_stash() -> void:
	var a := _neu()
	var c: Charakter = a[1]
	c.inventar.add("schrott", 2, false, 100.0, "fund")
	Ausgang.heimkehr(c, a[0])
	var i := c.inventar.stapel.size() - 1
	assert_eq(c.inventar.stapel[i].herkunft, "fund")
	c.lager.append(ItemStack.make("schrott", 1))
	assert_true(LagerAktionen.ins_lager(c, i))
	assert_eq(c.lager.size(), 2, "Raidfund und Unmarkiertes liegen im Lager getrennt")
	assert_eq(c.lager[1].herkunft, "fund")
	assert_eq(c.lager[1].n, 2)
	assert_eq(LagerAktionen.ins_inventar(c, 1), 2)
	assert_eq(c.inventar.stapel[c.inventar.stapel.size() - 1].herkunft, "fund")
