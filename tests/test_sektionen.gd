extends TestCase

const NEU := [6, 5]

func _c(level := 1, perks := {}, paket := "streuner") -> Charakter:
	var c := Charakter.neu("T", paket, false)
	c.xp = Erfahrung.fuer_level(level)
	c.perks = perks.duplicate()
	c.aktualisiere_boni()
	return c

# ---------- Freischaltung ----------

func test_sections_unlock_by_level() -> void:
	assert_eq(LagerAktionen.sektion_grund(_c(1), 7), "")
	var ab6 := int(db().sektion(6).ab_level)
	var ab5 := int(db().sektion(5).ab_level)
	assert_true(ab6 > 1 and ab5 > ab6)
	assert_eq(LagerAktionen.sektion_grund(_c(ab6 - 1), 6), "Ab Level %d" % ab6)
	assert_eq(LagerAktionen.sektion_grund(_c(ab6), 6), "")
	assert_eq(LagerAktionen.sektion_grund(_c(ab5 - 1), 5), "Ab Level %d" % ab5)
	assert_eq(LagerAktionen.sektion_grund(_c(ab5), 5), "")
	assert_eq(LagerAktionen.aufbruch_grund(_c(ab6), 6), "")
	assert_true(LagerAktionen.aufbruch_grund(_c(ab6 - 1), 6) != "")

func test_inner_sections_stay_closed() -> void:
	for nr in [4, 3, 2, 1]:
		assert_eq(LagerAktionen.sektion_grund(_c(60), nr), "Noch nicht erreichbar")

func test_level_up_names_new_section() -> void:
	var ab6 := int(db().sektion(6).ab_level)
	var neu: Array = load("res://scenes/main.gd").neu_durch_aufstieg(ab6 - 1, ab6)
	var text := "\n".join(neu)
	assert_true(text.contains("06 Kaltwasser"), text)
	assert_false("\n".join(load("res://scenes/main.gd").neu_durch_aufstieg(ab6, ab6 + 1)).contains("Sektion"))

func test_first_visit_gives_discovery_xp_scaled_by_section() -> void:
	var c := _c(3)
	var r := SchrittRegeln.start(c, 6, 1)
	assert_eq(r.xp, 26, "20 x 1,3")
	var r2 := SchrittRegeln.start(c, 6, 2)
	assert_eq(r2.xp, 0)

# ---------- Daten ----------

func test_every_section_file_is_consistent() -> void:
	var orte := {}
	for o in db().tabelle("orte"):
		orte[o.id] = o
	var tabellen: Dictionary = db().tabelle("beute")
	var texte: Dictionary = db().tabelle("texte")
	for nr in [7, 6, 5]:
		var s: Dictionary = db().sektion(nr)
		assert_eq(int(s.nr), nr)
		assert_true(float(s.xp_faktor) >= 1.0 and int(s.ab_level) >= 1)
		for id in s.orte:
			assert_true(orte.has(id), "%d: Ort %s" % [nr, id])
			assert_true(tabellen.has(str(orte[id].beute_tabelle)), "%s: Tabelle" % id)
			for g in orte[id].gegner:
				assert_false(db().gegner(str(g)).is_empty(), "%s: Gegner %s" % [id, g])
		for g in s.gegner:
			var d: Dictionary = db().gegner(str(g))
			assert_false(d.is_empty(), "%d: Gegner %s" % [nr, g])
			assert_true(tabellen.has(str(d.beute_tabelle)), "%s: Beutetabelle" % g)
		for art in ["fund", "versteck", "kleinfund"]:
			assert_true(tabellen.has(str(s.get("tabellen", {}).get(art, art))), "%d: %s" % [nr, art])
		for w in s.wetter:
			assert_true(texte.has("wetter_" + str(w)), "Wettertext %s" % w)
	assert_eq((db().sektion(6).orte as Array).size(), 7)
	assert_eq((db().sektion(5).orte as Array).size(), 8)

func test_loot_tables_reference_real_items() -> void:
	var b: Dictionary = db().tabelle("beute")
	for k in b:
		for e in b[k].eintraege:
			assert_true(db().has_item(str(e.id)), "%s: %s" % [k, e.id])
			assert_true(int(e.n[0]) >= 1 and int(e.n[1]) >= int(e.n[0]), "%s: %s" % [k, e.id])
			assert_true(int(e.n[1]) <= int(db().item(str(e.id)).get("stapel", 1)), "%s: %s passt in einen Stapel" % [k, e.id])

