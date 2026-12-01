extends TestCase

const ORDNER := "user://test_chars"

func _sm() -> Node:
	var sm := tree.root.get_node("SaveManager")
	sm.ordner = ORDNER
	if DirAccess.dir_exists_absolute(ORDNER):
		for f in DirAccess.get_files_at(ORDNER):
			DirAccess.remove_absolute(ORDNER + "/" + f)
	return sm

func _json(d: Dictionary) -> Dictionary:
	return JSON.parse_string(JSON.stringify(d))

func _gleich(a: Dictionary, b: Dictionary) -> bool:
	return JSON.stringify(a, "", true) == JSON.stringify(b, "", true)

func _spiel(seed := 3) -> Array:
	var c := Charakter.neu("Erna", "streuner", false)
	var r := SchrittRegeln.start(c, 7, seed)
	return [r, c]

func test_pack_has_version() -> void:
	var a := _spiel()
	var d := Spielstand.packe(a[1], a[0])
	assert_eq(int(d.version), Spielstand.VERSION)
	assert_true(d.raid is Dictionary)
	assert_true(Spielstand.packe(a[1], null).raid == null)

func test_roundtrip_character_and_running_raid_identical_json() -> void:
	var a := _spiel()
	var r: Raid = a[0]
	var c: Charakter = a[1]
	for i in 15:
		if not r.offen.is_empty():
			EreignisRegeln.nimm_alles(r, c)
			r.offen = {}
		r.kampf = {}
		SchrittRegeln.weiter(r, c)
	var d := Spielstand.packe(c, r)
	var e := Spielstand.entpacke(_json(d))
	assert_true(e.ok, str(e.get("grund", "")))
	assert_true(_gleich(Spielstand.packe(e.charakter, e.raid), d))

func test_resume_mid_fight_continues_identically() -> void:
	var a := _spiel()
	var r: Raid = a[0]
	var c: Charakter = a[1]
	Kampf.beginne(r, c, ["pluenderer", "hund"])
	Kampf.tue(r, c, "schuss_koerper")
	Kampf.tue(r, c, "schuss_kopf")
	var e := Spielstand.entpacke(_json(Spielstand.packe(c, r)))
	assert_true(e.ok)
	for aktion in ["schuss_koerper", "nahkampf", "nachladen", "fliehen"]:
		Kampf.tue(r, c, aktion)
		Kampf.tue(e.raid, e.charakter, aktion)
	var x := Spielstand.packe(e.charakter, e.raid)
	var y := Spielstand.packe(c, r)
	for teil in ["charakter", "raid"]:
		for k in y[teil]:
			assert_eq(JSON.stringify(x[teil][k], "", true), JSON.stringify(y[teil][k], "", true), "%s.%s" % [teil, k])

func test_resume_with_open_loot_window_no_duplicate_loot() -> void:
	var a := _spiel()
	var r: Raid = a[0]
	var c: Charakter = a[1]
	var b: Array[ItemStack] = [ItemStack.make("armbanduhr"), ItemStack.make("silberbesteck")]
	r.offen = EreignisRegeln.beute_fenster("Test", "", b)
	EreignisRegeln.nimm(r, c, 0)
	var e := Spielstand.entpacke(_json(Spielstand.packe(c, r)))
	var c2: Charakter = e.charakter
	var r2: Raid = e.raid
	assert_eq(c2.inventar.count_of("armbanduhr"), 1)
	assert_eq(r2.offen.beute.size(), 1)
	assert_eq(str(r2.offen.beute[0].id), "silberbesteck")
	EreignisRegeln.nimm_alles(r2, c2)
	assert_eq(c2.inventar.count_of("armbanduhr"), 1)
	assert_eq(c2.inventar.count_of("silberbesteck"), 1)

func test_newer_version_rejected() -> void:
	var a := _spiel()
	var d := _json(Spielstand.packe(a[1], a[0]))
	d.version = Spielstand.VERSION + 1
	var e := Spielstand.entpacke(d)
	assert_false(e.ok)
	assert_true(str(e.grund) != "")

func test_garbage_rejected() -> void:
	assert_false(Spielstand.entpacke({}).ok)
	assert_false(Spielstand.entpacke({"version": 1}).ok)
	assert_false(Spielstand.entpacke({"version": 1, "charakter": "x"}).ok)

