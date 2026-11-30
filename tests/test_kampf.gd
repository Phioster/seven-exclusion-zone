extends TestCase

func _neu(seed := 1, gegner := ["pluenderer"], paket := "streuner") -> Array:
	var c := Charakter.neu("T", paket, false)
	var r := SchrittRegeln.start(c, 7, seed)
	Kampf.beginne(r, c, gegner)
	return [r, c]

func _zaeh(r: Raid) -> void:
	for g in r.kampf.gegner:
		g.leben = 100000.0

func test_begin_sets_up_enemies() -> void:
	var a := _neu(1, ["hund", "pluenderer"])
	var r: Raid = a[0]
	assert_eq(r.kampf.gegner.size(), 2)
	assert_eq(r.kampf.gegner[0].id, "hund")
	assert_almost_eq(float(r.kampf.gegner[0].leben), 30.0)
	assert_false(SchrittRegeln.erlaubt(r, a[1]).weiter)

func test_body_shot_uses_ammo_and_can_damage() -> void:
	var treffer := 0
	for seed in 40:
		var a := _neu(seed)
		var r: Raid = a[0]
		var c: Charakter = a[1]
		_zaeh(r)
		Kampf.tue(r, c, "schuss_koerper")
		assert_eq(c.inventar.waffe.geladen, 6, "zwei Schuesse pro Runde")
		if float(r.kampf.gegner[0].leben) < 100000.0:
			treffer += 1
	assert_true(treffer > 20, str(treffer))

func test_head_shot_lower_chance_double_damage() -> void:
	var a := _neu()
	var c: Charakter = a[1]
	var k := Kampf.treffer_chance(c, c.inventar.waffe, false)
	assert_eq(k, 70)
	assert_eq(Kampf.treffer_chance(c, c.inventar.waffe, true), 45)
	assert_almost_eq(Kampf.schaden_basis(c.inventar.waffe, true), Kampf.schaden_basis(c.inventar.waffe, false) * 2.0)

func test_hit_chance_modifiers() -> void:
	var s := Charakter.neu("S", "soldat", false)
	assert_eq(Kampf.treffer_chance(s, s.inventar.waffe, false), 82)
	s.inventar.waffe.zustand = 0.0
	assert_eq(Kampf.treffer_chance(s, s.inventar.waffe, false), 67)
	s.werte.energie = 10.0
	assert_eq(Kampf.treffer_chance(s, s.inventar.waffe, false), 57)

func test_suppressor_quiet_and_weaker() -> void:
	var s := Charakter.neu("S", "schmuggler", false)
	var n := Charakter.neu("N", "streuner", false)
	assert_false(Kampf.ist_laut(s.inventar.waffe))
	assert_true(Kampf.ist_laut(n.inventar.waffe))
	assert_almost_eq(Kampf.schaden_basis(s.inventar.waffe, false), Kampf.schaden_basis(n.inventar.waffe, false) * 0.9)

func test_found_rounds_fired_first() -> void:
	var a := _neu()
	var r: Raid = a[0]
	var c: Charakter = a[1]
	_zaeh(r)
	c.inventar.waffe.geladen_gefunden = 3
	Kampf.tue(r, c, "schuss_koerper")
	assert_eq(c.inventar.waffe.geladen_gefunden, 1)
	Kampf.tue(r, c, "schuss_koerper")
	assert_eq(c.inventar.waffe.geladen_gefunden, 0)
	assert_eq(c.inventar.waffe.geladen, 4)

func test_no_jam_at_70_or_above() -> void:
	var a := _neu(2)
	var r: Raid = a[0]
	var c: Charakter = a[1]
	for i in 2000:
		_zaeh(r)
		c.werte = Werte.new()
		c.inventar.waffe.geladen = 8
		c.inventar.waffe.zustand = 70.0
		Kampf.tue(r, c, "schuss_koerper")
		assert_eq(c.inventar.waffe.geladen, 6)
		assert_false(bool(r.kampf.klemmt))

func test_jam_rate_capped_at_15_percent() -> void:
	var a := _neu(3)
	var r: Raid = a[0]
	var c: Charakter = a[1]
	var jams := 0
	for i in 4000:
		_zaeh(r)
		c.werte = Werte.new()
		c.inventar.waffe.geladen = 8
		c.inventar.waffe.zustand = 0.0
		Kampf.tue(r, c, "schuss_koerper")
		if bool(r.kampf.klemmt):
			jams += 1
			assert_eq(c.inventar.waffe.geladen, 8, "Ladehemmung verschiesst nichts")
	assert_between(jams / 4000.0, 0.11, 0.19)

func test_weapon_wears() -> void:
	var a := _neu()
	var r: Raid = a[0]
	var c: Charakter = a[1]
	_zaeh(r)
	Kampf.tue(r, c, "schuss_koerper")
	assert_almost_eq(c.inventar.waffe.zustand, 99.0)

