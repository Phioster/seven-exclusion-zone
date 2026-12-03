extends TestCase

func _c(paket := "streuner") -> Charakter:
	return Charakter.neu("T", paket, false)

func _start(seed := 1, paket := "streuner") -> Array:
	var c := _c(paket)
	var r := SchrittRegeln.start(c, 7, seed)
	return [r, c]

## Laesst Ereignisse fuer reine Schritt-Tests verschwinden.
func _frei(r: Raid) -> void:
	r.offen = {}
	r.kampf = {}

func test_start_marks_everything_brought() -> void:
	var a := _start()
	var c: Charakter = a[1]
	for s in c.inventar.stapel + c.inventar.ausruestung():
		assert_true(s.gebracht, s.id)
	assert_eq((a[0] as Raid).sektion, 7)
	assert_eq((a[0] as Raid).tiefe, 0)
	assert_true((a[0] as Raid).log.size() >= 1)

func test_step_advances_time_depth_and_vitals() -> void:
	var a := _start()
	var r: Raid = a[0]
	var c: Charakter = a[1]
	SchrittRegeln.weiter(r, c)
	assert_eq(c.minuten, 490)
	assert_eq(r.tiefe, 1)
	assert_eq(r.max_tiefe, 1)
	assert_almost_eq(c.werte.hunger, 99.3)
	assert_eq(r.xp, 1)

func test_slow_when_overloaded_takes_15_min() -> void:
	var a := _start()
	var r: Raid = a[0]
	var c: Charakter = a[1]
	c.inventar.bonus_tragkraft = -20.0
	assert_true(c.inventar.ist_langsam() and c.inventar.kann_gehen(), str(c.inventar.last()))
	SchrittRegeln.weiter(r, c)
	assert_eq(c.minuten, 495)
	assert_almost_eq(c.werte.energie, 98.4)

func test_cannot_walk_when_stop_overloaded() -> void:
	var a := _start()
	var r: Raid = a[0]
	var c: Charakter = a[1]
	c.inventar.bonus_tragkraft = -21.0
	assert_false(c.inventar.kann_gehen())
	var e := SchrittRegeln.erlaubt(r, c)
	assert_false(e.weiter)
	assert_true(str(e.grund) != "")
	SchrittRegeln.weiter(r, c)
	assert_eq(r.tiefe, 0)

func test_cannot_walk_with_open_event_or_fight() -> void:
	var a := _start()
	var r: Raid = a[0]
	var c: Charakter = a[1]
	r.offen = {"typ": "fund"}
	assert_false(SchrittRegeln.erlaubt(r, c).weiter)
	assert_false(SchrittRegeln.erlaubt(r, c).umkehren)
	assert_false(SchrittRegeln.erlaubt(r, c).rasten)
	r.offen = {}
	r.kampf = {"gegner": []}
	assert_false(SchrittRegeln.erlaubt(r, c).weiter)

func test_exhausted_blocks_walking_but_rest_possible() -> void:
	var a := _start()
	var r: Raid = a[0]
	var c: Charakter = a[1]
	c.werte.energie = 0.0
	c.werte.aktualisiere()
	var e := SchrittRegeln.erlaubt(r, c)
	assert_false(e.weiter)
	assert_true(e.rasten)

func test_return_reduces_depth_by_2_and_ends_home() -> void:
	var a := _start()
	var r: Raid = a[0]
	var c: Charakter = a[1]
	r.tiefe = 5
	r.max_tiefe = 5
	SchrittRegeln.umkehren(r, c)
	assert_true(r.rueckweg)
	var tiefen := []
	for i in 3:
		_frei(r)
		SchrittRegeln.weiter(r, c)
		tiefen.append(r.tiefe)
	assert_eq(tiefen, [3, 1, 0])
	assert_eq(r.beendet, "heim")
	assert_eq(r.xp, 0, "Rueckweg gibt keine Tiefen-XP")
	assert_false(SchrittRegeln.erlaubt(r, c).weiter)

func test_turn_around_again_goes_deeper() -> void:
	var a := _start()
	var r: Raid = a[0]
	var c: Charakter = a[1]
	r.tiefe = 6
	r.max_tiefe = 6
	SchrittRegeln.umkehren(r, c)
	SchrittRegeln.weiter(r, c)
	_frei(r)
	assert_eq(r.tiefe, 4)
	SchrittRegeln.umkehren(r, c)
	assert_false(r.rueckweg)
	SchrittRegeln.weiter(r, c)
	assert_eq(r.tiefe, 5)
	assert_eq(r.max_tiefe, 6, "bekannte Tiefe ist kein neuer Rekord")

