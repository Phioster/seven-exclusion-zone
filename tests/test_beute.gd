extends TestCase

func _ids(a: Array[ItemStack]) -> Array:
	var out := []
	for s in a:
		out.append("%s:%d:%.1f" % [s.id, s.n, s.zustand])
	return out

func test_same_seed_same_loot() -> void:
	assert_eq(_ids(Beute.wuerfle("versteck", Rng.new(42))), _ids(Beute.wuerfle("versteck", Rng.new(42))))

func test_counts_within_bounds() -> void:
	var t: Dictionary = db().tabelle("beute")["ort_dorfkern"]
	for seed in 60:
		var b := Beute.wuerfle("ort_dorfkern", Rng.new(seed))
		assert_true(b.size() >= int(t.wuerfe[0]) and b.size() <= int(t.wuerfe[1]), str(b.size()))
		for s in b:
			assert_true(s.n >= 1 and s.n <= int(s.data().stapel), s.id)

func test_all_table_ids_exist() -> void:
	var tabellen: Dictionary = db().tabelle("beute")
	assert_true(tabellen.size() >= 13)
	for name in tabellen:
		var t: Dictionary = tabellen[name]
		assert_true(t.eintraege.size() > 0, name)
		assert_true(int(t.wuerfe[0]) <= int(t.wuerfe[1]), name)
		for e in t.eintraege:
			assert_true(db().has_item(e.id), "%s: %s" % [name, e.id])
			assert_true(float(e.gewicht) > 0.0, name)
			assert_true(int(e.n[1]) <= int(db().item(e.id).stapel), "%s: %s Menge > Stapel" % [name, e.id])

func test_found_never_brought_and_gear_worn() -> void:
	for seed in 200:
		for s in Beute.wuerfle("versteck", Rng.new(seed)):
			assert_false(s.gebracht)
			if ["waffe", "ruestung"].has(s.data().kat):
				assert_between(s.zustand, 30.0, 85.0)
				assert_eq(s.geladen, 0)
			else:
				assert_almost_eq(s.zustand, 100.0)

func test_unknown_table_gives_nothing() -> void:
	assert_eq(Beute.wuerfle("gibtsnicht", Rng.new(1)).size(), 0)

func test_quality_shifts_to_rare() -> void:
	var r0 := Rng.new(5)
	var r1 := Rng.new(5)
	var rare0 := 0
	var rare1 := 0
	for i in 2000:
		for s in Beute.wuerfle("versteck", r0, 0.0):
			if int(s.data().selten) >= 1:
				rare0 += 1
		for s in Beute.wuerfle("versteck", r1, 1.0):
			if int(s.data().selten) >= 1:
				rare1 += 1
	assert_true(rare1 > rare0 * 1.2, "%d gegen %d" % [rare1, rare0])

func test_extra_rolls() -> void:
	# gegner_hund wuerfelt 0..1; mit einem Zusatzwurf also 1..2.
	for seed in 200:
		var n := Beute.wuerfle("gegner_hund", Rng.new(seed), 0.0, 1).size()
		assert_true(n >= 1 and n <= 2, str(n))

func test_small_find_is_one_stack() -> void:
	for seed in 50:
		var s := Beute.kleinfund(Rng.new(seed))
		assert_true(s != null and db().has_item(s.id))

func test_place_tables_fit_their_theme() -> void:
	var t: Dictionary = db().tabelle("beute")
	var kat := func(name: String) -> Array:
		var out := []
		for e in t[name].eintraege:
			out.append(db().item(e.id).kat)
		return out
	assert_true(kat.call("ort_zechenhof").has("werkzeug") and kat.call("ort_zechenhof").has("material"))
	assert_true(kat.call("ort_kleingarten").has("essen"))
	assert_true(kat.call("ort_dorfkern").has("essen") and kat.call("ort_dorfkern").has("trinken"))
	assert_true(kat.call("ort_bahnhof").has("dokument"))
	assert_true(kat.call("ort_arbeitersiedlung").has("ruestung"))
	assert_true(kat.call("ort_feldmark").has("munition"))