func test_unknown_item_id_rejected() -> void:
	var a := _spiel()
	var d := _json(Spielstand.packe(a[1], a[0]))
	d.charakter.inventar.stapel[0].id = "gibtsnicht"
	assert_false(Spielstand.entpacke(d).ok)
	var d2 := _json(Spielstand.packe(a[1], a[0]))
	d2.raid.offen = {"typ": "beute", "beute": [{"id": "gibtsnicht", "n": 1}]}
	assert_false(Spielstand.entpacke(d2).ok)
	var d3 := _json(Spielstand.packe(a[1], a[0]))
	d3.raid.kampf = {"gegner": [{"id": "drache", "leben": 5}]}
	assert_false(Spielstand.entpacke(d3).ok)
	var d4 := _json(Spielstand.packe(a[1], a[0]))
	d4.raid.sektion = 99
	assert_false(Spielstand.entpacke(d4).ok)

func test_migration_chain_runs() -> void:
	var a := _spiel()
	var d := _json(Spielstand.packe(a[1], null))
	d.version = 1
	var kette := {
		1: func(x: Dictionary) -> Dictionary:
			x.charakter.xp = 111
			return x,
		2: func(x: Dictionary) -> Dictionary:
			x.charakter.karma = 7
			return x,
	}
	var m := Spielstand.migriere(d, 3, kette)
	assert_eq(int(m.version), 3)
	assert_eq(int(m.charakter.xp), 111)
	assert_eq(int(m.charakter.karma), 7)
	assert_true(Spielstand.migriere(d, 3, {1: kette[1]}).is_empty(), "Luecke in der Kette")
	assert_true(Spielstand.migriere({"version": 9}, 3, kette).is_empty(), "neuer als das Ziel")

func test_three_slots_independent_and_summary() -> void:
	var sm := _sm()
	var liste: Array = sm.slots()
	assert_eq(liste.size(), 3)
	for s in liste:
		assert_eq(s.status, "frei")
	var a := _spiel()
	var c: Charakter = a[1]
	c.xp = Erfahrung.fuer_level(3)
	assert_true(sm.speichere(1, c, a[0]))
	var hart := Charakter.neu("Hart", "soldat", true)
	assert_true(sm.speichere(2, hart, null))
	liste = sm.slots()
	assert_eq(liste[0].status, "frei")
	assert_eq(liste[1].status, "ok")
	assert_eq(liste[1].name, "Erna")
	assert_eq(int(liste[1].level), 3)
	assert_true(bool(liste[1].im_raid))
	assert_false(bool(liste[1].hart))
	assert_eq(liste[2].name, "Hart")
	assert_true(bool(liste[2].hart))
	assert_false(bool(liste[2].im_raid))
	var e: Dictionary = sm.lade(1)
	assert_eq(e.status, "ok")
	assert_eq((e.charakter as Charakter).name, "Erna")
	assert_true(e.raid != null)
	assert_true(sm.lade(2).raid == null)

func test_atomic_write_leaves_no_tmp() -> void:
	var sm := _sm()
	var a := _spiel()
	sm.speichere(0, a[1], a[0])
	sm.speichere(0, a[1], a[0])
	assert_true(FileAccess.file_exists(ORDNER + "/slot_0.json"))
	assert_false(FileAccess.file_exists(ORDNER + "/slot_0.json.tmp"))

func test_interrupted_write_recovers_from_tmp() -> void:
	var sm := _sm()
	var a := _spiel()
	sm.speichere(0, a[1], null)
	DirAccess.rename_absolute(ORDNER + "/slot_0.json", ORDNER + "/slot_0.json.tmp")
	var e: Dictionary = sm.lade(0)
	assert_eq(e.status, "ok")
	assert_eq((e.charakter as Charakter).name, "Erna")

func test_corrupt_file_moved_to_bak_slot_marked_damaged_others_fine() -> void:
	var sm := _sm()
	var a := _spiel()
	sm.speichere(0, a[1], null)
	sm.speichere(1, a[1], null)
	var f := FileAccess.open(ORDNER + "/slot_0.json", FileAccess.WRITE)
	f.store_string("{kaputt")
	f.close()
	assert_eq(sm.lade(0).status, "beschaedigt")
	assert_true(FileAccess.file_exists(ORDNER + "/slot_0.json.bak"))
	assert_eq(FileAccess.get_file_as_string(ORDNER + "/slot_0.json.bak"), "{kaputt", "Inhalt bleibt erhalten")
	assert_eq(sm.slots()[0].status, "beschaedigt")
	assert_eq(sm.slots()[1].status, "ok")
	assert_false(sm.speichere(0, a[1], null), "beschaedigter Slot wird nicht ueberschrieben")
	sm.bestaetige_beschaedigt(0)
	assert_eq(sm.slots()[0].status, "frei")
	assert_false(FileAccess.file_exists(ORDNER + "/slot_0.json.bak"))
	assert_true(DirAccess.get_files_at(ORDNER).size() >= 2, "die kaputte Datei wird aufgehoben, nicht geloescht")
	assert_true(sm.speichere(0, a[1], null))