func test_no_finds_on_return() -> void:
	var a := _start(3)
	var r: Raid = a[0]
	var c: Charakter = a[1]
	r.rueckweg = true
	var vorher := c.inventar.to_dict()
	for i in 300:
		r.tiefe = 50
		c.werte = Werte.new()
		_frei(r)
		SchrittRegeln.weiter(r, c)
		var typ := str(r.offen.get("typ", "")) if r.kampf.is_empty() else "gegner"
		assert_true(["", "gegner", "ueberlebender"].has(typ), typ)
	assert_eq(JSON.stringify(c.inventar.to_dict()), JSON.stringify(vorher), "kein Kleinfund")

func test_no_fight_right_after_fight() -> void:
	var a := _start(5)
	var r: Raid = a[0]
	var c: Charakter = a[1]
	for i in 400:
		c.werte = Werte.new()
		_frei(r)
		r.nach_kampf = true
		SchrittRegeln.weiter(r, c)
		assert_true(r.kampf.is_empty() and str(r.offen.get("typ", "")) != "gegner")
		assert_false(r.nach_kampf)

func test_pity_raises_find_weight_and_resets() -> void:
	var a := _start()
	var r: Raid = a[0]
	var c: Charakter = a[1]
	var basis := float(SchrittRegeln.gewichte(r, c).fund)
	r.pech = 4
	assert_almost_eq(float(SchrittRegeln.gewichte(r, c).fund), basis + 8.0)
	r.pech = 99
	assert_almost_eq(float(SchrittRegeln.gewichte(r, c).fund), basis + 20.0)

func test_pity_counter_moves() -> void:
	var a := _start(11)
	var r: Raid = a[0]
	var c: Charakter = a[1]
	var gestiegen := false
	var zurueck := false
	for i in 300:
		c.werte = Werte.new()
		var vor := r.pech
		_frei(r)
		SchrittRegeln.weiter(r, c)
		var typ := str(r.offen.get("typ", ""))
		if r.pech == vor + 1:
			gestiegen = true
		if ["fund", "versteck", "ort"].has(typ):
			assert_eq(r.pech, 0)
			zurueck = true
	assert_true(gestiegen and zurueck)

func test_night_and_depth_raise_enemy_weight() -> void:
	var a := _start()
	var r: Raid = a[0]
	var c: Charakter = a[1]
	var basis := float(SchrittRegeln.gewichte(r, c).gegner)
	assert_almost_eq(basis, 10.0)
	r.tiefe = 10
	assert_almost_eq(float(SchrittRegeln.gewichte(r, c).gegner), 14.0)
	r.tiefe = 200
	assert_almost_eq(float(SchrittRegeln.gewichte(r, c).gegner), 20.0)
	r.tiefe = 0
	c.minuten = 23 * 60
	assert_true(SchrittRegeln.ist_nacht(c.minuten))
	assert_almost_eq(float(SchrittRegeln.gewichte(r, c).gegner), 15.0)
	assert_false(SchrittRegeln.ist_nacht(12 * 60))
	assert_true(SchrittRegeln.ist_nacht(5 * 60))
	assert_false(SchrittRegeln.ist_nacht(6 * 60))

func test_target_warmth() -> void:
	var a := _start()
	var r: Raid = a[0]
	var c: Charakter = a[1]
	r.wetter = "klar"
	var kleidung := 15.0
	assert_almost_eq(SchrittRegeln.ziel_waerme(r, c), 70.0 + kleidung)
	r.wetter = "regen"
	assert_almost_eq(SchrittRegeln.ziel_waerme(r, c), 55.0 + kleidung)
	c.minuten = 23 * 60
	r.wetter = "kaelte"
	assert_almost_eq(SchrittRegeln.ziel_waerme(r, c), 70.0 - 35.0 - 40.0 + kleidung)

func test_lethal_warning_before_step() -> void:
	var a := _start()
	var r: Raid = a[0]
	var c: Charakter = a[1]
	assert_eq(SchrittRegeln.erlaubt(r, c).warnung, "")
	c.werte.leben = 2.0
	c.werte.setze("blutung_schwer")
	assert_true(str(SchrittRegeln.erlaubt(r, c).warnung) != "")

func test_death_by_vitals_ends_raid_dead() -> void:
	var a := _start()
	var r: Raid = a[0]
	var c: Charakter = a[1]
	c.werte.leben = 2.0
	c.werte.setze("blutung_schwer")
	SchrittRegeln.weiter(r, c)
	assert_eq(r.beendet, "tot")
	assert_true(r.offen.is_empty() and r.kampf.is_empty())

func test_same_seed_same_raid() -> void:
	var logs := []
	for lauf in 2:
		var a := _start(77)
		var r: Raid = a[0]
		var c: Charakter = a[1]
		for i in 60:
			c.werte = Werte.new()
			_frei(r)
			SchrittRegeln.weiter(r, c)
		logs.append(JSON.stringify(r.to_dict()))
	assert_eq(logs[0], logs[1])

