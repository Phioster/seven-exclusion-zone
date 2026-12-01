extends TestCase

func _neu(seed := 1, paket := "streuner") -> Array:
	var c := Charakter.neu("T", paket, false)
	var r := SchrittRegeln.start(c, 7, seed)
	return [r, c]

func _opt(r: Raid, id: String) -> Dictionary:
	for o in r.offen.get("optionen", []):
		if o.id == id:
			return o
	return {}

func _fuelle(c: Charakter) -> void:
	while c.inventar.frei() > 0:
		c.inventar.stapel.append(ItemStack.make("werkzeugkasten"))

# --- Beute-Fenster ---

func test_find_opens_loot_window_and_take_moves_item() -> void:
	var a := _neu()
	var r: Raid = a[0]
	var c: Charakter = a[1]
	EreignisRegeln.beginne("fund", r, c)
	assert_eq(r.offen.typ, "beute")
	var n: int = r.offen.beute.size()
	assert_true(n >= 1)
	var id := str(r.offen.beute[0].id)
	var vorher := c.inventar.count_of(id)
	assert_true(EreignisRegeln.nimm(r, c, 0) > 0)
	assert_true(c.inventar.count_of(id) > vorher)
	assert_eq(r.offen.beute.size(), n - 1)
	assert_eq(r.xp, 1)

func test_take_into_full_inventory_keeps_item_in_window() -> void:
	var a := _neu()
	var r: Raid = a[0]
	var c: Charakter = a[1]
	_fuelle(c)
	var b: Array[ItemStack] = [ItemStack.make("armbanduhr")]
	r.offen = EreignisRegeln.beute_fenster("Test", "", b)
	assert_eq(EreignisRegeln.nimm(r, c, 0), 0)
	assert_eq(r.offen.beute.size(), 1)
	assert_eq(c.inventar.count_of("armbanduhr"), 0)

func test_partial_take_reports_amount_and_keeps_rest() -> void:
	var a := _neu()
	var r: Raid = a[0]
	var c: Charakter = a[1]
	c.inventar.stapel.clear()
	c.inventar.add("verband", 3)
	_fuelle(c)
	var b: Array[ItemStack] = [ItemStack.make("verband", 4)]
	r.offen = EreignisRegeln.beute_fenster("Test", "", b)
	assert_eq(EreignisRegeln.nimm(r, c, 0), 2)
	assert_eq(int(r.offen.beute[0].n), 2)
	assert_eq(c.inventar.count_of("verband"), 5)

func test_take_keeps_weapon_state() -> void:
	var a := _neu()
	var r: Raid = a[0]
	var c: Charakter = a[1]
	var w := ItemStack.make("doppelflinte", 1, false, 44.0)
	w.geladen = 2
	w.geladen_gefunden = 2
	var b: Array[ItemStack] = [w]
	r.offen = EreignisRegeln.beute_fenster("Test", "", b)
	assert_eq(EreignisRegeln.nimm(r, c, 0), 1)
	var s := c.inventar.stapel[-1]
	assert_eq(s.id, "doppelflinte")
	assert_eq(s.n, 1)
	assert_eq(c.inventar.count_of("doppelflinte"), 1)
	assert_almost_eq(s.zustand, 44.0)
	assert_eq(s.geladen, 2)
	assert_false(s.gebracht)

func test_take_all_returns_rest_count_and_closes_when_empty() -> void:
	var a := _neu()
	var r: Raid = a[0]
	var c: Charakter = a[1]
	var b: Array[ItemStack] = [ItemStack.make("armbanduhr"), ItemStack.make("verband", 2)]
	r.offen = EreignisRegeln.beute_fenster("Test", "", b)
	assert_eq(EreignisRegeln.nimm_alles(r, c), 0)
	assert_true(r.offen.is_empty(), "leeres Fenster schliesst sich")
	_fuelle(c)
	var b2: Array[ItemStack] = [ItemStack.make("armbanduhr"), ItemStack.make("silberbesteck")]
	r.offen = EreignisRegeln.beute_fenster("Test", "", b2)
	assert_eq(EreignisRegeln.nimm_alles(r, c), 2)
	assert_eq(r.offen.typ, "beute")

