extends TestCase

func _c(perks := {}, paket := "streuner", level := 1) -> Charakter:
	var c := Charakter.neu("T", paket, false)
	c.xp = Erfahrung.fuer_level(level)
	c.perks = perks.duplicate()
	c.aktualisiere_boni()
	return c

func _index(c: Charakter, id: String) -> int:
	for i in c.inventar.stapel.size():
		if c.inventar.stapel[i].id == id:
			return i
	return -1

func test_trader_data_is_consistent() -> void:
	assert_eq(Handel.alle().size(), 3)
	for h in Handel.alle():
		assert_true((h.angebot as Array).size() >= 8, h.id)
		var ab_1 := 0
		for e in h.angebot:
			var d: Dictionary = db().item(str(e.id))
			assert_false(d.is_empty(), "%s: %s" % [h.id, e.id])
			assert_true(str(d.kat) != "aufsatz", "keine Aufsätze im Handel")
			assert_true(int(e.n) >= 1 and int(e.pack) >= 1)
			assert_true(int(e.pack) <= int(d.get("stapel", 1)), "%s: Packung passt in einen Stapel" % e.id)
			if int(e.ab_level) == 1:
				ab_1 += 1
		assert_true(ab_1 >= 4, "%s hat von Anfang an Ware" % h.id)

func test_every_item_has_a_value() -> void:
	for d in db().all_items():
		if ["dokument", "geld"].has(str(d.kat)):
			continue
		assert_true(float(d.get("wert", 0)) > 0.0, str(d.id))

func test_money_counts_backpack_and_stash() -> void:
	var c := _c()
	assert_eq(Handel.geld(c), 0)
	c.inventar.add("bargeld", 30)
	c.lager.append(ItemStack.make("bargeld", 50))
	assert_eq(Handel.geld(c), 80)
	assert_false(Handel.zahle(c, 81))
	assert_eq(Handel.geld(c), 80)
	assert_true(Handel.zahle(c, 45))
	assert_eq(c.inventar.count_of("bargeld"), 0, "erst der Rucksack")
	assert_eq(Handel.geld(c), 35)
	assert_true(Handel.zahle(c, 35))
	assert_eq(c.lager.size(), 0, "leerer Geldstapel verschwindet")

func test_buy_moves_money_and_item_without_found_mark() -> void:
	var c := _c()
	c.inventar.add("bargeld", 100)
	var preis := Handel.kaufpreis(c, "dosenwurst")
	assert_eq(preis, 15)
	assert_eq(Handel.kaufe(c, "kraemer", "dosenwurst"), "Das führt er nicht", "erst ab Level 2")
	assert_eq(Handel.kaufe(c, "kraemer", "graubrot"), "")
	assert_eq(Handel.geld(c), 100 - 8)
	var s := c.inventar.stapel[_index(c, "graubrot")]
	assert_eq(s.herkunft, "")
	assert_eq(s.n, 1)

func test_ammo_is_sold_in_packs() -> void:
	var c := _c()
	c.inventar.add("bargeld", 100)
	var vorher := c.inventar.count_of("muni_9mm")
	var a: Dictionary
	for e in Handel.angebot(c, "waffenmeister"):
		if e.id == "muni_9mm":
			a = e
	assert_eq(int(a.pack), 10)
	assert_eq(int(a.preis), 20)
	assert_eq(Handel.kaufe(c, "waffenmeister", "muni_9mm"), "")
	assert_eq(c.inventar.count_of("muni_9mm"), vorher + 10)
	assert_eq(Handel.geld(c), 80)

## Review Focus: ein gescheiterter Kauf aendert nichts.
func test_buy_fails_cleanly() -> void:
	var c := _c()
	c.inventar.add("bargeld", 5)
	c.lager.append(ItemStack.make("bargeld", 2))
	var vorher := JSON.stringify(c.to_dict())
	assert_eq(Handel.kaufe(c, "kraemer", "graubrot"), "Zu wenig Geld")
	assert_eq(JSON.stringify(c.to_dict()), vorher)
	assert_eq(Handel.kaufe(c, "kraemer", "gibt_es_nicht"), "Das führt er nicht")
	c.inventar.add("bargeld", 500)   # der Geldstapel bleibt nach dem Bezahlen im Rucksack liegen
	while c.inventar.frei() > 0:
		c.inventar.stapel.append(ItemStack.make("werkzeugkasten"))
	vorher = JSON.stringify(c.to_dict())
	assert_eq(Handel.kaufe(c, "waffenmeister", "brecheisen"), "Kein Platz im Rucksack")
	assert_eq(JSON.stringify(c.to_dict()), vorher, "Geld, Bestand und Rucksack unverändert")