func test_rest_gives_energy_costs_hour() -> void:
	var a := _start()
	var r: Raid = a[0]
	var c: Charakter = a[1]
	c.werte.energie = 30.0
	c.werte.waerme = 50.0
	SchrittRegeln.rasten(r, c)
	assert_eq(c.minuten, 540)
	assert_almost_eq(c.werte.energie, 55.0)
	assert_true(c.werte.hunger < 96.0)
	assert_eq(r.tiefe, 0)

func test_rest_warns_when_lethal_and_can_kill_by_choice() -> void:
	var a := _start()
	var r: Raid = a[0]
	var c: Charakter = a[1]
	assert_eq(SchrittRegeln.erlaubt(r, c).rast_warnung, "")
	c.werte.leben = 10.0
	c.werte.setze("blutung_schwer")
	assert_true(str(SchrittRegeln.erlaubt(r, c).rast_warnung) != "")

func test_event_distribution_matches_weights() -> void:
	var a := _start(21)
	var r: Raid = a[0]
	var c: Charakter = a[1]
	var z := {}
	for i in 5000:
		c.werte = Werte.new()
		c.minuten = 480
		r.tiefe = 0
		r.pech = 0
		r.wetter = "klar"
		_frei(r)
		SchrittRegeln.weiter(r, c)
		var typ := "gegner" if not r.kampf.is_empty() else str(r.offen.get("typ", "nichts"))
		z[typ] = int(z.get(typ, 0)) + 1
	assert_between(z.get("nichts", 0) / 5000.0, 0.40, 0.52)
	assert_between(z.get("gegner", 0) / 5000.0, 0.07, 0.13)
	assert_between(z.get("ort", 0) / 5000.0, 0.09, 0.15)
	assert_true(z.get("anomalie", 0) + z.get("strahlung", 0) < 200, "aussen selten")

func test_log_is_capped() -> void:
	var a := _start()
	var r: Raid = a[0]
	for i in 200:
		r.schreibe("Zeile %d" % i)
	assert_eq(r.log.size(), Raid.LOG_MAX)
	assert_eq(r.log[-1], "Zeile 199")

func test_hard_mode_xp_bonus() -> void:
	var c := Charakter.neu("H", "streuner", true)
	var r := SchrittRegeln.start(c, 7, 1)
	r.xp_plus(8, c)
	assert_eq(r.xp, 10)

func test_quality_grows_with_depth_and_hard() -> void:
	var a := _start()
	var r: Raid = a[0]
	var c: Charakter = a[1]
	assert_almost_eq(SchrittRegeln.qualitaet(r, c), 0.0)
	r.tiefe = 10
	assert_almost_eq(SchrittRegeln.qualitaet(r, c), 0.2)
	r.tiefe = 500
	assert_almost_eq(SchrittRegeln.qualitaet(r, c), 0.6)
	c.hart = true
	assert_almost_eq(SchrittRegeln.qualitaet(r, c), 0.75)

func test_raid_roundtrip() -> void:
	var a := _start(9)
	var r: Raid = a[0]
	var c: Charakter = a[1]
	for i in 12:
		_frei(r)
		SchrittRegeln.weiter(r, c)
	var back := Raid.from_dict(JSON.parse_string(JSON.stringify(r.to_dict())))
	assert_eq(JSON.stringify(back.to_dict(), "", true), JSON.stringify(r.to_dict(), "", true))
	assert_almost_eq(back.rng.randf(), r.rng.randf(), 0.0)

# --- Funde haeufen sich nicht ---

func test_no_find_directly_after_a_find() -> void:
	var a := _start(3)
	var r: Raid = a[0]
	var c: Charakter = a[1]
	assert_true(float(SchrittRegeln.gewichte(r, c).fund) > 0.0)
	r.fund_ruhe = 1
	assert_almost_eq(float(SchrittRegeln.gewichte(r, c).fund), 0.0)
	r.pech = 10
	assert_almost_eq(float(SchrittRegeln.gewichte(r, c).fund), 0.0)

func test_finds_never_come_twice_in_a_row_over_many_raids() -> void:
	var funde := 0
	for seed in 40:
		var a := _start(seed + 100)
		var r: Raid = a[0]
		var c: Charakter = a[1]
		var davor := false
		for i in 25:
			c.werte = Werte.new()
			c.werte.waerme = 70.0
			c.inventar.stapel.clear()
			var n := r.log.size()
			SchrittRegeln.weiter(r, c)
			var fund := r.log.slice(n).has("Du findest etwas.")
			assert_false(fund and davor, "zwei Funde hintereinander (Seed %d, Schritt %d)" % [seed, i])
			davor = fund
			funde += 1 if fund else 0
			_frei(r)
			r.nach_kampf = false
			if r.beendet != "":
				break
	assert_true(funde > 60, "Funde bleiben haeufig genug: %d" % funde)

func test_find_pause_survives_saving() -> void:
	var a := _start(5)
	var r: Raid = a[0]
	r.fund_ruhe = 1
	assert_eq(Raid.from_dict(r.to_dict()).fund_ruhe, 1)
