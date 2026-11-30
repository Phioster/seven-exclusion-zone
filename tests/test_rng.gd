extends TestCase

func test_same_seed_same_sequence() -> void:
	var a := Rng.new(7)
	var b := Rng.new(7)
	for i in 20:
		assert_almost_eq(a.randf(), b.randf(), 0.0)

func test_different_seed_differs() -> void:
	var a := Rng.new(1)
	var b := Rng.new(2)
	var same := 0
	for i in 10:
		if a.randf() == b.randf():
			same += 1
	assert_true(same < 10)

func test_state_roundtrip_continues() -> void:
	var a := Rng.new(3)
	a.randf()
	a.randi_range(1, 6)
	var b := Rng.from_dict(JSON.parse_string(JSON.stringify(a.to_dict())))
	for i in 5:
		assert_almost_eq(a.randf(), b.randf(), 0.0)

func test_randi_range_inclusive() -> void:
	var r := Rng.new(5)
	var seen := {}
	for i in 300:
		var v := r.randi_range(2, 4)
		assert_true(v >= 2 and v <= 4)
		seen[v] = true
	assert_eq(seen.size(), 3)

func test_chance_extremes() -> void:
	var r := Rng.new(9)
	for i in 100:
		assert_false(r.chance(0.0))
		assert_true(r.chance(1.0))

func test_pick_weighted_never_zero_weight() -> void:
	var r := Rng.new(11)
	for i in 500:
		assert_eq(r.pick_weighted({"a": 1, "b": 0, "c": -3}), "a")

func test_pick_weighted_distribution() -> void:
	var r := Rng.new(13)
	var a := 0
	for i in 4000:
		if r.pick_weighted({"a": 3, "b": 1}) == "a":
			a += 1
	assert_between(a / 4000.0, 0.70, 0.80)

func test_pick_weighted_empty_gives_null() -> void:
	assert_true(Rng.new(1).pick_weighted({}) == null)
	assert_true(Rng.new(1).pick_weighted({"a": 0}) == null)