func test_paying_frees_the_money_slot_for_the_goods() -> void:
	var c := _c()
	c.inventar.stapel.clear()
	c.inventar.add("bargeld", 20)
	while c.inventar.frei() > 0:
		c.inventar.stapel.append(ItemStack.make("werkzeugkasten"))
	assert_eq(Handel.kaufe(c, "waffenmeister", "brecheisen"), "", "das Geld ist weg, also ist der Platz frei")
	assert_eq(c.inventar.count_of("brecheisen"), 1)
	assert_eq(Handel.geld(c), 0)

func test_stock_is_limited_and_grows_with_level() -> void:
	var c := _c()
	c.inventar.add("bargeld", 500)
	assert_eq(Handel.kaufe(c, "kraemer", "feuerzeug"), "")
	assert_eq(Handel.kaufe(c, "kraemer", "feuerzeug"), "Ausverkauft")
	var back := Charakter.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	assert_eq(Handel.kaufe(back, "kraemer", "feuerzeug"), "Ausverkauft", "der Bestand ist gespeichert")
	assert_true(Handel.angebot(_c({}, "streuner", 7), "waffenmeister").size() > Handel.angebot(c, "waffenmeister").size())
	var neu := Handel.neu_ab(1, 2)
	assert_true(neu.size() >= 3)
	assert_true(str(neu[0]).contains(": "))
	assert_eq(Handel.neu_ab(2, 2).size(), 0)

func test_sell_pays_more_at_matching_trader_and_less_for_worn() -> void:
	var c := _c()
	var w := ItemStack.make("pistole_9mm")
	assert_eq(Handel.verkaufspreis(c, "waffenmeister", w), 54)
	assert_eq(Handel.verkaufspreis(c, "kraemer", w), 36)
	w.zustand = 50.0
	assert_eq(Handel.verkaufspreis(c, "waffenmeister", w), 27)
	assert_eq(Handel.verkaufspreis(c, "kraemer", ItemStack.make("muni_22", 10), 10), 3, "kleine Werte zählen im Stapel")

func test_sell_moves_item_and_money() -> void:
	var c := _c()
	c.inventar.add("schrott", 5, false, 100.0, "fund")
	var i := _index(c, "schrott")
	assert_eq(Handel.verkaufe(c, "kraemer", i, 3), 4)
	assert_eq(c.inventar.count_of("schrott"), 2)
	assert_eq(Handel.geld(c), 4)
	assert_eq(Handel.verkaufe(c, "kraemer", _index(c, "schrott"), 99), 2, "höchstens was da ist")
	assert_eq(c.inventar.count_of("schrott"), 0)
	assert_eq(c.xp, 0, "Handel gibt keine Erfahrung")

func test_cash_and_documents_cannot_be_sold() -> void:
	var c := _c()
	c.inventar.add("bargeld", 10)
	assert_eq(Handel.verkaufe(c, "kraemer", _index(c, "bargeld"), 5), 0)
	assert_eq(Handel.geld(c), 10)
	assert_eq(Handel.verkaufspreis(c, "kraemer", ItemStack.make("dok_brief")), 0)
	assert_eq(ItemStack.make("bargeld").als_fund().herkunft, "")

func test_money_goes_to_stash_when_backpack_is_full() -> void:
	var c := _c()
	c.inventar.stapel.clear()
	while c.inventar.frei() > 1:
		c.inventar.stapel.append(ItemStack.make("werkzeugkasten"))
	c.inventar.add("schrott", 10)
	assert_eq(c.inventar.frei(), 0)
	assert_eq(Handel.verkaufe(c, "kraemer", _index(c, "schrott"), 5), 6)
	assert_eq(Handel.geld(c), 6)
	assert_eq(c.inventar.count_of("bargeld"), 0)

