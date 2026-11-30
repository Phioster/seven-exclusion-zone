extends TestCase

const PAKETE := ["streuner", "sanitaeter", "soldat", "pluenderer", "jaeger", "mechaniker", "schmuggler", "forscher"]

func _serie(paket: String, tiefe: int, n: int, start := 0) -> Dictionary:
	var heim := 0
	var wert := 0.0
	var gegner := {}
	var schlecht := []
	for i in n:
		var e := SimBot.spiele(paket, tiefe, start + i)
		if e.ende == "heim":
			heim += 1
			wert += float(e.wert)
		elif e.ende != "tot":
			schlecht.append("%s Seed %d: %s" % [paket, start + i, e.ende])
		for id in e.gegner:
			gegner[id] = int(gegner.get(id, 0)) + int(e.gegner[id])
	return {"rate": heim / float(n), "wert": wert / maxf(heim, 1), "gegner": gegner, "schlecht": schlecht}

func test_text_counts() -> void:
	var t: Dictionary = db().tabelle("texte")
	assert_true(t.nichts_tag.size() + t.nichts_nacht.size() + t.nichts_regen.size() >= 40)
	assert_true(t.nichts_nacht.size() >= 10 and t.nichts_regen.size() >= 10)
	for o in db().tabelle("orte"):
		assert_true((o.ankunft as Array).size() >= 3, o.id)
	for g in db().tabelle("gegner"):
		assert_true((g.auftritt as Array).size() >= 3, g.id)

func test_all_text_placeholders_resolve() -> void:
	for seed in 12:
		var c := Charakter.neu("T", "streuner", false)
		var r := SchrittRegeln.start(c, 7, seed)
		for i in 170:
			c.werte = Werte.new()
			r.offen = {}
			r.kampf = {}
			SchrittRegeln.weiter(r, c)
			for z in r.log:
				assert_false(z.contains("{") or z.contains("}") or z.contains("<null>") or z.strip_edges() == "", z)

func test_sim_no_dead_end() -> void:
	for p in PAKETE:
		var s := _serie(p, 25, 50, 1000)
		assert_eq(s.schlecht.size(), 0, str(s.schlecht.slice(0, 3)))

func test_sim_cautious_run_mostly_survives() -> void:
	var s := _serie("streuner", 15, 300)
	print("  Sim Streuner Tiefe 15: Heimkehr %.2f, Beutewert %.0f" % [s.rate, s.wert])
	assert_between(s.rate, 0.80, 0.98)

func test_sim_deep_run_is_dangerous() -> void:
	var s := _serie("streuner", 60, 300)
	print("  Sim Streuner Tiefe 60: Heimkehr %.2f, Beutewert %.0f" % [s.rate, s.wert])
	assert_between(s.rate, 0.25, 0.75)

func test_sim_every_package_can_do_a_short_run() -> void:
	for p in PAKETE:
		var s := _serie(p, 10, 150, 500)
		print("  Sim %s Tiefe 10: Heimkehr %.2f" % [p, s.rate])
		assert_true(s.rate >= 0.70, "%s: %.2f" % [p, s.rate])

func test_sim_loot_grows_with_depth() -> void:
	var flach := _serie("soldat", 10, 200, 2000)
	var tief := _serie("soldat", 40, 200, 2000)
	assert_true(tief.wert > flach.wert * 1.5, "%.0f gegen %.0f" % [tief.wert, flach.wert])

func test_sim_mutants_infected_rare() -> void:
	var s := _serie("streuner", 30, 300, 3000)
	var alle := 0
	for id in s.gegner:
		alle += int(s.gegner[id])
	assert_true(alle > 200)
	assert_true(int(s.gegner.get("infizierter", 0)) / float(alle) < 0.05)