func test_drop_in_window_adds_to_loot_and_can_be_taken_back() -> void:
	var a := _neu()
	var r: Raid = a[0]
	var c: Charakter = a[1]
	var b: Array[ItemStack] = [ItemStack.make("armbanduhr")]
	r.offen = EreignisRegeln.beute_fenster("Test", "", b)
	var n := c.inventar.stapel.size()
	var id := c.inventar.stapel[0].id
	EreignisRegeln.lege_ab(r, c, 0)
	assert_eq(c.inventar.stapel.size(), n - 1)
	assert_eq(r.offen.beute.size(), 2)
	assert_eq(str(r.offen.beute[1].id), id)
	assert_true(bool(r.offen.beute[1].b), "mitgebracht bleibt mitgebracht")
	assert_true(EreignisRegeln.nimm(r, c, 1) > 0)
	assert_eq(c.inventar.stapel.size(), n)

func test_throw_away_without_window() -> void:
	var a := _neu()
	var r: Raid = a[0]
	var c: Charakter = a[1]
	var n := c.inventar.stapel.size()
	EreignisRegeln.lege_ab(r, c, 0)
	assert_eq(c.inventar.stapel.size(), n - 1)
	assert_eq(r.offen.typ, "beute", "Weggeworfenes liegt erst einmal am Boden")
	EreignisRegeln.beute_schliessen(r)
	assert_true(r.offen.is_empty())

# --- Versteck ---

func test_open_cache_gives_loot_and_xp() -> void:
	var a := _neu()
	var r: Raid = a[0]
	EreignisRegeln.versteck(r, a[1], "offen")
	assert_eq(r.offen.typ, "beute")
	assert_eq(r.xp, 2)

func test_locked_cache_pick_success_and_failure_consumes_pick() -> void:
	var auf := 0
	for seed in 300:
		var a := _neu(seed)
		var r: Raid = a[0]
		var c: Charakter = a[1]
		c.inventar.add("dietrich", 1)
		EreignisRegeln.versteck(r, c, "verschlossen")
		assert_eq(r.offen.typ, "versteck")
		assert_true(str(_opt(r, "dietrich").text).contains("60"))
		EreignisRegeln.waehle(r, c, "dietrich")
		if str(r.offen.get("typ", "")) == "beute":
			auf += 1
			assert_eq(c.inventar.count_of("dietrich"), 1, "bei Erfolg bleibt der Dietrich")
		else:
			assert_eq(c.inventar.count_of("dietrich"), 0)
			assert_eq(r.offen.typ, "versteck", "noch verschlossen, andere Optionen bleiben")
			assert_false(bool(_opt(r, "dietrich").aktiv))
	assert_between(auf / 300.0, 0.50, 0.70)

func test_lock_bonus_for_pluenderer() -> void:
	var a := _neu(1, "pluenderer")
	EreignisRegeln.versteck(a[0], a[1], "verschlossen")
	assert_true(str(_opt(a[0], "dietrich").text).contains("80"))
	assert_true(bool(_opt(a[0], "aufbrechen").aktiv), "hat ein Brecheisen")

func test_pick_and_pry_inactive_without_tools() -> void:
	var a := _neu()
	EreignisRegeln.versteck(a[0], a[1], "verschlossen")
	assert_false(bool(_opt(a[0], "dietrich").aktiv))
	assert_false(bool(_opt(a[0], "aufbrechen").aktiv))
	assert_true(bool(_opt(a[0], "lassen").aktiv))
	EreignisRegeln.waehle(a[0], a[1], "dietrich")
	assert_eq((a[0] as Raid).offen.typ, "versteck", "inaktive Option tut nichts")
	EreignisRegeln.waehle(a[0], a[1], "lassen")
	assert_true((a[0] as Raid).offen.is_empty())

func test_pry_open_always_works_and_may_attract() -> void:
	var kampf := 0
	for seed in 300:
		var a := _neu(seed, "pluenderer")
		var r: Raid = a[0]
		EreignisRegeln.versteck(r, a[1], "verschlossen")
		assert_true(str(_opt(r, "aufbrechen").risiko) != "")
		EreignisRegeln.waehle(r, a[1], "aufbrechen")
		if not r.kampf.is_empty():
			kampf += 1
			assert_true((r.kampf.get("danach", []) as Array).size() >= 1, "Beute wartet nach dem Kampf")
		else:
			assert_eq(r.offen.typ, "beute")
	assert_between(kampf / 300.0, 0.20, 0.40)

func test_unnoticed_trap_leaves_1_hp_then_opens() -> void:
	var a := _neu()
	var r: Raid = a[0]
	var c: Charakter = a[1]
	c.werte.leben = 5.0
	EreignisRegeln.versteck(r, c, "falle_unbemerkt")
	assert_almost_eq(c.werte.leben, 1.0)
	assert_eq(r.beendet, "")
	assert_eq(r.offen.typ, "beute")

