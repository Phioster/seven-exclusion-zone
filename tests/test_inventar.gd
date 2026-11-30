extends TestCase

func _voll(inv: Inventar) -> void:
	for id in ["dosenbohnen", "wasser", "schrott", "naegel", "draht", "stoff", "batterie", "feuerzeug"]:
		assert_eq(inv.add(id, 1), 0)

func test_stack_basics() -> void:
	var s := ItemStack.make("verband", 3)
	assert_eq(s.data().name, "Verband")
	assert_almost_eq(s.gewicht(), 0.15)
	assert_almost_eq(s.zustand, 100.0)
	assert_false(s.gebracht)

func test_add_stacks_until_max() -> void:
	var inv := Inventar.new()
	assert_eq(inv.add("verband", 7), 0)
	assert_eq(inv.stapel.size(), 2)
	assert_eq(inv.stapel[0].n, 5)
	assert_eq(inv.stapel[1].n, 2)
	assert_eq(inv.count_of("verband"), 7)

func test_add_fills_existing_stack_first() -> void:
	var inv := Inventar.new()
	inv.add("verband", 3)
	inv.add("verband", 1)
	assert_eq(inv.stapel.size(), 1)
	assert_eq(inv.stapel[0].n, 4)

func test_add_returns_overflow_when_full() -> void:
	var inv := Inventar.new()
	_voll(inv)
	assert_eq(inv.stapel.size(), 8)
	assert_eq(inv.add("armbanduhr", 2), 2)
	assert_eq(inv.count_of("armbanduhr"), 0)
	assert_eq(inv.stapel.size(), 8)

func test_add_partial_into_existing_stack_when_full() -> void:
	var inv := Inventar.new()
	inv.add("verband", 4)
	for id in ["dosenbohnen", "wasser", "schrott", "naegel", "draht", "stoff", "batterie"]:
		inv.add(id, 1)
	assert_eq(inv.add("verband", 3), 2, "nur einer passt noch in den Stapel")
	assert_eq(inv.count_of("verband"), 5)

## Mitgebrachtes und Gefundenes liegen im selben Stapel; der Stapel merkt sich, wie viele mitgebracht sind.
func test_found_and_brought_share_one_stack() -> void:
	var inv := Inventar.new()
	inv.add("verband", 2, true)
	inv.add("verband", 1, false)
	assert_eq(inv.stapel.size(), 1)
	assert_eq(inv.stapel[0].n, 3)
	assert_eq(inv.stapel[0].mit, 2)
	assert_false(inv.stapel[0].gebracht, "nicht der ganze Stapel ist mitgebracht")
	inv.add("verband", 1, true)
	assert_eq(inv.stapel[0].mit, 3)

func test_using_from_mixed_stack_spends_found_first() -> void:
	var inv := Inventar.new()
	inv.add("verband", 2, true)
	inv.add("verband", 2, false)
	inv.stapel[0].n -= 1
	assert_eq(inv.stapel[0].mit, 2)
	inv.stapel[0].n -= 2
	assert_eq(inv.stapel[0].n, 1)
	assert_eq(inv.stapel[0].mit, 1)

func test_mixed_stack_survives_save() -> void:
	var inv := Inventar.new()
	inv.add("verband", 2, true)
	inv.add("verband", 1, false)
	var back := Inventar.from_dict(JSON.parse_string(JSON.stringify(inv.to_dict())))
	assert_eq(back.stapel[0].n, 3)
	assert_eq(back.stapel[0].mit, 2)

## Alte Spielstaende haben getrennte Stapel und kein Feld "nb"; beim Laden werden sie zusammengelegt.
func test_old_save_with_split_stacks_is_merged() -> void:
	var d := {"stapel": [
		{"id": "verband", "n": 2, "z": 100.0, "b": true, "l": 0, "lf": 0, "m": {}},
		{"id": "verband", "n": 1, "z": 100.0, "b": false, "l": 0, "lf": 0, "m": {}},
		{"id": "kuechenmesser", "n": 1, "z": 80.0, "b": true, "l": 0, "lf": 0, "m": {}},
		{"id": "kuechenmesser", "n": 1, "z": 60.0, "b": false, "l": 0, "lf": 0, "m": {}}], "bonus": 0.0}
	var cd := Charakter.neu("T", "soldat", false).to_dict()
	cd.inventar = d
	var inv := Charakter.from_dict(cd).inventar
	assert_eq(inv.stapel.size(), 3, "Verbaende zusammen, Messer bleiben einzeln")
	assert_eq(inv.stapel[0].n, 3)
	assert_eq(inv.stapel[0].mit, 2)
	assert_true(inv.stapel[1].gebracht)
	assert_false(inv.stapel[2].gebracht)

