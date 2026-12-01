extends TestCase

func test_eight_packages() -> void:
	var p: Array = db().tabelle("pakete")
	assert_eq(p.size(), 8)
	for x in p:
		assert_true(str(x.geschichte).length() > 60, x.id)
		assert_true(str(x.vorteil_text) != "" and str(x.nachteil_text) != "", x.id)

func test_every_package_builds_valid_character() -> void:
	for x in db().tabelle("pakete"):
		var c := Charakter.neu("Test", x.id, false)
		assert_eq(c.paket, x.id)
		for s in c.inventar.stapel + c.inventar.ausruestung():
			assert_true(db().has_item(s.id), "%s: %s" % [x.id, s.id])
			assert_false(s.gebracht, x.id)
		assert_true(c.inventar.stapel.size() <= c.inventar.plaetze(), x.id)
		assert_true(c.inventar.last() <= 1.0, "%s zu schwer: %s" % [x.id, c.inventar.last()])
		var n := 0
		for e in x.items:
			n += int(e[1])
		var have := 0
		for s in c.inventar.stapel:
			have += s.n
		assert_eq(have, n, "%s: alle Items angekommen" % x.id)
		assert_true(c.inventar.waffe != null or c.inventar.nahkampf != null, x.id)

func test_streuner_loadout() -> void:
	var c := Charakter.neu("Max", "streuner", false)
	assert_eq(c.inventar.waffe.id, "pistole_9mm")
	assert_eq(c.inventar.waffe.geladen, 8)
	assert_eq(c.inventar.count_of("verband"), 2)
	assert_eq(c.inventar.count_of("dosenbohnen"), 1)
	assert_eq(c.inventar.count_of("wasser"), 1)
	assert_eq(c.inventar.count_of("muni_9mm"), 24)

func test_sanitaeter_has_no_firearm_and_heal_bonus() -> void:
	var c := Charakter.neu("A", "sanitaeter", false)
	assert_true(c.inventar.waffe == null)
	assert_true(c.hat("heilung_plus"))
	assert_almost_eq(c.heil_faktor(), 1.25)
	assert_almost_eq(Charakter.neu("B", "streuner", false).heil_faktor(), 1.0)

func test_schmuggler_has_suppressor() -> void:
	var c := Charakter.neu("A", "schmuggler", false)
	assert_eq(c.inventar.waffe.mods.get("muendung"), "schalldaempfer")
	assert_true(c.hat("flucht_plus"))

func test_forscher_carry_reduced() -> void:
	var c := Charakter.neu("A", "forscher", false)
	var s := Charakter.neu("B", "streuner", false)
	assert_almost_eq(c.inventar.tragkraft(), s.inventar.tragkraft() - 4.0)

func test_unknown_package_falls_back_to_streuner() -> void:
	assert_eq(Charakter.neu("A", "gibtsnicht", false).paket, "streuner")

func test_name_trimmed_and_limited() -> void:
	assert_eq(Charakter.neu("  Max  ", "streuner", false).name, "Max")
	assert_eq(Charakter.neu("abcdefghijklmnopqrstuvwxyz1234", "streuner", false).name.length(), 16)
	assert_eq(Charakter.neu("   ", "streuner", false).name, "Namenlos")

func test_hard_flag_and_clock() -> void:
	var c := Charakter.neu("A", "streuner", true)
	assert_true(c.hart)
	assert_eq(c.minuten, 480)
	assert_eq(c.uhrzeit(), "08:00")
	c.minuten = 24 * 60 + 5
	assert_eq(c.uhrzeit(), "00:05")
	assert_eq(c.tag(), 2)

func test_level_formula_and_carry_bonus() -> void:
	var c := Charakter.neu("A", "streuner", false)
	assert_eq(c.level(), 1)
	var base := c.inventar.tragkraft()
	c.xp = Erfahrung.fuer_level(3)
	assert_eq(c.level(), 3)
	c.aktualisiere_boni()
	assert_almost_eq(c.inventar.tragkraft(), base + 2.0)

func test_roundtrip() -> void:
	var c := Charakter.neu("Erna", "schmuggler", true)
	c.xp = 77
	c.karma = -3
	c.lager.append(ItemStack.make("armbanduhr"))
	c.werte.leben = 40.0
	c.aktualisiere_boni()
	var back := Charakter.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	assert_eq(JSON.stringify(back.to_dict(), "", true), JSON.stringify(c.to_dict(), "", true))
	assert_eq(back.name, "Erna")
	assert_true(back.hart)
	assert_true(back.hat("flucht_plus"))

# --- Schnellfaecher ---

func test_new_character_has_bag_consumables_on_quick_slots() -> void:
	var c := Charakter.neu("Erna", "streuner", false)
	assert_eq(c.schnell.size(), Charakter.SCHNELL_PLAETZE)
	assert_eq(c.schnell, ["verband", "dosenbohnen", "wasser", "", "", ""] as Array[String])

func test_quick_slots_take_at_most_six_kinds() -> void:
	var c := Charakter.neu("Erna", "sanitaeter", false)
	assert_false(c.schnell.has(""), "acht Arten in der Tasche, sechs Faecher")
	assert_false(c.schnell_lege("schokolade"), "kein siebtes Fach")
	assert_false(c.schnell_hat("schokolade"))

func test_quick_slot_rejects_weapons_duplicates_and_unknown() -> void:
	var c := Charakter.neu("Erna", "soldat", false)
	assert_false(c.schnell_lege("muni_762"))
	assert_false(c.schnell_lege("kuechenmesser"))
	assert_false(c.schnell_lege("gibt_es_nicht"))
	assert_false(c.schnell_lege(""))
	assert_false(c.schnell_lege("verband"), "liegt schon")
	assert_true(c.schnell_lege("wasser"))
	assert_eq(c.schnell.count("wasser"), 1)

func test_quick_slot_can_be_cleared_and_reused() -> void:
	var c := Charakter.neu("Erna", "streuner", false)
	c.schnell_nimm("dosenbohnen")
	assert_eq(c.schnell[1], "")
	assert_true(c.schnell_lege("schokolade"))
	assert_eq(c.schnell[1], "schokolade", "erstes freies Fach")
	c.schnell_nimm("")
	assert_eq(c.schnell.count(""), 3)

func test_quick_slot_amount_counts_all_stacks() -> void:
	var c := Charakter.neu("Erna", "streuner", false)
	var vorher := c.schnell_menge(0)
	c.inventar.stapel.append(ItemStack.make("verband", 3))
	assert_eq(c.schnell_menge(0), vorher + 3)
	assert_eq(c.inventar.stapel[c.schnell_index(0)].id, "verband")

func test_empty_or_unknown_quick_slot_is_harmless() -> void:
	var c := Charakter.neu("Erna", "streuner", false)
	assert_eq(c.schnell_menge(5), 0)
	assert_eq(c.schnell_index(5), -1)
	assert_eq(c.schnell_menge(-1), 0)
	assert_eq(c.schnell_index(99), -1)
	assert_eq(c.schnell_id(99), "")
	c.schnell[4] = "gibt_es_nicht"
	assert_eq(c.schnell_menge(4), 0)
	assert_eq(c.schnell_index(4), -1)
	c.inventar.remove("wasser", 99)
	assert_eq(c.schnell_menge(2), 0, "aufgebraucht")
	assert_eq(c.schnell_index(2), -1)
	assert_eq(c.schnell[2], "wasser", "bleibt zugewiesen")