func test_noticed_trap_offers_choice_with_risk() -> void:
	var verletzt := 0
	for seed in 300:
		var a := _neu(seed)
		var r: Raid = a[0]
		var c: Charakter = a[1]
		EreignisRegeln.versteck(r, c, "falle_bemerkt")
		assert_true(str(_opt(r, "entschaerfen").risiko) != "")
		EreignisRegeln.waehle(r, c, "entschaerfen")
		assert_eq(r.offen.typ, "beute")
		if c.werte.leben < 100.0:
			verletzt += 1
	assert_between(verletzt / 300.0, 0.20, 0.40)

# --- Ort ---

func test_place_search_costs_30_min_no_depth_change() -> void:
	for seed in 40:
		var a := _neu(seed)
		var r: Raid = a[0]
		var c: Charakter = a[1]
		r.tiefe = 4
		EreignisRegeln.ort(r, c, "zechenhof")
		assert_eq(r.offen.titel, "Alter Zechenhof")
		EreignisRegeln.waehle(r, c, "durchsuchen")
		assert_eq(c.minuten, 510)
		assert_eq(r.tiefe, 4)
		assert_true(c.werte.hunger < 98.0)
		assert_eq(r.xp, 3 + int(Erfahrung.ERSTES_MAL.ort), "Durchsuchen plus erster Besuch")
		if r.kampf.is_empty():
			assert_eq(r.offen.typ, "beute")
			assert_true(r.offen.beute.size() >= 2)
		else:
			assert_true((r.kampf.get("danach", []) as Array).size() >= 2)

func test_place_uses_its_own_loot_table() -> void:
	var erlaubt := {}
	for e in db().tabelle("beute")["ort_kleingarten"].eintraege:
		erlaubt[e.id] = true
	for seed in 60:
		var a := _neu(seed)
		var r: Raid = a[0]
		EreignisRegeln.ort(r, a[1], "kleingarten")
		EreignisRegeln.waehle(r, a[1], "durchsuchen")
		var liste: Array = r.offen.get("beute", []) if r.kampf.is_empty() else r.kampf.get("danach", [])
		for s in liste:
			assert_true(erlaubt.has(s.id), s.id)

func test_place_can_be_skipped() -> void:
	var a := _neu()
	EreignisRegeln.ort(a[0], a[1], "dorfkern")
	EreignisRegeln.waehle(a[0], a[1], "weiter")
	assert_true((a[0] as Raid).offen.is_empty())
	assert_eq((a[1] as Charakter).minuten, 480)

func test_all_six_places_exist() -> void:
	for id in db().sektion(7).orte:
		var a := _neu()
		EreignisRegeln.ort(a[0], a[1], id)
		assert_eq((a[0] as Raid).offen.typ, "ort", id)
		assert_true(str((a[0] as Raid).offen.text).length() > 20, id)

func test_loot_after_fight_is_merged_into_victory_loot() -> void:
	var a := _neu()
	var r: Raid = a[0]
	var c: Charakter = a[1]
	Kampf.beginne(r, c, ["hund"])
	r.kampf["danach"] = [ItemStack.make("silberbesteck").to_dict()]
	r.kampf.gegner[0].leben = 0.1
	var res := ""
	for i in 40:
		c.inventar.waffe.geladen = 8
		res = Kampf.tue(r, c, "schuss_koerper")
		if res == "sieg":
			break
	assert_eq(res, "sieg")
	var ids := []
	for s in r.offen.beute:
		ids.append(s.id)
	assert_true(ids.has("silberbesteck"))

# --- Ueberlebender ---

func test_survivor_trade_swaps_items_and_requires_wanted_item() -> void:
	var a := _neu()
	var r: Raid = a[0]
	var c: Charakter = a[1]
	EreignisRegeln.ueberlebender(r, c, false, 0, -1)   # gibt Wasser, will Dosenbohnen
	assert_true(bool(_opt(r, "tauschen").aktiv))
	assert_true(_opt(r, "helfen").is_empty(), "braucht nichts")
	EreignisRegeln.waehle(r, c, "tauschen")
	assert_eq(c.inventar.count_of("dosenbohnen"), 0)
	assert_eq(c.inventar.count_of("wasser"), 2)
	assert_true(r.offen.is_empty())
	EreignisRegeln.ueberlebender(r, c, false, 0, -1)
	assert_false(bool(_opt(r, "tauschen").aktiv), "keine Bohnen mehr")

