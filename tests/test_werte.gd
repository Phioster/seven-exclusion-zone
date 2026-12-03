extends TestCase

const CTX := {"ueberladen": false, "ziel_waerme": 70.0, "in_basis": false}

func _w() -> Werte:
	var w := Werte.new()
	w.waerme = 70.0
	return w

func test_defaults() -> void:
	var w := Werte.new()
	assert_almost_eq(w.leben, 100.0)
	assert_almost_eq(w.max_leben(), 100.0)
	assert_false(w.tot())

func test_step_drains() -> void:
	var w := _w()
	w.schritt(CTX)
	assert_almost_eq(w.hunger, 99.3)
	assert_almost_eq(w.durst, 99.0)
	assert_almost_eq(w.energie, 99.2)

func test_regen_only_when_fed_watered_warm() -> void:
	var w := _w()
	w.leben = 50.0
	w.schritt(CTX)
	assert_almost_eq(w.leben, 50.5)
	w.hunger = 40.0
	w.schritt(CTX)
	assert_almost_eq(w.leben, 50.5)
	w.hunger = 90.0
	w.waerme = 30.0
	w.schritt({"ueberladen": false, "ziel_waerme": 30.0, "in_basis": false})
	assert_almost_eq(w.leben, 50.5)

func test_starving_and_thirst_damage() -> void:
	var w := _w()
	w.hunger = 0.0
	w.durst = 0.0
	w.schritt(CTX)
	assert_almost_eq(w.leben, 98.0)

func test_bleed_light_and_heavy() -> void:
	var w := _w()
	w.setze("blutung_leicht")
	w.schritt(CTX)
	assert_almost_eq(w.leben, 99.0)
	w.setze("blutung_schwer")
	w.schritt(CTX)
	assert_almost_eq(w.leben, 95.0, 0.001, "leicht 1 + schwer 3")

func test_radiation_lowers_max_hp() -> void:
	var w := _w()
	w.strahlung = 50.0
	assert_almost_eq(w.max_leben(), 85.0)
	w.schritt(CTX)
	assert_almost_eq(w.leben, 85.0)

func test_radiation_sickness_from_60() -> void:
	var w := _w()
	w.strahlung = 60.0
	w.leben = 50.0
	w.schritt(CTX)
	assert_true(w.hat("strahlenkrank"))
	assert_almost_eq(w.leben, 49.5)
	w.strahlung = 20.0
	w.schritt(CTX)
	assert_false(w.hat("strahlenkrank"))

func test_poison_ends_after_20_steps() -> void:
	var w := _w()
	w.setze("vergiftet")
	for i in 20:
		w.schritt(CTX)
	assert_false(w.hat("vergiftet"))
	assert_almost_eq(w.leben, 70.0)

func test_sick_blocks_regen_and_hurts() -> void:
	var w := _w()
	w.leben = 50.0
	w.setze("krank")
	w.schritt(CTX)
	assert_almost_eq(w.leben, 49.7)

func test_overloaded_drains_energy_double() -> void:
	var w := _w()
	w.schritt({"ueberladen": true, "ziel_waerme": 70.0, "in_basis": false})
	assert_almost_eq(w.energie, 98.4)

func test_energy_zero_sets_exhausted_until_20() -> void:
	var w := _w()
	w.energie = 0.5
	w.schritt(CTX)
	assert_true(w.hat("erschoepft"))
	w.energie = 10.0
	w.aktualisiere()
	assert_true(w.hat("erschoepft"))
	w.energie = 25.0
	w.aktualisiere()
	assert_false(w.hat("erschoepft"))

func test_warmth_moves_toward_target_by_3() -> void:
	var w := _w()
	w.schritt({"ueberladen": false, "ziel_waerme": 40.0, "in_basis": false})
	assert_almost_eq(w.waerme, 67.0)
	w.waerme = 39.0
	w.schritt({"ueberladen": false, "ziel_waerme": 40.0, "in_basis": false})
	assert_almost_eq(w.waerme, 40.0)

func test_freezing_hurts_and_can_sicken() -> void:
	var w := _w()
	w.waerme = 0.0
	var krank := 0
	var r := Rng.new(4)
	for i in 400:
		var x := _w()
		x.waerme = 0.0
		x.schritt({"ueberladen": false, "ziel_waerme": 0.0, "in_basis": false}, r)
		assert_almost_eq(x.leben, 99.5)
		if x.hat("krank"):
			krank += 1
	assert_between(krank / 400.0, 0.05, 0.16)

func test_unchosen_damage_leaves_1_hp() -> void:
	var w := _w()
	w.leben = 10.0
	assert_almost_eq(w.schaden(50.0, false), 9.0)
	assert_almost_eq(w.leben, 1.0)
	assert_false(w.tot())
	w.schaden(50.0, false)
	assert_almost_eq(w.leben, 1.0)

func test_chosen_damage_can_kill() -> void:
	var w := _w()
	w.leben = 10.0
	w.schaden(50.0, true)
	assert_true(w.tot())
	assert_almost_eq(w.leben, 0.0)

func test_effect_bandage_useless_without_bleed() -> void:
	var w := _w()
	assert_false(w.wirkung({"heilt": ["blutung_leicht"]}))
	w.setze("blutung_leicht")
	assert_true(w.wirkung({"heilt": ["blutung_leicht"]}))
	assert_false(w.hat("blutung_leicht"))

