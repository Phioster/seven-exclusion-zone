extends SceneTree
## Stellt Bildschirme des echten Spiels her und speichert Bildschirmfotos nach build/fotos/.
## Laeuft nur dort, wo ein Bildschirm (xvfb) vorhanden ist: bash tools/fotos.sh

const ZIEL := "res://build/fotos/"

func _initialize() -> void:
	_lauf()

func _warte(n: int) -> void:
	for i in n:
		await process_frame

func _foto(name: String) -> void:
	await _warte(4)
	var bild := root.get_texture().get_image()
	bild.save_png(ZIEL + name + ".png")
	print("Foto: ", name, " ", bild.get_size())

func _lauf() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ZIEL))
	var sm := root.get_node("SaveManager")
	sm.ordner = "user://fotos"
	if DirAccess.dir_exists_absolute("user://fotos"):
		for f in DirAccess.get_files_at("user://fotos"):
			DirAccess.remove_absolute("user://fotos/" + f)
	var m: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	await _warte(2)
	await _foto("01_auswahl")
	m.zeige("erstellen", {"slot": 0})
	await _foto("02_erstellen")
	m.neuer_charakter(0, "Erna", "streuner", false)
	await _foto("03_basis")
	var c: Charakter = m.charakter
	c.lager.append(ItemStack.make("armbanduhr"))
	c.lager.append(ItemStack.make("verband", 3))
	(m.find_child("aufbruch", true, false) as Button).pressed.emit()
	await _foto("05_sektionen")
	(m.find_child("sektionen_zu", true, false) as Button).pressed.emit()
	await _warte(2)
	c.inventar.add("bargeld", 60)
	m.zeige("handel", {"haendler": "waffenmeister"})
	await _foto("06_haendler")
	m.zeige("perks")
	await _foto("07_perks")
	(m.find_child("perk_zaeh", true, false) as Button).pressed.emit()
	await _foto("07b_perk_detail")
	(m.find_child("perk_zu", true, false) as Button).pressed.emit()
	await _warte(2)
	m.zeige("basis")
	await _warte(2)
	(m.find_child("lager", true, false) as Button).pressed.emit()
	await _foto("04_lager")
	(m.find_child("schliessen", true, false) as Button).pressed.emit()
	await _warte(2)
	c.inventar.add("verband", 2)
	c.inventar.add("fischkonserve", 1)
	m.raid = SchrittRegeln.start(c, 7, 4)
	m.zeige("raid")
	for i in 3:
		m.raid.schreibe("Du gehst weiter. Der Wind treibt Staub über die Straße.")
	m.aktuell.aktualisiere()
	await _foto("10_raid_weg_tag")
	c.inventar.add("werkzeugkasten", 1)
	c.inventar.stapel[c.inventar.stapel.size() - 1].als_fund()
	(m.find_child("rucksack", true, false) as Button).pressed.emit()
	await _foto("15_rucksack")
	(m.find_child("schliessen", true, false) as Button).pressed.emit()
	await _warte(2)
	EreignisRegeln.ort(m.raid, c, "arbeitersiedlung")
	m.raid.offen = {}
	m.raid.wetter = "nebel"
	m.aktuell.aktualisiere()
	await _foto("11_raid_siedlung_nebel")
	m.raid.ort_bild = "zechenhof"
	m.raid.wetter = "regen"
	c.minuten = 23 * 60
	m.aktuell.aktualisiere()
	await _foto("12_raid_zeche_nacht_regen")
	m.raid.ort_bild = "feldmark"
	m.raid.wetter = "kaelte"
	c.minuten = 19 * 60 + 30
	c.werte.strahlung = 70.0
	m.aktuell.aktualisiere()
	await _foto("13_raid_feld_daemmerung_kaelte_strahlung")
	c.werte.strahlung = 0.0
	c.minuten = 10 * 60
	m.raid.wetter = "klar"
	m.raid.ort_bild = "dorfkern"
	EreignisRegeln.ort(m.raid, c, "dorfkern")
	m.aktuell.aktualisiere()
	await _foto("14_ereignis_ort")
	m.raid.offen = {}
	Kampf.beginne(m.raid, c, ["bandit", "pluenderer_bewaffnet", "hund"])
	m.aktuell.aktualisiere()
	await _foto("20_kampf")
	m.raid.kampf = {}
	Kampf.beginne(m.raid, c, ["bewohner", "bewohner"])
	m.aktuell.aktualisiere()
	await _foto("22_kampf_zwei")
	m.raid.kampf = {}
	EreignisRegeln.beginne("fund", m.raid, c)
	m.aktuell.aktualisiere()
	await _foto("21_beute")
	(m.find_child("schliessen", true, false) as Button).pressed.emit()
	await _warte(2)
	m.raid.offen = {}
	m.aktuell.aktualisiere()
	(m.find_child("einstellungen", true, false) as Button).pressed.emit()
	await _foto("30_menue")
	m.raid.beendet = "heim"
	m.raid_beenden()
	m.zeige("ergebnis")
	await _foto("31_ergebnis")
	quit()