func test_survivor_help_gives_karma() -> void:
	var a := _neu()
	var r: Raid = a[0]
	var c: Charakter = a[1]
	EreignisRegeln.ueberlebender(r, c, false, 0, 1)    # braucht einen Verband
	assert_true(bool(_opt(r, "helfen").aktiv))
	EreignisRegeln.waehle(r, c, "helfen")
	assert_eq(c.karma, 2)
	assert_eq(c.inventar.count_of("verband"), 1)

func test_rob_starts_fight_and_costs_karma() -> void:
	var a := _neu()
	var r: Raid = a[0]
	var c: Charakter = a[1]
	EreignisRegeln.ueberlebender(r, c, false, 0, -1)
	assert_true(str(_opt(r, "ueberfallen").risiko) != "")
	EreignisRegeln.waehle(r, c, "ueberfallen")
	assert_eq(c.karma, -3)
	assert_false(r.kampf.is_empty())

func test_hostile_survivor_starts_fight() -> void:
	var a := _neu()
	EreignisRegeln.ueberlebender(a[0], a[1], true, 0, -1)
	assert_false((a[0] as Raid).kampf.is_empty())

func test_survivor_walk_on() -> void:
	var a := _neu()
	EreignisRegeln.ueberlebender(a[0], a[1], false, 0, -1)
	EreignisRegeln.waehle(a[0], a[1], "weiter")
	assert_true((a[0] as Raid).offen.is_empty())
	assert_eq((a[1] as Charakter).karma, 0)

# --- Anomalie und Strahlung ---

func test_anomaly_shows_risk_text_and_walk_through_can_kill() -> void:
	var tot := 0
	var verletzt := 0
	for seed in 300:
		var a := _neu(seed)
		var r: Raid = a[0]
		var c: Charakter = a[1]
		c.werte.leben = 15.0
		EreignisRegeln.beginne("anomalie", r, c)
		assert_true(str(_opt(r, "durchgehen").risiko) != "")
		EreignisRegeln.waehle(r, c, "durchgehen")
		if r.beendet == "tot":
			tot += 1
		elif c.werte.leben < 15.0:
			verletzt += 1
		assert_true(r.offen.is_empty())
	assert_between(tot / 300.0, 0.30, 0.50)
	assert_eq(verletzt, 0, "20 Schaden bei 15 Leben ist immer toedlich")

func test_anomaly_detour_costs_20_min() -> void:
	var a := _neu()
	EreignisRegeln.beginne("anomalie", a[0], a[1])
	EreignisRegeln.waehle(a[0], a[1], "umgehen")
	assert_eq((a[1] as Charakter).minuten, 500)
	assert_almost_eq((a[1] as Charakter).werte.leben, 100.0)

func test_radiation_field_halved_for_forscher() -> void:
	var a := _neu()
	EreignisRegeln.beginne("strahlung", a[0], a[1])
	assert_true(str(_opt(a[0], "durchgehen").risiko).contains("15"))
	EreignisRegeln.waehle(a[0], a[1], "durchgehen")
	assert_almost_eq((a[1] as Charakter).werte.strahlung, 15.0)
	var f := _neu(1, "forscher")
	EreignisRegeln.beginne("strahlung", f[0], f[1])
	EreignisRegeln.waehle(f[0], f[1], "durchgehen")
	assert_almost_eq((f[1] as Charakter).werte.strahlung, 7.5)
	var u := _neu()
	EreignisRegeln.beginne("strahlung", u[0], u[1])
	EreignisRegeln.waehle(u[0], u[1], "umgehen")
	assert_eq((u[1] as Charakter).minuten, 510)
	assert_almost_eq((u[1] as Charakter).werte.strahlung, 0.0)

# --- Besondere Ereignisse ---

func test_six_special_events_exist_and_resolve() -> void:
	var liste: Array = (db().tabelle("ereignisse").besonders as Array).filter(func(x: Dictionary) -> bool: return int(x.sektion) == 7)
	assert_eq(liste.size(), 6)
	for e in liste:
		for o in e.optionen:
			for seed in 50:
				var a := _neu(seed)
				var r: Raid = a[0]
				var c: Charakter = a[1]
				c.inventar.add("schrott", 3)
				c.inventar.add("dosenwurst", 1)
				EreignisRegeln.besonders(r, c, e.id)
				assert_eq(r.offen.typ, "besonders")
				assert_true(bool(_opt(r, o.id).aktiv), "%s/%s" % [e.id, o.id])
				EreignisRegeln.waehle(r, c, o.id)
				var typ := str(r.offen.get("typ", ""))
				assert_true(typ == "" or typ == "beute", "%s/%s -> %s" % [e.id, o.id, typ])
				assert_eq(r.beendet, "")

