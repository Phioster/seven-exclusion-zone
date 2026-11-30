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

func _median(werte: Array) -> float:
	var s := werte.duplicate()
	s.sort()
	return float(s[s.size() / 2]) if not s.is_empty() else -1.0

## Wie schnell kommt man voran? 30 Karrieren ueber je 40 Raids mit Leveln, Perks, Handel und Sektionswechsel.
func test_progression_pace() -> void:
	var raids := 40
	var bis_2 := []
	var bis_5 := []
	var offen_6 := []
	var offen_5 := []
	var spaet := []
	var tode := 0
	var geld := []
	var end_level := []
	for i in 30:
		var k := SimBot.karriere(["streuner", "soldat", "sanitaeter", "jaeger", "pluenderer"][i % 5], raids, 40 + i)
		var level: Array = k.level
		for ziel in [[2, bis_2], [5, bis_5]]:
			var nr := raids + 1
			for n in level.size():
				if int(level[n]) >= int(ziel[0]):
					nr = n + 1
					break
			(ziel[1] as Array).append(nr)
		offen_6.append(int(k.offen.get(6, raids + 1)))
		offen_5.append(int(k.offen.get(5, raids + 1)))
		spaet.append(20.0 / maxf(int(level[raids - 1]) - int(level[raids - 21]), 0.5))
		tode += int(k.tode)
		geld.append(int(k.geld))
		end_level.append(int(level[raids - 1]))
	print("  Tempo: Level 2 nach %d Raids, Level 5 nach %d, Kaltwasser offen nach %d, Stellwerk nach %d (Median)" % [
		int(_median(bis_2)), int(_median(bis_5)), int(_median(offen_6)), int(_median(offen_5))])
	print("  Tempo: Raids 21-40 im Schnitt %.1f Raids pro Level, Level nach 40 Raids: %d, Tode pro Karriere %.1f, Bargeld am Ende %d (Median)" % [
		_median(spaet), int(_median(end_level)), tode / 30.0, int(_median(geld))])
	assert_true(_median(bis_2) <= 2.0)
	assert_between(_median(bis_5), 4.0, 9.0)
	assert_between(_median(offen_6), 3.0, 6.0)
	assert_between(_median(offen_5), 9.0, 17.0)
	assert_between(_median(spaet), 1.5, 5.0)
	assert_true(_median(geld) < 20 * 420, "kein Geldberg: %d" % int(_median(geld)))