func test_special_events_per_section() -> void:
	var zahl := {}
	var tabellen: Dictionary = db().tabelle("beute")
	for e in db().tabelle("ereignisse").besonders:
		zahl[int(e.sektion)] = int(zahl.get(int(e.sektion), 0)) + 1
		assert_true((e.optionen as Array).size() >= 2, e.id)
		var ohne_bedingung := false
		for o in e.optionen:
			if o.braucht == null:
				ohne_bedingung = true
			else:
				assert_true(db().has_item(str(o.braucht[0])), e.id)
			for erg in o.ergebnisse:
				var w: Dictionary = erg.wirkung
				for g in w.get("kampf", []):
					assert_false(db().gegner(str(g)).is_empty(), "%s: %s" % [e.id, g])
				assert_true((w.get("kampf", []) as Array).size() <= Kampf.MAX_GEGNER, e.id)
				for t in [w.get("beute_tabelle", ""), w.get("danach_tabelle", "")]:
					assert_true(str(t) == "" or tabellen.has(str(t)), "%s: %s" % [e.id, t])
				for it in w.get("items", []):
					assert_true(db().has_item(str(it[0])), "%s: %s" % [e.id, it[0]])
				if w.has("schaden"):
					assert_true(str(o.risiko) != "", "%s: Schaden braucht eine sichtbare Warnung" % e.id)
		assert_true(ohne_bedingung, "%s: eine Option geht immer" % e.id)
	assert_eq(int(zahl.get(6, 0)), 6)
	assert_eq(int(zahl.get(5, 0)), 7)

## Jede Option jedes neuen Ereignisses mit vielen Wuerfen durchspielen: nie ein kaputter Zustand.
func test_every_option_of_every_new_event_plays_through() -> void:
	for e in db().tabelle("ereignisse").besonders:
		if not NEU.has(int(e.sektion)):
			continue
		for o in e.optionen:
			for seed in 25:
				var c := _c(8)
				c.inventar.rucksack = ItemStack.make("grosser_rucksack")
				if o.braucht != null:
					c.inventar.add(str(o.braucht[0]), int(o.braucht[1]) + 2)
				var r := SchrittRegeln.start(c, int(e.sektion), seed)
				EreignisRegeln.besonders(r, c, str(e.id))
				assert_eq(str(r.offen.typ), "besonders")
				EreignisRegeln.waehle(r, c, str(o.id))
				var ok := r.beendet != "" or not r.kampf.is_empty() or r.offen.is_empty() or str(r.offen.get("typ", "")) == "beute"
				assert_true(ok, "%s/%s Seed %d: %s" % [e.id, o.id, seed, r.offen])
				var back := Spielstand.entpacke(JSON.parse_string(JSON.stringify(Spielstand.packe(c, r))))
				assert_true(bool(back.ok), "%s/%s: %s" % [e.id, o.id, back.grund])
				for z in r.log:
					assert_false(z.contains("{") or z.contains("<null>"), z)

func test_paying_trader_event_takes_cash() -> void:
	var c := _c(6)
	c.inventar.add("bargeld", 100)
	var r := SchrittRegeln.start(c, 5, 1)
	EreignisRegeln.besonders(r, c, "munitionshaendler")
	EreignisRegeln.waehle(r, c, "kaufen")
	assert_eq(c.inventar.count_of("bargeld"), 40)
	EreignisRegeln.nimm_alles(r, c)
	assert_eq(c.inventar.count_of("muni_762"), 20)
	var arm := _c(6)
	var r2 := SchrittRegeln.start(arm, 5, 1)
	EreignisRegeln.besonders(r2, arm, "munitionshaendler")
	for o in r2.offen.optionen:
		if o.id == "kaufen":
			assert_false(bool(o.aktiv), "ohne Geld nicht wählbar")

func test_equipped_crowbar_counts_for_events() -> void:
	var c := _c(3)
	c.inventar.nahkampf = ItemStack.make("brecheisen")
	var r := SchrittRegeln.start(c, 6, 1)
	EreignisRegeln.besonders(r, c, "kellerfenster")
	for o in r.offen.optionen:
		if o.id == "aufbrechen":
			assert_true(bool(o.aktiv))

# ---------- Gegnerregeln ----------

func test_group_enemy_spawns_within_bounds() -> void:
	var gesehen := {}
	for seed in 200:
		var r := SchrittRegeln.start(_c(6), 5, seed)
		var liste := EreignisRegeln._gegner_aus({"bandit": 1}, r)
		gesehen[liste.size()] = true
		assert_true(liste.size() >= 2 and liste.size() <= Kampf.MAX_GEGNER)
	assert_true(gesehen.has(2) and gesehen.has(3))