func test_take_from_moves_brought_share_along() -> void:
	var inv := Inventar.new()
	var s := ItemStack.make("verband", 3)
	s.mit = 2
	assert_eq(inv.nimm_von(s), 3)
	assert_eq(s.n, 0)
	assert_eq(inv.stapel[0].n, 3)
	assert_eq(inv.stapel[0].mit, 2)

func test_remove_found_first() -> void:
	var inv := Inventar.new()
	inv.add("verband", 2, true)
	inv.add("verband", 1, false)
	assert_eq(inv.stapel.size(), 1)
	assert_eq(inv.remove("verband", 1), Vector2i(1, 0))
	assert_eq(inv.stapel[0].mit, 2)
	assert_eq(inv.remove("verband", 2), Vector2i(0, 2))
	assert_eq(inv.stapel.size(), 0)
	assert_eq(inv.remove("verband", 1), Vector2i(0, 0))

func test_weight_includes_loaded_ammo_and_equipment() -> void:
	var inv := Inventar.new()
	var w := ItemStack.make("pistole_9mm")
	w.geladen = 8
	inv.waffe = w
	assert_almost_eq(inv.gewicht(), 0.9 + 8 * 0.012)
	inv.add("wasser", 2)
	assert_almost_eq(inv.gewicht(), 0.9 + 8 * 0.012 + 1.0)

func test_backpack_raises_slots_and_carry() -> void:
	var inv := Inventar.new()
	assert_eq(inv.plaetze(), 8)
	assert_almost_eq(inv.tragkraft(), 20.0)
	inv.rucksack = ItemStack.make("wanderrucksack")
	assert_eq(inv.plaetze(), 18)
	assert_almost_eq(inv.tragkraft(), 28.0)
	inv.bonus_tragkraft = -4.0
	assert_almost_eq(inv.tragkraft(), 24.0)

func test_overload_levels() -> void:
	var inv := Inventar.new()
	inv.add("schrott", 10)
	inv.add("schrott", 10)
	inv.add("schrott", 10)
	inv.add("schrott", 6)
	assert_almost_eq(inv.last(), 0.9)
	assert_false(inv.ist_langsam())
	assert_true(inv.kann_gehen())
	inv.add("schrott", 4)
	inv.add("schrott", 8)
	assert_almost_eq(inv.last(), 1.2)
	assert_true(inv.ist_langsam())
	assert_true(inv.kann_gehen())
	inv.add("schrott", 2)
	inv.add("schrott", 10)
	inv.add("schrott", 4)
	assert_almost_eq(inv.last(), 1.6)
	assert_false(inv.kann_gehen())

func test_equip_weapon_swaps_and_keeps_condition() -> void:
	var inv := Inventar.new()
	inv.waffe = ItemStack.make("pistole_9mm", 1, true, 55.0)
	inv.add_stack(ItemStack.make("jagdgewehr", 1, false, 70.0))
	assert_true(inv.anlegen(0))
	assert_eq(inv.waffe.id, "jagdgewehr")
	assert_eq(inv.stapel[0].id, "pistole_9mm")
	assert_almost_eq(inv.stapel[0].zustand, 55.0)
	assert_true(inv.stapel[0].gebracht)

func test_equip_slots_by_type() -> void:
	var inv := Inventar.new()
	for id in ["beil", "bauhelm", "lederjacke", "stoffbeutel"]:
		inv.add_stack(ItemStack.make(id))
	for i in 4:
		assert_true(inv.anlegen(0))
	assert_eq(inv.nahkampf.id, "beil")
	assert_eq(inv.helm.id, "bauhelm")
	assert_eq(inv.weste.id, "lederjacke")
	assert_eq(inv.rucksack.id, "stoffbeutel")
	assert_eq(inv.stapel.size(), 0)
	assert_eq(inv.ausruestung().size(), 4)

func test_equip_refuses_non_equipment() -> void:
	var inv := Inventar.new()
	inv.add("verband", 1)
	assert_false(inv.anlegen(0))
	assert_false(inv.anlegen(5))

func test_equip_smaller_backpack_refused_when_full() -> void:
	var inv := Inventar.new()
	inv.rucksack = ItemStack.make("wanderrucksack")
	for i in 12:
		inv.add_stack(ItemStack.make("armbanduhr"))
	inv.add_stack(ItemStack.make("stoffbeutel"))
	assert_false(inv.anlegen(12), "13 Stapel passen nicht in 12 Plaetze")
	assert_eq(inv.rucksack.id, "wanderrucksack")

func test_unequip_needs_free_slot() -> void:
	var inv := Inventar.new()
	inv.helm = ItemStack.make("bauhelm")
	_voll(inv)
	assert_false(inv.ablegen("helm"))
	inv.stapel.remove_at(0)
	assert_true(inv.ablegen("helm"))
	assert_true(inv.helm == null)
	assert_eq(inv.count_of("bauhelm"), 1)