func test_reload_takes_round_and_moves_ammo() -> void:
	var a := _neu()
	var r: Raid = a[0]
	var c: Charakter = a[1]
	_zaeh(r)
	c.inventar.waffe.geladen = 2
	c.inventar.add("muni_9mm", 3, false)
	var runde := int(r.kampf.runde)
	Kampf.tue(r, c, "nachladen")
	assert_eq(c.inventar.waffe.geladen, 8)
	assert_eq(c.inventar.waffe.geladen_gefunden, 3, "Gefundenes zuerst geladen")
	assert_eq(c.inventar.count_of("muni_9mm"), 21)
	assert_eq(int(r.kampf.runde), runde + 1)

func test_actions_availability() -> void:
	var a := _neu()
	var r: Raid = a[0]
	var c: Charakter = a[1]
	var ak := Kampf.aktionen(r, c)
	assert_true(ak.schuss_koerper.aktiv and ak.schuss_kopf.aktiv and ak.nahkampf.aktiv and ak.fliehen.aktiv)
	assert_false(ak.nachladen.aktiv, "Magazin voll")
	assert_eq(int(ak.schuss_koerper.chance), 70)
	assert_eq(int(ak.fliehen.chance), 50)
	c.inventar.waffe.geladen = 0
	ak = Kampf.aktionen(r, c)
	assert_false(ak.schuss_koerper.aktiv)
	assert_true(ak.nachladen.aktiv)
	c.inventar.remove("muni_9mm", 99)
	assert_false(Kampf.aktionen(r, c).nachladen.aktiv)
	assert_false(Kampf.hat_munition(c))

func test_inactive_action_does_nothing() -> void:
	var a := _neu()
	var r: Raid = a[0]
	var c: Charakter = a[1]
	var runde := int(r.kampf.runde)
	Kampf.tue(r, c, "nachladen")
	assert_eq(int(r.kampf.runde), runde)
	assert_almost_eq(c.werte.leben, 100.0)

func test_melee_needs_no_ammo_and_is_silent() -> void:
	var a := _neu(4)
	var r: Raid = a[0]
	var c: Charakter = a[1]
	c.inventar.waffe.geladen = 0
	for i in 600:
		_zaeh(r)
		c.werte = Werte.new()
		Kampf.tue(r, c, "nahkampf")
	assert_eq(r.kampf.gegner.size(), 1, "nie Verstaerkung")
	assert_true(c.inventar.nahkampf.zustand < 100.0)

func test_unarmed_melee_possible() -> void:
	var a := _neu(1, ["hund"], "schmuggler")
	var c: Charakter = a[1]
	assert_true(c.inventar.nahkampf == null)
	assert_true(Kampf.aktionen(a[0], c).nahkampf.aktiv)

func test_reinforcement_at_most_once_and_max_3() -> void:
	var a := _neu(6)
	var r: Raid = a[0]
	var c: Charakter = a[1]
	for i in 1500:
		_zaeh(r)
		c.werte = Werte.new()
		c.inventar.waffe.geladen = 8
		c.inventar.waffe.zustand = 100.0
		Kampf.tue(r, c, "schuss_koerper")
	assert_eq(r.kampf.gegner.size(), 2)
	assert_true(bool(r.kampf.verstaerkung))

func test_armor_reduces_damage_and_wears() -> void:
	var ohne := Charakter.neu("A", "streuner", false)
	ohne.inventar.weste = null
	var mit := Charakter.neu("B", "soldat", false)
	var r0 := SchrittRegeln.start(ohne, 7, 1)
	Kampf.beginne(r0, ohne, ["einzelgaenger"])
	var r1 := SchrittRegeln.start(mit, 7, 1)
	Kampf.beginne(r1, mit, ["einzelgaenger"])
	assert_almost_eq(Kampf.max_gegner_schaden(r0, ohne), 16.0)
	assert_almost_eq(Kampf.max_gegner_schaden(r1, mit), 16.0 * (1.0 - 0.33))
	for i in 30:
		Kampf.gegner_zug(r1, mit, false)
	assert_true(mit.inventar.weste.zustand < 100.0)

func test_flee_chance_formula() -> void:
	var a := _neu()
	assert_eq(Kampf.flucht_chance(a[0], a[1]), 50)
	var b := _neu(1, ["pluenderer", "pluenderer"])
	assert_eq(Kampf.flucht_chance(b[0], b[1]), 40)
	var s := _neu(1, ["pluenderer"], "schmuggler")
	assert_eq(Kampf.flucht_chance(s[0], s[1]), 65)
	var h := _neu(1, ["hund"])
	assert_eq(Kampf.flucht_chance(h[0], h[1]), 40)
	(a[1] as Charakter).werte.energie = 10.0
	assert_eq(Kampf.flucht_chance(a[0], a[1]), 40)
	(a[1] as Charakter).inventar.bonus_tragkraft = -20.0
	assert_eq(Kampf.flucht_chance(a[0], a[1]), 25)
	var viele := _neu(1, ["hund", "hund", "hund"])
	(viele[1] as Charakter).werte.energie = 10.0
	(viele[1] as Charakter).inventar.bonus_tragkraft = -20.0
	assert_eq(Kampf.flucht_chance(viele[0], viele[1]), 10)