func test_special_option_needing_item_is_inactive_without_it() -> void:
	var a := _neu()
	EreignisRegeln.besonders(a[0], a[1], "mechaniker")
	assert_false(bool(_opt(a[0], "tauschen").aktiv))
	(a[1] as Charakter).inventar.add("schrott", 3)
	EreignisRegeln.besonders(a[0], a[1], "mechaniker")
	assert_true(bool(_opt(a[0], "tauschen").aktiv))
	EreignisRegeln.waehle(a[0], a[1], "tauschen")
	assert_eq((a[1] as Charakter).inventar.count_of("schrott"), 0)
	assert_eq((a[0] as Raid).offen.typ, "beute")

func test_mailbox_gives_document() -> void:
	var a := _neu()
	EreignisRegeln.besonders(a[0], a[1], "briefkasten")
	EreignisRegeln.waehle(a[0], a[1], "oeffnen")
	assert_eq(str((a[0] as Raid).offen.beute[0].id), "dok_brief")

func test_special_waiting_costs_time() -> void:
	var a := _neu()
	EreignisRegeln.besonders(a[0], a[1], "streit")
	EreignisRegeln.waehle(a[0], a[1], "abwarten")
	assert_eq((a[1] as Charakter).minuten, 500)

func test_every_data_option_that_can_hurt_has_risk_text() -> void:
	for e in db().tabelle("ereignisse").besonders:
		for o in e.optionen:
			var gefaehrlich := false
			for erg in o.ergebnisse:
				if erg.wirkung.has("kampf") or erg.wirkung.has("schaden"):
					gefaehrlich = true
			if gefaehrlich:
				assert_true(str(o.risiko) != "", "%s/%s" % [e.id, o.id])

func test_random_begin_covers_all_types_without_error() -> void:
	for typ in ["fund", "versteck", "ort", "gegner", "ueberlebender", "anomalie", "strahlung", "besonders", "ueberfall"]:
		for seed in 40:
			var a := _neu(seed)
			var r: Raid = a[0]
			EreignisRegeln.beginne(typ, r, a[1])
			assert_true(not r.offen.is_empty() or not r.kampf.is_empty(), typ)
			if not r.offen.is_empty() and r.offen.typ != "beute":
				assert_true(str(r.offen.titel) != "" and str(r.offen.text) != "", typ)
				assert_true((r.offen.optionen as Array).size() >= 2, typ)

func test_time_cost_option_warns_when_lethal() -> void:
	var a := _neu()
	var c: Charakter = a[1]
	c.werte.leben = 4.0
	c.werte.setze("blutung_schwer")
	EreignisRegeln.ort(a[0], c, "dorfkern")
	assert_true(str(_opt(a[0], "durchsuchen").risiko).contains("nicht überleben"))

# --- Anzeigefeld fuer den Schauplatz (nur fuers Bild, keine Regel) ---

func test_place_event_sets_display_place() -> void:
	var a := _neu()
	var r: Raid = a[0]
	assert_eq(r.ort_bild, "")
	EreignisRegeln.ort(r, a[1], "zechenhof")
	assert_eq(r.ort_bild, "zechenhof")

func test_display_place_survives_choice_and_fight() -> void:
	for seed in 20:
		var a := _neu(seed)
		var r: Raid = a[0]
		EreignisRegeln.ort(r, a[1], "dorfkern")
		EreignisRegeln.waehle(r, a[1], "durchsuchen")
		assert_eq(r.ort_bild, "dorfkern", "seed %d" % seed)

func test_next_step_clears_display_place() -> void:
	for seed in 40:
		var a := _neu(seed)
		var r: Raid = a[0]
		r.ort_bild = "dorfkern"
		SchrittRegeln.weiter(r, a[1])
		if str(r.offen.get("typ", "")) == "ort":
			assert_eq(r.ort_bild, str(r.offen.daten.ort), "seed %d" % seed)
		else:
			assert_eq(r.ort_bild, "", "seed %d" % seed)

func test_display_place_changes_no_roll() -> void:
	for seed in 40:
		var a := _neu(seed)
		var b := _neu(seed)
		(b[0] as Raid).ort_bild = "zechenhof"
		SchrittRegeln.weiter(a[0], a[1])
		SchrittRegeln.weiter(b[0], b[1])
		assert_eq(JSON.stringify((a[0] as Raid).rng.to_dict()), JSON.stringify((b[0] as Raid).rng.to_dict()), "seed %d" % seed)
		assert_eq(JSON.stringify((a[0] as Raid).offen), JSON.stringify((b[0] as Raid).offen), "seed %d" % seed)