func test_ambusher_opens_with_ambush_and_wachsam_prevents_first_strike() -> void:
	var ueberfaelle := 0
	for seed in 300:
		var c := _c(6)
		c.werte.leben = 60.0
		var r := SchrittRegeln.start(c, 5, seed)
		r.sektion = 7   # nur Scharfschuetzen: eigene Gewichte ueber eine Kopie der Daten gibt es nicht, also direkt:
		Kampf.beginne(r, c, ["scharfschuetze"], r.rng.chance(float(db().gegner("scharfschuetze").hinterhalt)))
		if (r.kampf.log as Array).any(func(z: String) -> bool: return z.contains("Überfall")):
			ueberfaelle += 1
			assert_true(c.werte.leben >= 30.0 - 0.001, "Erstschlag nimmt höchstens die Hälfte")
	assert_between(ueberfaelle, 170, 250)
	for seed in 100:
		var w := _c(6, {"wachsam": 2})
		w.werte.leben = 60.0
		var r := SchrittRegeln.start(w, 5, seed)
		Kampf.beginne(r, w, ["scharfschuetze"], true)
		assert_almost_eq(w.werte.leben, 60.0)
		assert_false(r.kampf.is_empty())

func test_ambush_comes_from_encounter_roll() -> void:
	var ueberfall := 0
	var kaempfe := 0
	for seed in 3000:
		var c := _c(6)
		var r := SchrittRegeln.start(c, 5, seed)
		EreignisRegeln.beginne("gegner", r, c)
		if r.kampf.is_empty():
			continue
		kaempfe += 1
		var schuetze := false
		for g in r.kampf.gegner:
			schuetze = schuetze or g.id == "scharfschuetze"
		var war_ueberfall: bool = (r.kampf.log as Array).any(func(z: String) -> bool: return z.contains("Überfall"))
		if war_ueberfall:
			ueberfall += 1
			assert_true(schuetze, "nur Gegner mit Hinterhalt überfallen")
	assert_true(kaempfe > 2500)
	assert_true(ueberfall > 60, str(ueberfall))

func test_section_tables_are_used() -> void:
	var c := _c(3)
	c.inventar.stapel.clear()
	var eigene := 0
	for seed in 300:
		var r := SchrittRegeln.start(c, 6, seed)
		EreignisRegeln.beginne("fund", r, c)
		for sd in r.offen.get("beute", []):
			if ["fischkonserve", "kabel", "ersatzteile", "energieriegel", "elektronik", "regenjacke", "rohrzange"].has(str(sd.id)):
				eigene += 1
	assert_true(eigene > 60, "Kaltwasser-Funde kommen aus der eigenen Tabelle: %d" % eigene)

func test_fog_cools_a_little_and_has_texts() -> void:
	var c := _c(3)
	var r := SchrittRegeln.start(c, 6, 1)
	c.minuten = 12 * 60
	r.wetter = "klar"
	var klar := SchrittRegeln.ziel_waerme(r, c)
	r.wetter = "nebel"
	assert_almost_eq(SchrittRegeln.ziel_waerme(r, c), klar + SchrittRegeln.WAERME_NEBEL)
	assert_true(Texte.zufall_sektion("nichts_nebel", 6, r.rng) != "")
	assert_true(Texte.zufall_sektion("nichts_nebel", 5, r.rng) != "", "Rückfall auf den allgemeinen Text")

func test_save_with_raid_in_new_sections_loads() -> void:
	for nr in NEU:
		var c := _c(8)
		var r := SchrittRegeln.start(c, nr, 3)
		for i in 12:
			if r.offen.is_empty() and r.kampf.is_empty() and r.beendet == "":
				SchrittRegeln.weiter(r, c)
		var e := Spielstand.entpacke(JSON.parse_string(JSON.stringify(Spielstand.packe(c, r))))
		assert_true(bool(e.ok), "%d: %s" % [nr, e.grund])
		assert_eq((e.raid as Raid).sektion, nr)

func test_texts_resolve_in_new_sections() -> void:
	for nr in NEU:
		for seed in 8:
			var c := _c(8)
			var r := SchrittRegeln.start(c, nr, seed)
			assert_true(r.log[0].contains("Kaltwasser") or r.log[0].contains("Stellwerk"), r.log[0])
			for i in 150:
				c.werte = Werte.new()
				r.offen = {}
				r.kampf = {}
				SchrittRegeln.weiter(r, c)
				for z in r.log:
					assert_false(z.contains("{") or z.contains("}") or z.contains("<null>") or z.strip_edges() == "", z)

# ---------- Simulation ----------