func test_effect_food_useless_when_full() -> void:
	var w := _w()
	assert_false(w.wirkung({"hunger": 30}))
	w.hunger = 60.0
	assert_true(w.wirkung({"hunger": 30}))
	assert_almost_eq(w.hunger, 90.0)
	assert_true(w.wirkung({"hunger": 30}))
	assert_almost_eq(w.hunger, 100.0)

func test_effect_factor_scales_healing() -> void:
	var w := _w()
	w.leben = 50.0
	w.wirkung({"leben": 20}, 1.25)
	assert_almost_eq(w.leben, 75.0)

func test_effect_healing_capped_by_max() -> void:
	var w := _w()
	w.strahlung = 50.0
	w.leben = 80.0
	w.wirkung({"leben": 40})
	assert_almost_eq(w.leben, 85.0)

func test_effect_radiation_reduced() -> void:
	var w := _w()
	assert_false(w.wirkung({"strahlung": -30}))
	w.strahlung = 70.0
	assert_true(w.wirkung({"strahlung": -30}))
	assert_almost_eq(w.strahlung, 40.0)

func test_effect_risky_food_can_sicken() -> void:
	var r := Rng.new(8)
	var krank := 0
	for i in 400:
		var w := _w()
		w.hunger = 20.0
		w.wirkung({"hunger": 25, "risiko_krank": 0.5}, 1.0, r)
		if w.hat("krank"):
			krank += 1
	assert_between(krank / 400.0, 0.40, 0.60)

func test_next_step_lethal_warning() -> void:
	var w := _w()
	assert_false(w.naechster_schritt_toedlich(CTX))
	w.leben = 2.5
	w.setze("blutung_schwer")
	assert_true(w.naechster_schritt_toedlich(CTX))
	assert_almost_eq(w.leben, 2.5, 0.001, "Pruefung aendert nichts")

func test_death_by_step() -> void:
	var w := _w()
	w.leben = 2.5
	w.setze("blutung_schwer")
	w.schritt(CTX)
	assert_true(w.tot())

func test_base_freezes_hunger_thirst_radiation() -> void:
	var w := _w()
	w.strahlung = 70.0
	w.leben = 40.0
	w.schritt({"ueberladen": false, "ziel_waerme": 70.0, "in_basis": true})
	assert_almost_eq(w.hunger, 100.0)
	assert_almost_eq(w.durst, 100.0)
	assert_almost_eq(w.leben, 40.5, 0.001, "keine Strahlenkrankheit in der Basis, Heilung laeuft")

func test_combat_round() -> void:
	var w := _w()
	w.setze("blutung_schwer")
	w.kampfrunde()
	assert_almost_eq(w.leben, 98.0)
	assert_almost_eq(w.energie, 98.5)

func test_roundtrip() -> void:
	var w := _w()
	w.leben = 41.5
	w.strahlung = 12.0
	w.setze("vergiftet")
	w.schritt(CTX)
	var back := Werte.from_dict(JSON.parse_string(JSON.stringify(w.to_dict())))
	assert_eq(JSON.stringify(back.to_dict(), "", true), JSON.stringify(w.to_dict(), "", true))
	assert_true(back.hat("vergiftet"))

# --- Starke Blutung laesst sich auch ohne Druckverband in den Griff bekommen ---

func test_plain_bandage_turns_heavy_bleeding_into_light() -> void:
	var w := _w()
	w.setze("blutung_schwer")
	var verband: Dictionary = Daten.item("verband").wirkung
	assert_true(w.wirkung(verband))
	assert_false(w.hat("blutung_schwer"))
	assert_true(w.hat("blutung_leicht"))
	assert_true(w.wirkung(verband))
	assert_false(w.blutet())

func test_plain_bandage_on_both_bleedings_leaves_the_light_one() -> void:
	var w := _w()
	w.setze("blutung_schwer")
	w.setze("blutung_leicht")
	assert_true(w.wirkung(Daten.item("verband").wirkung))
	assert_false(w.hat("blutung_schwer"))
	assert_true(w.hat("blutung_leicht"))

func test_pressure_bandage_still_heals_everything_at_once() -> void:
	var w := _w()
	w.setze("blutung_schwer")
	w.setze("blutung_leicht")
	assert_true(w.wirkung(Daten.item("druckverband").wirkung))
	assert_false(w.blutet())

func test_sleep_eases_heavy_bleeding() -> void:
	var c := Charakter.neu("T", "streuner", false)
	c.werte.setze("blutung_schwer")
	LagerAktionen.schlafen(c, "morgen")
	assert_false(c.werte.hat("blutung_schwer"))
	assert_true(c.werte.hat("blutung_leicht"))
	LagerAktionen.schlafen(c, "abend")
	assert_false(c.werte.blutet())

func test_dogs_never_cause_heavy_bleeding() -> void:
	assert_almost_eq(float(Daten.gegner("hund").schwer_anteil), 0.0)

func test_doctor_sells_pressure_bandages_from_the_start() -> void:
	var c := Charakter.neu("T", "streuner", false)
	var ids := []
	for a in Handel.angebot(c, "arzt"):
		ids.append(str(a.id))
	assert_true(ids.has("druckverband"))