func test_restock_only_after_raid_time_not_sleep() -> void:
	var c := _c()
	c.inventar.add("bargeld", 200)
	Handel.kaufe(c, "kraemer", "feuerzeug")
	LagerAktionen.schlafen(c, "morgen")
	LagerAktionen.schlafen(c, "abend")
	LagerAktionen.schlafen(c, "morgen")
	assert_false(Handel.fuelle_auf(c))
	assert_eq(Handel.kaufe(c, "kraemer", "feuerzeug"), "Ausverkauft")
	var r := SchrittRegeln.start(c, 7, 1)
	c.minuten += Handel.AUFFUELLEN_MINUTEN - 10
	r.beendet = "heim"
	Ausgang.heimkehr(c, r)
	assert_eq(Handel.kaufe(c, "kraemer", "feuerzeug"), "Ausverkauft", "noch nicht genug Raid-Zeit")
	var r2 := SchrittRegeln.start(c, 7, 2)
	c.minuten += 20
	Ausgang.heimkehr(c, r2)
	assert_eq(Handel.kaufe(c, "kraemer", "feuerzeug"), "")

func test_death_counts_raid_time_but_not_the_night_after() -> void:
	var c := _c()
	var r := SchrittRegeln.start(c, 7, 1)
	c.minuten += 100
	Ausgang.tod(c, r)
	assert_eq(c.raid_minuten, 100)

func test_guter_kontakt_restocks_sooner() -> void:
	assert_eq(Handel.auffuell_zeit(_c()), 900)
	assert_eq(Handel.auffuell_zeit(_c({"guter_kontakt": 2})), 720)

func test_feilscher_schrottkenner_schmuggler_change_prices() -> void:
	var o := _c()
	assert_eq(Handel.kaufpreis(o, "pistole_9mm"), 120)
	assert_eq(Handel.kaufpreis(_c({"feilscher": 1}), "pistole_9mm"), 114)
	assert_eq(Handel.kaufpreis(_c({"feilscher": 2}), "pistole_9mm"), 108)
	assert_eq(Handel.kaufpreis(_c({}, "schmuggler"), "pistole_9mm"), 108)
	assert_eq(Handel.kaufpreis(_c({"feilscher": 2}, "schmuggler"), "pistole_9mm"), 98)
	var schrott := ItemStack.make("schrott", 10)
	assert_eq(Handel.verkaufspreis(o, "kraemer", schrott, 10), 13)
	assert_eq(Handel.verkaufspreis(_c({"schrottkenner": 2}), "kraemer", schrott, 10), 16)
	assert_eq(Handel.verkaufspreis(_c({"schrottkenner": 2}), "kraemer", ItemStack.make("armbanduhr")), 27, "nur Material")

func test_found_cash_is_lost_on_normal_death_brought_cash_stays() -> void:
	var c := _c()
	c.inventar.add("bargeld", 40)
	var r := SchrittRegeln.start(c, 7, 1)
	c.inventar.add("bargeld", 25, false)
	assert_eq(c.inventar.stapel[_index(c, "bargeld")].n, 65, "ein Stapel")
	Ausgang.tod(c, r)
	assert_eq(Handel.geld(c), 40)

func test_loot_tables_drop_cash_but_no_attachments() -> void:
	var geld := 0
	var b: Dictionary = db().tabelle("beute")
	for k in b:
		for e in b[k].eintraege:
			assert_true(str(db().item(str(e.id)).kat) != "aufsatz", "%s: %s" % [k, e.id])
			if str(e.id) == "bargeld":
				geld += 1
	assert_true(geld >= 5)

## Review Focus: Kaufen und sofort Verkaufen bringt nie Gewinn.
func test_buy_then_sell_never_profits() -> void:
	var alle := {"feilscher": 2, "schrottkenner": 2}
	for paket in ["streuner", "schmuggler"]:
		var c := _c(alle, paket)
		for h in Handel.alle():
			for d in db().all_items():
				var kauf := Handel.kaufpreis(c, str(d.id))
				if kauf <= 0:
					continue
				for menge in [1, int(d.get("stapel", 1))]:
					var erloes := Handel.verkaufspreis(c, str(h.id), ItemStack.make(str(d.id), menge), menge)
					assert_true(erloes < kauf * menge, "%s x%d bei %s: %d >= %d" % [d.id, menge, h.id, erloes, kauf * menge])