func test_flee_outcomes() -> void:
	var geflohen := 0
	var getroffen := 0
	for seed in 200:
		var a := _neu(seed)
		var r: Raid = a[0]
		var c: Charakter = a[1]
		var res := Kampf.tue(r, c, "fliehen")
		if res == "flucht":
			geflohen += 1
			assert_true(r.kampf.is_empty())
			assert_true(r.offen.is_empty(), "keine Beute bei Flucht")
			assert_true(r.nach_kampf)
			assert_almost_eq(c.werte.leben, 100.0)
		else:
			assert_false(r.kampf.is_empty())
			if c.werte.leben < 100.0:
				getroffen += 1
	assert_between(geflohen / 200.0, 0.38, 0.62)
	assert_true(getroffen > 10)

func test_victory_opens_loot_and_sets_after_fight() -> void:
	var a := _neu(8)
	var r: Raid = a[0]
	var c: Charakter = a[1]
	r.kampf.gegner[0].leben = 0.5
	var res := ""
	for i in 30:
		c.inventar.waffe.geladen = 8
		res = Kampf.tue(r, c, "schuss_koerper")
		if res == "sieg":
			break
	assert_eq(res, "sieg")
	assert_true(r.kampf.is_empty())
	assert_true(r.nach_kampf)
	assert_eq(r.xp, 8 + int(Erfahrung.ERSTES_MAL.gegner))
	assert_eq(str(r.offen.get("typ", "")), "beute")
	assert_true((r.offen.beute as Array).size() >= 1)

func test_ambush_first_strike_leaves_1_hp() -> void:
	for seed in 60:
		var c := Charakter.neu("T", "streuner", false)
		c.werte.leben = 3.0
		var r := SchrittRegeln.start(c, 7, seed)
		Kampf.beginne(r, c, ["einzelgaenger", "einzelgaenger"], true)
		assert_true(c.werte.leben >= 1.0)
		assert_eq(r.beendet, "")

func test_player_death_ends_raid_dead() -> void:
	var a := _neu(9, ["einzelgaenger", "einzelgaenger", "einzelgaenger"])
	var r: Raid = a[0]
	var c: Charakter = a[1]
	c.werte.leben = 4.0
	var res := ""
	for i in 40:
		_zaeh(r)
		res = Kampf.tue(r, c, "nahkampf")
		if res == "tot":
			break
	assert_eq(res, "tot")
	assert_eq(r.beendet, "tot")
	assert_true(r.kampf.is_empty())

func test_max_enemy_damage_upper_bound() -> void:
	var a := _neu(10, ["hund", "pluenderer", "infizierter"], "soldat")
	var r: Raid = a[0]
	var c: Charakter = a[1]
	for i in 3000:
		c.werte.leben = 100.0
		var grenze := Kampf.max_gegner_schaden(r, c)
		Kampf.gegner_zug(r, c, true)
		assert_true(100.0 - c.werte.leben <= grenze + 0.001)

func test_enemy_hits_can_cause_bleeding_and_infected_sickness() -> void:
	var a := _neu(12, ["infizierter"])
	var r: Raid = a[0]
	var c: Charakter = a[1]
	var blut := false
	var krank := false
	for i in 400:
		c.werte = Werte.new()
		Kampf.gegner_zug(r, c, true)
		blut = blut or c.werte.blutet()
		krank = krank or c.werte.hat("krank")
	assert_true(blut and krank)

func test_item_use_in_fight_costs_round_and_useless_item_does_not() -> void:
	var a := _neu()
	var r: Raid = a[0]
	var c: Charakter = a[1]
	_zaeh(r)
	var idx := -1
	for i in c.inventar.stapel.size():
		if c.inventar.stapel[i].id == "verband":
			idx = i
	var runde := int(r.kampf.runde)
	Kampf.tue(r, c, "item", idx)
	assert_eq(int(r.kampf.runde), runde, "nutzloser Verband kostet nichts")
	assert_eq(c.inventar.count_of("verband"), 2)
	c.werte.setze("blutung_leicht")
	Kampf.tue(r, c, "item", idx)
	assert_eq(int(r.kampf.runde), runde + 1)
	assert_eq(c.inventar.count_of("verband"), 1)

func test_fight_state_roundtrip_continues_identically() -> void:
	var a := _neu(14, ["pluenderer", "hund"])
	var r: Raid = a[0]
	var c: Charakter = a[1]
	Kampf.tue(r, c, "schuss_koerper")
	Kampf.tue(r, c, "schuss_kopf")
	var r2 := Raid.from_dict(JSON.parse_string(JSON.stringify(r.to_dict())))
	var c2 := Charakter.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	Kampf.tue(r, c, "schuss_koerper")
	Kampf.tue(r2, c2, "schuss_koerper")
	assert_eq(JSON.stringify(r2.to_dict(), "", true), JSON.stringify(r.to_dict(), "", true))
	assert_eq(JSON.stringify(c2.to_dict(), "", true), JSON.stringify(c.to_dict(), "", true))
