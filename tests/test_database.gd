extends TestCase

const KATEGORIEN := ["essen", "trinken", "med", "munition", "waffe", "aufsatz", "ruestung", "rucksack",
	"material", "werkzeug", "wertsache", "geld", "dokument", "quest"]

func test_items_loaded() -> void:
	assert_true(db().all_items().size() >= 55)

func test_all_items_valid() -> void:
	for it in db().all_items():
		assert_true(it.id != "" and it.name != "", str(it))
		assert_true(float(it.gewicht) >= 0.0, it.id)
		assert_true(int(it.stapel) >= 1, it.id)
		assert_true(KATEGORIEN.has(it.kat), it.id)
		assert_true(int(it.selten) >= 0 and int(it.selten) <= 2, it.id)

func test_ids_unique() -> void:
	var seen := {}
	for it in db().all_items():
		assert_false(seen.has(it.id), it.id)
		seen[it.id] = true

func test_lookup() -> void:
	assert_eq(db().item("verband").name, "Verband")
	assert_true(db().has_item("verband"))
	assert_false(db().has_item("gibtsnicht"))
	assert_true(db().item("gibtsnicht").is_empty())

func test_weapons_have_combat_fields() -> void:
	var n := 0
	for it in db().all_items():
		if it.kat != "waffe":
			continue
		n += 1
		assert_true(float(it.schaden) > 0.0, it.id)
		assert_true(float(it.treffer) > 0.0 and float(it.treffer) <= 100.0, it.id)
		assert_true(int(it.schuesse) >= 1, it.id)
		assert_true(["nahkampf", "pistole", "flinte", "gewehr"].has(it.art), it.id)
		if it.art != "nahkampf":
			assert_true(int(it.magazin) >= 1, it.id)
			assert_eq(db().item(it.kaliber).get("kat", ""), "munition", it.id)
	assert_true(n >= 9)

func test_consumables_have_effect() -> void:
	for it in db().all_items():
		if ["essen", "trinken", "med"].has(it.kat):
			assert_true(it.has("wirkung") and not (it.wirkung as Dictionary).is_empty(), it.id)

func test_armor_and_backpacks() -> void:
	for it in db().all_items():
		if it.kat == "ruestung":
			assert_true(["helm", "weste"].has(it.platz), it.id)
			assert_true(float(it.schutz) >= 0.0 and float(it.schutz) <= 80.0, it.id)
		if it.kat == "rucksack":
			assert_true(int(it.plaetze) > 0 and float(it.tragkraft) > 0.0, it.id)

func test_documents_have_text() -> void:
	var n := 0
	for it in db().all_items():
		if it.kat == "dokument":
			n += 1
			assert_true(str(it.text).length() > 40, it.id)
	assert_true(n >= 4)

func test_enemies() -> void:
	for id in ["hund", "pluenderer", "einzelgaenger", "infizierter"]:
		var g: Dictionary = db().gegner(id)
		assert_true(not g.is_empty(), id)
		assert_true(float(g.leben) > 0.0 and int(g.xp) > 0, id)
		assert_true(float(g.schaden[0]) <= float(g.schaden[1]), id)
	assert_true(db().gegner("gibtsnicht").is_empty())

func test_table_missing_is_null() -> void:
	assert_true(db().tabelle("gibtsnicht") == null)