func test_unequip_backpack_refused_when_items_would_not_fit() -> void:
	var inv := Inventar.new()
	inv.rucksack = ItemStack.make("wanderrucksack")
	for i in 10:
		inv.add_stack(ItemStack.make("armbanduhr"))
	assert_false(inv.ablegen("rucksack"))

func test_roundtrip() -> void:
	var inv := Inventar.new()
	var w := ItemStack.make("pistole_9mm", 1, true, 61.5)
	w.geladen = 5
	w.geladen_gefunden = 2
	w.mods["muendung"] = "schalldaempfer"
	inv.waffe = w
	inv.rucksack = ItemStack.make("stoffbeutel")
	inv.add("verband", 3, true)
	inv.add("muni_9mm", 20)
	inv.bonus_tragkraft = 2.0
	var back := Inventar.from_dict(JSON.parse_string(JSON.stringify(inv.to_dict())))
	assert_eq(JSON.stringify(back.to_dict(), "", true), JSON.stringify(inv.to_dict(), "", true))
	assert_eq(back.waffe.geladen, 5)
	assert_eq(back.waffe.mods.get("muendung"), "schalldaempfer")
	assert_almost_eq(back.gewicht(), inv.gewicht())

# ---------- Herkunft: im Raid gefunden ----------

func test_found_mark_skips_meds_and_ammo() -> void:
	assert_eq(ItemStack.make("schrott").als_fund().herkunft, "fund")
	assert_eq(ItemStack.make("pistole_9mm").als_fund().herkunft, "fund")
	assert_eq(ItemStack.make("dosenbohnen").als_fund().herkunft, "fund")
	assert_eq(ItemStack.make("verband").als_fund().herkunft, "")
	assert_eq(ItemStack.make("muni_9mm").als_fund().herkunft, "")

func test_rolled_loot_is_marked_as_found() -> void:
	var rng := Rng.new(5)
	var gesehen := 0
	for i in 60:
		for s in Beute.wuerfle("kleinfund", rng):
			var kat := str(s.data().get("kat", ""))
			assert_eq(s.herkunft, "" if ["med", "munition"].has(kat) else "fund", s.id)
			gesehen += 1
	assert_true(gesehen > 20)

func test_found_and_plain_items_do_not_share_a_stack() -> void:
	var inv := Inventar.new()
	inv.add("schrott", 1)
	inv.add("schrott", 1, false, 100.0, "fund")
	assert_eq(inv.stapel.size(), 2)
	inv.add("schrott", 2, false, 100.0, "fund")
	assert_eq(inv.stapel.size(), 2)
	assert_eq(inv.stapel[1].n, 3)
	assert_eq(inv.stapel[1].herkunft, "fund")
	assert_eq(inv.count_of("schrott"), 4)
	assert_eq(inv.count_of("schrott", "fund"), 3)

func test_take_from_keeps_found_mark() -> void:
	var inv := Inventar.new()
	inv.add("schrott", 1)
	var s := ItemStack.make("schrott", 2).als_fund()
	assert_eq(inv.nimm_von(s), 2)
	assert_eq(inv.stapel.size(), 2)
	assert_eq(inv.stapel[1].herkunft, "fund")

## Bezahlen und Verbrauchen nimmt zuerst das Unmarkierte, damit Raidfunde fuer Auftraege bleiben.
func test_remove_spends_plain_before_found() -> void:
	var inv := Inventar.new()
	inv.add("schrott", 1, false, 100.0, "fund")
	inv.add("schrott", 1)
	inv.remove("schrott", 1)
	assert_eq(inv.stapel.size(), 1)
	assert_eq(inv.stapel[0].herkunft, "fund")

func test_found_mark_survives_save_and_old_saves_have_none() -> void:
	var s := ItemStack.make("schrott", 2).als_fund()
	assert_eq(ItemStack.from_dict(JSON.parse_string(JSON.stringify(s.to_dict()))).herkunft, "fund")
	assert_eq(ItemStack.from_dict({"id": "schrott", "n": 2, "b": false}).herkunft, "")

func test_merge_on_load_keeps_found_apart() -> void:
	var inv := Inventar.new()
	inv.stapel.append(ItemStack.make("schrott", 1))
	inv.stapel.append(ItemStack.make("schrott", 1).als_fund())
	inv.stapel.append(ItemStack.make("schrott", 1))
	inv.verdichte()
	assert_eq(inv.stapel.size(), 2)
	assert_eq(inv.stapel[0].n, 2)

func test_row_text_shows_found_mark() -> void:
	assert_true(InventarPanel.zeile_text(ItemStack.make("schrott").als_fund()).contains("Raidfund"))
	assert_false(InventarPanel.zeile_text(ItemStack.make("schrott")).contains("Raidfund"))
