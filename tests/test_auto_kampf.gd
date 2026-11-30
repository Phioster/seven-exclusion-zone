extends TestCase

func _neu(seed := 1, gegner := ["pluenderer"], paket := "streuner") -> Array:
	var c := Charakter.neu("T", paket, false)
	var r := SchrittRegeln.start(c, 7, seed)
	Kampf.beginne(r, c, gegner)
	r.kampf.auto = true
	return [r, c]

func test_no_stop_when_healthy() -> void:
	var a := _neu()
	assert_eq(AutoKampf.stopp_grund(a[0], a[1], 40), "")
	assert_eq(AutoKampf.naechste_aktion(a[0], a[1]), "schuss_koerper")

func test_stops_below_threshold() -> void:
	var a := _neu()
	(a[1] as Charakter).werte.leben = 39.0
	assert_eq(AutoKampf.stopp_grund(a[0], a[1], 40), "leben")
	assert_eq(AutoKampf.stopp_grund(a[0], a[1], 30), "")

func test_threshold_relative_to_max_hp() -> void:
	var a := _neu()
	var c: Charakter = a[1]
	c.werte.strahlung = 50.0   # max 85
	c.werte.leben = 36.0
	assert_eq(AutoKampf.stopp_grund(a[0], c, 40), "")
	c.werte.leben = 33.0
	assert_eq(AutoKampf.stopp_grund(a[0], c, 40), "leben")

func test_stops_when_next_enemy_turn_could_kill_even_above_threshold() -> void:
	var a := _neu(1, ["einzelgaenger", "einzelgaenger", "infizierter"])
	var c: Charakter = a[1]
	c.inventar.weste = null
	c.werte.leben = 50.0       # ueber 40 %, aber 16+16+18 = 50 moeglich
	assert_eq(AutoKampf.stopp_grund(a[0], c, 40), "toedlich")

func test_lethal_check_includes_possible_bleeding() -> void:
	var a := _neu(1, ["pluenderer"])
	var c: Charakter = a[1]
	c.inventar.weste = null
	# 14 Schaden moeglich, dazu bis zu 3 durch Blutung (auch eine neue).
	c.werte.leben = 18.0
	assert_eq(AutoKampf.stopp_grund(a[0], c, 10), "")
	c.werte.leben = 17.0
	assert_eq(AutoKampf.stopp_grund(a[0], c, 10), "toedlich")

func test_stops_on_heavy_bleed() -> void:
	var a := _neu()
	(a[1] as Charakter).werte.setze("blutung_schwer")
	assert_eq(AutoKampf.stopp_grund(a[0], a[1], 40), "blutung")

func test_stops_without_ammo() -> void:
	var a := _neu()
	var c: Charakter = a[1]
	c.inventar.waffe.geladen = 0
	assert_eq(AutoKampf.stopp_grund(a[0], c, 40), "")
	assert_eq(AutoKampf.naechste_aktion(a[0], c), "nachladen")
	c.inventar.remove("muni_9mm", 99)
	assert_eq(AutoKampf.stopp_grund(a[0], c, 40), "munition")

func test_no_ammo_stop_for_melee_only_character() -> void:
	var a := _neu(1, ["hund"], "sanitaeter")
	assert_eq(AutoKampf.stopp_grund(a[0], a[1], 40), "")
	assert_eq(AutoKampf.naechste_aktion(a[0], a[1]), "nahkampf")

func test_stops_on_jam_and_reinforcement() -> void:
	var a := _neu()
	var r: Raid = a[0]
	r.kampf.klemmt = true
	assert_eq(AutoKampf.stopp_grund(r, a[1], 40), "klemmt")
	r.kampf.klemmt = false
	r.kampf.neu_verstaerkung = true
	assert_eq(AutoKampf.stopp_grund(r, a[1], 40), "verstaerkung")

func test_round_stops_before_acting_and_turns_auto_off() -> void:
	var a := _neu()
	var r: Raid = a[0]
	var c: Charakter = a[1]
	c.werte.leben = 20.0
	var runde := int(r.kampf.runde)
	var res := AutoKampf.runde(r, c, 40)
	assert_eq(res.stopp, "leben")
	assert_eq(int(r.kampf.runde), runde, "keine Aktion ausgefuehrt")
	assert_false(bool(r.kampf.auto))
	assert_almost_eq(c.werte.leben, 20.0)
	assert_true(str(AutoKampf.grund_text("leben", 40)).contains("40"))

func test_round_acts_when_safe() -> void:
	var a := _neu()
	var r: Raid = a[0]
	var c: Charakter = a[1]
	r.kampf.gegner[0].leben = 100000.0
	var res := AutoKampf.runde(r, c, 40)
	assert_eq(c.inventar.waffe.geladen, 6)
	assert_eq(int(r.kampf.runde), 1)
	assert_true(res.has("stopp") and res.has("ergebnis"))

func test_auto_reloads_when_empty_with_ammo() -> void:
	var a := _neu()
	var r: Raid = a[0]
	var c: Charakter = a[1]
	r.kampf.gegner[0].leben = 100000.0
	c.inventar.waffe.geladen = 0
	AutoKampf.runde(r, c, 20)
	assert_eq(c.inventar.waffe.geladen, 8)