func _serie(sektion: int, bauer: Callable, tiefe: int, n: int) -> Dictionary:
	var heim := 0
	var wert := 0.0
	var xp := 0
	var gegner := {}
	var schlecht := []
	for i in n:
		var e := SimBot.spiele_mit(bauer.call(), sektion, tiefe, 7000 + i)
		if e.ende == "heim":
			heim += 1
			wert += float(e.wert)
			xp += int(e.xp)
		elif e.ende != "tot":
			schlecht.append("Seed %d: %s" % [i, e.ende])
		for id in e.gegner:
			gegner[id] = int(gegner.get(id, 0)) + int(e.gegner[id])
	return {"rate": heim / float(n), "wert": wert / maxf(heim, 1), "xp": xp / maxf(heim, 1), "gegner": gegner, "schlecht": schlecht}

func _stufe3() -> Charakter:
	return SimBot.charakter("streuner", 4, {"deckungssucher": 1, "zaeh": 1, "ruhige_hand": 1}, {"weste": "lederjacke"}, [["verband", 2], ["druckverband", 1], ["muni_9mm", 20]])

func _stufe6() -> Charakter:
	return SimBot.charakter("streuner", 8, {"deckungssucher": 2, "ruhige_hand": 2, "robuster_koerper": 1, "zaeh": 2},
		{"weste": "schutzweste_leicht", "helm": "bauhelm", "rucksack": "wanderrucksack", "waffe": "doppelflinte"},
		[["verband", 3], ["druckverband", 2], ["schmerzmittel", 2], ["muni_schrot", 20], ["fischkonserve", 1], ["wasser", 1]])

func test_sim_kaltwasser() -> void:
	var s := _serie(6, _stufe3, 10, 300)
	var kaiser := _serie(7, _stufe3, 10, 300)
	var alle := 0
	for id in s.gegner:
		alle += int(s.gegner[id])
	var selten := int(s.gegner.get("infizierter", 0)) + int(s.gegner.get("sumpflaeufer", 0))
	print("  Sim Kaltwasser Level 4, Tiefe 10: Heimkehr %.2f (Kaiserfeld %.2f), Beutewert %.0f (Kaiserfeld %.0f), Erfahrung %.0f (Kaiserfeld %.0f), Infizierte+Mutanten %.0f %%" % [
		s.rate, kaiser.rate, s.wert, kaiser.wert, s.xp, kaiser.xp, 100.0 * selten / maxi(alle, 1)])
	assert_eq(s.schlecht, [])
	assert_between(s.rate, 0.70, 0.95)
	assert_true(s.rate < kaiser.rate, "Kaltwasser ist gefährlicher")
	assert_true(s.wert > kaiser.wert, "und lohnt sich mehr")
	assert_true(selten / float(maxi(alle, 1)) < 0.12)

func test_sim_stellwerk() -> void:
	var s := _serie(5, _stufe6, 10, 300)
	var frisch := _serie(5, func() -> Charakter: return SimBot.charakter("streuner", 1), 10, 300)
	var kalt := _serie(6, _stufe6, 10, 300)
	var gruppen := int(s.gegner.get("bandit", 0))
	print("  Sim Stellwerk Level 8, Tiefe 10: Heimkehr %.2f (Level 1: %.2f; Kaltwasser: %.2f), Beutewert %.0f (Kaltwasser %.0f), Erfahrung %.0f, Banditen %d" % [
		s.rate, frisch.rate, kalt.rate, s.wert, kalt.wert, s.xp, gruppen])
	assert_eq(s.schlecht, [])
	assert_between(s.rate, 0.60, 0.90)
	assert_true(frisch.rate < s.rate - 0.10, "ohne Level und Ausrüstung deutlich schlechter")
	assert_true(s.rate < kalt.rate)
	assert_true(s.wert > kalt.wert)
	assert_true(gruppen > 100)

func test_auto_fight_stays_safe_against_new_enemies() -> void:
	var ids := ["pluenderer_bewaffnet", "bewohner", "sumpflaeufer", "bandit", "werkschutz", "scharfschuetze", "infizierter"]
	var w := Rng.new(5)
	var stopps := 0
	for seed in 2000:
		var c := _stufe6() if seed % 2 == 0 else _stufe3()
		c.werte.leben = float(w.randi_range(15, int(c.werte.max_leben())))
		var r := SchrittRegeln.start(c, 5, seed)
		var gruppe := []
		for i in w.randi_range(1, 3):
			gruppe.append(w.pick(ids))
		Kampf.beginne(r, c, gruppe, w.chance(0.2))
		r.kampf.auto = true
		for runde in 200:
			if r.kampf.is_empty():
				break
			var res := AutoKampf.runde(r, c, w.randi_range(20, 80))
			assert_false(c.werte.tot(), "Tod im Auto-Modus, Seed %d" % seed)
			if str(res.stopp) != "":
				stopps += 1
				break
	assert_true(stopps > 300)