func test_newer_version_file_not_overwritten() -> void:
	var sm := _sm()
	var a := _spiel()
	var d := _json(Spielstand.packe(a[1], null))
	d.version = 99
	DirAccess.make_dir_recursive_absolute(ORDNER)
	var f := FileAccess.open(ORDNER + "/slot_2.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	assert_eq(sm.lade(2).status, "neuer")
	assert_true(FileAccess.get_file_as_string(ORDNER + "/slot_2.json").contains("99"), "bleibt unangetastet")
	assert_false(sm.speichere(2, a[1], null))

func test_delete_slot() -> void:
	var sm := _sm()
	var a := _spiel()
	sm.speichere(1, a[1], null)
	sm.loesche(1)
	assert_eq(sm.slots()[1].status, "frei")

func test_invalid_slot_numbers() -> void:
	var sm := _sm()
	var a := _spiel()
	assert_false(sm.speichere(3, a[1], null))
	assert_false(sm.speichere(-1, a[1], null))
	assert_eq(sm.lade(7).status, "frei")

func test_display_place_is_saved() -> void:
	var a := _spiel()
	var r: Raid = a[0]
	EreignisRegeln.ort(r, a[1], "bahnhof")
	var r2 := Raid.from_dict(_json(r.to_dict()))
	assert_eq(r2.ort_bild, "bahnhof")

func test_old_save_without_display_place_loads() -> void:
	var a := _spiel()
	var d := _json((a[0] as Raid).to_dict())
	d.erase("ob")
	assert_eq(Raid.from_dict(d).ort_bild, "")

# --- Schnellfaecher im Spielstand (Version 3) ---

func test_quick_slots_survive_save_and_load() -> void:
	var a := _spiel()
	var c: Charakter = a[1]
	c.schnell_nimm("dosenbohnen")
	c.schnell_lege("schokolade")
	var e := Spielstand.entpacke(_json(Spielstand.packe(c, a[0])))
	assert_true(e.ok)
	assert_eq((e.charakter as Charakter).schnell, c.schnell)

func test_v2_save_gets_quick_slots_from_backpack() -> void:
	var a := _spiel()
	var d := _json(Spielstand.packe(a[1], a[0]))
	d.version = 2
	d.charakter.erase("schnell")
	var e := Spielstand.entpacke(d)
	assert_true(e.ok, str(e.grund))
	assert_true(e.raid != null, "laufender Raid bleibt")
	assert_eq((e.charakter as Charakter).schnell, ["verband", "dosenbohnen", "wasser", "", "", ""] as Array[String])

func test_v2_save_with_many_kinds_fills_only_six() -> void:
	var c := Charakter.neu("Erna", "sanitaeter", false)
	var d := _json(Spielstand.packe(c, null))
	d.version = 2
	d.charakter.erase("schnell")
	var e := Spielstand.entpacke(d)
	assert_true(e.ok)
	assert_eq((e.charakter as Charakter).schnell.size(), 6)
	assert_false((e.charakter as Charakter).schnell.has(""))

func test_v3_save_without_or_with_broken_quick_slot_field_loads() -> void:
	var a := _spiel()
	var d := _json(Spielstand.packe(a[1], null))
	d.charakter.erase("schnell")
	var e := Spielstand.entpacke(d)
	assert_true(e.ok)
	assert_eq((e.charakter as Charakter).schnell, ["", "", "", "", "", ""] as Array[String])
	for kaputt in ["x", 7, ["verband", "verband", "muni_9mm", "gibt_es_nicht", 3, "wasser", "wasser", "limo", "kaffee"]]:
		d.charakter["schnell"] = kaputt
		e = Spielstand.entpacke(d)
		assert_true(e.ok, str(kaputt))
		assert_eq((e.charakter as Charakter).schnell.size(), 6, str(kaputt))
	assert_eq((e.charakter as Charakter).schnell, ["verband", "", "", "", "", "wasser"] as Array[String])