func test_auto_never_uses_items_or_flees() -> void:
	var a := _neu(5)
	var r: Raid = a[0]
	var c: Charakter = a[1]
	var meds := c.inventar.count_of("verband")
	var essen := c.inventar.count_of("dosenbohnen")
	for i in 200:
		c.werte = Werte.new()
		c.werte.setze("blutung_leicht")
		c.inventar.waffe.zustand = 100.0
		c.inventar.waffe.geladen = 8
		r.kampf.gegner[0].leben = 100000.0
		r.kampf.auto = true
		AutoKampf.runde(r, c, 20)
		assert_false(r.kampf.is_empty(), "nie geflohen")
	assert_eq(c.inventar.count_of("verband"), meds)
	assert_eq(c.inventar.count_of("dosenbohnen"), essen)

func test_threshold_clamped_20_80() -> void:
	var e: Node = tree.root.get_node("Einstellungen")
	var alt: int = e.auto_schwelle
	e.setze_schwelle(5)
	assert_eq(e.auto_schwelle, 20)
	e.setze_schwelle(95)
	assert_eq(e.auto_schwelle, 80)
	e.setze_schwelle(alt)

func test_no_death_in_auto_mode_mass() -> void:
	var gegner_ids := ["hund", "pluenderer", "einzelgaenger", "infizierter"]
	var pakete := ["streuner", "sanitaeter", "soldat", "pluenderer", "jaeger", "mechaniker", "schmuggler", "forscher"]
	var w := Rng.new(99)
	var siege := 0
	var stopps := 0
	for seed in 3000:
		var c := Charakter.neu("T", pakete[seed % 8], false)
		if seed % 2 == 1:
			# Jeder zweite Charakter traegt drei zufaellige Perks: die Sicherung muss auch damit halten.
			c.xp = Erfahrung.fuer_level(10)
			for i in 3:
				var p: Dictionary = w.pick(Boni.alle_perks())
				if str(p.get("ab", "")) == "":
					c.perks[p.id] = w.randi_range(1, 2)
			c.aktualisiere_boni()
		var r := SchrittRegeln.start(c, 7, seed)
		var gruppe := []
		for i in w.randi_range(1, 3):
			gruppe.append(w.pick(gegner_ids))
		c.werte.leben = float(w.randi_range(20, 100))
		if w.chance(0.3):
			c.werte.setze("blutung_leicht")
		if w.chance(0.2) and c.inventar.waffe != null:
			c.inventar.waffe.zustand = float(w.randi_range(0, 69))
		if w.chance(0.3):
			c.inventar.weste = null
		Kampf.beginne(r, c, gruppe)
		r.kampf.auto = true
		var schwelle := w.randi_range(20, 80)
		for runde in 200:
			if r.kampf.is_empty():
				break
			var res := AutoKampf.runde(r, c, schwelle)
			assert_false(c.werte.tot(), "Tod im Auto-Modus, Seed %d" % seed)
			assert_eq(r.beendet, "", "Seed %d" % seed)
			if str(res.stopp) != "":
				stopps += 1
				break
			if str(res.ergebnis) == "sieg":
				siege += 1
				break
	assert_true(siege > 200, "Siege: %d" % siege)
	assert_true(stopps > 200, "Stopps: %d" % stopps)

## Wie fuehlt sich Auto an? Frischer Charakter, uebliche Gegner, Standard-Schwelle 40 %.
## Gezaehlt wird, wie oft Auto den Kampf allein gewinnt und warum es sonst anhaelt.
func test_auto_feel_statistics() -> void:
	var pakete := ["streuner", "sanitaeter", "soldat", "pluenderer", "jaeger", "mechaniker", "schmuggler", "forscher"]
	var w := Rng.new(7)
	var siege := 0
	var runden_summe := 0
	var gruende := {}
	var kaempfe := 2000
	for seed in kaempfe:
		var c := Charakter.neu("T", pakete[seed % 8], false)
		var r := SchrittRegeln.start(c, 7, seed)
		var gruppe := []
		for i in (2 if w.chance(0.3) else 1):
			gruppe.append("infizierter" if w.chance(0.05) else w.pick(["hund", "pluenderer", "einzelgaenger"]))
		Kampf.beginne(r, c, gruppe)
		r.kampf.auto = true
		for runde in 200:
			if r.kampf.is_empty():
				break
			var res := AutoKampf.runde(r, c, 40)
			assert_false(c.werte.tot(), "Seed %d" % seed)
			if str(res.stopp) != "":
				gruende[str(res.stopp)] = int(gruende.get(str(res.stopp), 0)) + 1
				runden_summe += runde
				break
			if str(res.ergebnis) == "sieg":
				siege += 1
				break
	print("  Auto: %d %% der Kaempfe ohne Unterbrechung gewonnen" % int(100.0 * siege / kaempfe))
	for g in gruende:
		print("  Auto-Stopp %s: %d %%" % [g, int(100.0 * gruende[g] / kaempfe)])
	print("  Auto-Stopp im Schnitt nach %0.1f Runden" % (float(runden_summe) / maxi(kaempfe - siege, 1)))
	assert_true(siege * 2 > kaempfe, "Auto gewinnt weniger als die Haelfte allein: %d" % siege)
