extends TestCase
## Die Rostblech-Oberflaeche: Bilder aus tools/oberflaeche.py, Pixelschrift und das Theme daraus.

const PFAD := "res://assets/ui/thema/"
const SIGNALE := ["rot", "gelb", "gruen", "blau", "orange", "tuerkis"]
const WERTE := ["leben", "energie", "hunger", "durst", "waerme", "strahlung"]
const PALETTE := ["0e1110", "171c1a", "1c2024", "222a26", "2a3138", "2b2219", "2e3833", "3a4020", "3c4841", "3d464c",
	"40301f", "4a2a20", "4d5a50", "525a2a", "56605f", "5a4329", "606d60", "6e3524", "6e7436", "75593a", "788374",
	"7a2a22", "8a4a2c", "8c7a34", "929a88", "aeb3a2", "d6a828"]

func _namen() -> Array:
	var n := ["blech", "knopf", "knopf_gedrueckt", "knopf_gesperrt", "haupt", "haupt_gedrueckt", "mulde", "fach",
		"fach_leer", "schild", "rahmen", "trenner"]
	for s in SIGNALE:
		n.append("knopf_" + s)
		n.append("knopf_%s_gedrueckt" % s)
	for w in WERTE:
		n.append("sinn_" + w)
	return n

func _bild(name: String) -> Image:
	return (load(PFAD + name + ".png") as Texture2D).get_image()

func _erlaubt() -> Dictionary:
	var e := {}
	for h in PALETTE:
		e[h] = true
	for s in SIGNALE:
		var f: Color = UI.SIGNALFARBEN[s]
		e[f.to_html(false)] = true
		e[UI.FEUER.to_html(false)] = true
		var d := f.darkened(0.5)
		# Rundung: das Werkzeug rundet halbe Werte auf
		for dr in [0, 1]:
			for dg in [0, 1]:
				for db in [0, 1]:
					e[Color8(d.r8 + dr, d.g8 + dg, d.b8 + db).to_html(false)] = true
	return e

func _stil_bild(s: StyleBox) -> String:
	if not s is StyleBoxTexture or (s as StyleBoxTexture).texture == null:
		return ""
	return (s as StyleBoxTexture).texture.resource_path.get_file()

func _main() -> Node:
	var m: Node = load("res://scenes/main.tscn").instantiate()
	spawn(m)
	await frames(2)
	return m

func test_all_surface_images_exist() -> void:
	for n in _namen():
		assert_true(ResourceLoader.exists(PFAD + n + ".png"), n)

func test_surface_images_use_whole_surface_pixels() -> void:
	for n in _namen():
		var b := _bild(n)
		assert_eq(b.get_width() % 4, 0, n)
		assert_eq(b.get_height() % 4, 0, n)
		var ok := true
		for y in range(0, b.get_height(), 4):
			for x in range(0, b.get_width(), 4):
				var c := b.get_pixel(x, y)
				for k in 16:
					var p := b.get_pixel(x + k % 4, y + k / 4)
					# Durchsichtige Pixel duerfen beim Import andere Farbwerte bekommen.
					if p != c and not (p.a == 0.0 and c.a == 0.0):
						ok = false
		assert_true(ok, "%s: jeder 4x4-Block ist einfarbig" % n)

func test_surface_colours_come_from_the_palette() -> void:
	var erlaubt := _erlaubt()
	for n in _namen():
		var b := _bild(n)
		var fremd := {}
		for y in range(0, b.get_height(), 4):
			for x in range(0, b.get_width(), 4):
				var c := b.get_pixel(x, y)
				if c.a > 0.0 and not erlaubt.has(c.to_html(false)):
					fremd[c.to_html(false)] = true
		assert_eq(fremd.size(), 0, "%s: %s" % [n, str(fremd.keys())])

func test_frame_centre_is_transparent() -> void:
	var b := _bild("rahmen")
	assert_eq(b.get_pixel(b.get_width() / 2, b.get_height() / 2).a, 0.0)
	assert_true(b.get_pixel(5, 5).a > 0.9)

# --- Schrift ---

func _dateien(ordner: String, endung: String, out: Array) -> void:
	for f in DirAccess.get_files_at(ordner):
		if f.ends_with(endung):
			out.append(ordner + "/" + f)
	for d in DirAccess.get_directories_at(ordner):
		_dateien(ordner + "/" + d, endung, out)

func test_font_has_every_character_the_game_uses() -> void:
	var dateien := []
	for o in ["res://scenes", "res://core", "res://autoload"]:
		_dateien(o, ".gd", dateien)
	_dateien("res://data", ".json", dateien)
	assert_true(dateien.size() > 20)
	var f := UI.schrift()
	assert_true(f != ThemeDB.fallback_font, "Jersey 10 ist geladen")
	var fehlend := {}
	for d in dateien:
		for cp in FileAccess.get_file_as_string(d).to_utf32_buffer().to_int32_array():
			if cp > 32 and not f.has_char(cp):
				fehlend[char(cp)] = true
	assert_eq(fehlend.size(), 0, "Zeichen ohne Schriftbild: %s" % str(fehlend.keys()))

func test_theme_uses_the_pixel_font() -> void:
	assert_true(UI.thema().default_font == UI.schrift())
	assert_eq(UI.thema().default_font_size, 29)
	assert_eq(UI.GROESSEN, [57, 40, 29, 23, 17] as Array[int])

func test_font_licence_ships_with_the_app() -> void:
	assert_true(FileAccess.file_exists("res://assets/schrift/OFL.txt"))
	assert_true(FileAccess.get_file_as_string("res://assets/schrift/OFL.txt").to_lower().contains("jersey"))
	assert_true(FileAccess.get_file_as_string("res://export_presets.cfg").contains("assets/schrift/*.txt"))
	assert_true(FileAccess.get_file_as_string("res://assets/schrift/OFL-Saira.txt").to_lower().contains("saira"))

func test_logo_is_stencilled_and_everything_else_is_pixel_font() -> void:
	assert_true(UI.titel_schrift() != UI.schrift(), "die Schablonenschrift ist geladen")
	var m := await _main()
	var logo: Label = m.find_child("logo", true, false)
	assert_true(logo.get_theme_font("font") == UI.titel_schrift())
	assert_true(logo.get_minimum_size().x <= 640, "SEVEN passt auf das Schild: %s" % str(logo.get_minimum_size()))
	var unter: Label = m.find_child("untertitel", true, false)
	assert_true(unter.get_theme_font("font") == UI.schrift())

func test_only_the_five_font_sizes_are_used() -> void:
	var m := await _main()
	var fremd := {}
	var stapel: Array[Node] = [m]
	while not stapel.is_empty():
		var n: Node = stapel.pop_back()
		stapel.append_array(n.get_children())
		if n is Label or n is Button:
			var g := (n as Control).get_theme_font_size("font_size")
			if not UI.GROESSEN.has(g) and n.name != "logo":
				fremd["%s=%d" % [n.name, g]] = true
	assert_eq(fremd.size(), 0, str(fremd.keys()))

# --- Theme ---

func test_buttons_are_sheet_metal() -> void:
	var b := UI.knopf("x")
	spawn(b)
	b.theme = UI.thema()
	assert_eq(_stil_bild(b.get_theme_stylebox("normal")), "knopf.png")
	assert_eq(_stil_bild(b.get_theme_stylebox("pressed")), "knopf_gedrueckt.png")
	assert_eq(_stil_bild(b.get_theme_stylebox("disabled")), "knopf_gesperrt.png")
	var s := b.get_theme_stylebox("normal") as StyleBoxTexture
	assert_eq(s.axis_stretch_horizontal, StyleBoxTexture.AXIS_STRETCH_MODE_TILE, "Abnutzung wird gekachelt, nicht gezogen")

func test_coloured_button_uses_painted_metal() -> void:
	for n in SIGNALE:
		var b := UI.faerbe(UI.knopf("x"), UI.SIGNALFARBEN[n])
		assert_eq(_stil_bild(b.get_theme_stylebox("normal")), "knopf_%s.png" % n)
		assert_eq(_stil_bild(b.get_theme_stylebox("pressed")), "knopf_%s_gedrueckt.png" % n)
		b.free()

func test_main_button_has_warning_stripes() -> void:
	var b := UI.haupt(UI.knopf("Weiter"))
	assert_eq(_stil_bild(b.get_theme_stylebox("normal")), "haupt.png")
	assert_eq(_stil_bild(b.get_theme_stylebox("pressed")), "haupt_gedrueckt.png")
	assert_true(b.is_in_group("haupt"))
	assert_eq((b.get_theme_stylebox("normal") as StyleBoxTexture).texture_margin_top, 24.0, "Streifen liegen im festen Rand")
	b.free()

func test_window_is_sheet_metal() -> void:
	var wurzel := Control.new()
	spawn(wurzel)
	var v := UI.ueberlagerung(wurzel, "Fenster")
	assert_eq(_stil_bild((v.get_parent() as PanelContainer).get_theme_stylebox("panel")), "blech.png")
	var u := UI.unterfenster(wurzel, "Unten", 400.0)
	assert_eq(_stil_bild((u.get_parent() as PanelContainer).get_theme_stylebox("panel")), "blech.png")

func test_hollow_is_dark_and_label_in_it_has_no_shadow() -> void:
	var l := UI.label("Text", UI.SCHRIFT, UI.TEXT, false)
	var p := UI.mulde(l)
	assert_eq(_stil_bild(p.get_theme_stylebox("panel")), "mulde.png")
	assert_false(l.has_theme_color_override("font_shadow_color"))
	var mit := UI.label("Text")
	assert_true(mit.has_theme_color_override("font_shadow_color"))
	p.free()
	mit.free()

# --- Werte ---

func test_value_bars_show_symbols() -> void:
	var w := WerteAnzeige.new()
	spawn(w)
	for n in WERTE:
		var b := w.get(n) as Balken
		var s := b.find_child("sinnbild", true, false) as TextureRect
		assert_true(s != null and s.texture.resource_path.ends_with("sinn_%s.png" % n), n)
		assert_true(b.find_child("wort", true, false) == null, "%s ohne Wort" % n)
		assert_true(b.tooltip_text != "", n)

func test_bar_fill_follows_value() -> void:
	var b := Balken.new("Leben", UI.ROT, "leben")
	spawn(b)
	b.size = Vector2(300, 44)
	await frames(2)
	b.setze(50.0, 100.0)
	var innen := (b.get_node("fuellung") as Control).size.x - 2.0 * Balken.RAND
	assert_true(innen > 100.0)
	assert_almost_eq(b.fuellbreite(), innen * 0.5, 2.0)
	b.setze(250.0, 100.0)
	assert_almost_eq(b.fuellbreite(), innen, 0.5, "nie ueber den Rand")
	b.setze(0.0, 100.0)
	assert_eq(b.fuellbreite(), 0.0)
	assert_eq(b.wert(), 0.0)

func test_bar_without_symbol_keeps_word() -> void:
	var b := Balken.new("Zustand")
	spawn(b)
	assert_eq((b.find_child("wort", true, false) as Label).text, "Zustand")
	assert_true(b.find_child("sinnbild", true, false) == null)

# --- Bildschirme ---

func _haupt_knoepfe(m: Node) -> Array:
	var out := []
	for n in m.get_tree().get_nodes_in_group("haupt"):
		if m.is_ancestor_of(n) and (n as Control).is_visible_in_tree():
			out.append(n)
	return out

func test_every_screen_has_at_most_one_main_button() -> void:
	var m := await _main()
	assert_eq(_haupt_knoepfe(m).size(), 0, "Auswahl")
	m.zeige("erstellen", {"slot": 0})
	await frames(2)
	assert_eq(_haupt_knoepfe(m).size(), 1, "Erstellen")
	m.neuer_charakter(0, "Erna", "streuner", false)
	await frames(2)
	assert_eq(_haupt_knoepfe(m).size(), 1, "Basis")
	assert_eq(str(_haupt_knoepfe(m)[0].name), "aufbruch")
	for s in ["perks", "handel"]:
		m.zeige(s, {"haendler": "kraemer"})
		await frames(2)
		assert_true(_haupt_knoepfe(m).size() <= 1, s)
	m.raid = SchrittRegeln.start(m.charakter, 7, 4)
	m.zeige("raid")
	await frames(2)
	assert_eq(_haupt_knoepfe(m).size(), 1, "Raid")
	assert_eq(str(_haupt_knoepfe(m)[0].name), "weiter")

func test_main_button_is_not_painted() -> void:
	var m := await _main()
	m.neuer_charakter(0, "Erna", "streuner", false)
	await frames(2)
	assert_eq(_stil_bild((m.find_child("aufbruch", true, false) as Button).get_theme_stylebox("normal")), "haupt.png")
	m.raid = SchrittRegeln.start(m.charakter, 7, 4)
	m.zeige("raid")
	await frames(2)
	var w := m.find_child("weiter", true, false) as Button
	assert_eq(_stil_bild(w.get_theme_stylebox("normal")), "haupt.png")
	assert_true(w.size.y >= 140.0 - 0.5, "Hauptknopf bleibt gross")

func test_raid_log_and_event_text_sit_in_hollows() -> void:
	var m := await _main()
	m.neuer_charakter(0, "Erna", "streuner", false)
	m.raid = SchrittRegeln.start(m.charakter, 7, 4)
	m.zeige("raid")
	await frames(2)
	var log := m.find_child("log", true, false)
	assert_eq(_stil_bild((log.get_parent() as PanelContainer).get_theme_stylebox("panel")), "mulde.png")
	EreignisRegeln.ort(m.raid, m.charakter, "zechenhof")
	m.aktuell.aktualisiere()
	await frames(2)
	var t := m.find_child("ereignis_text", true, false)
	assert_eq(_stil_bild((t.get_parent() as PanelContainer).get_theme_stylebox("panel")), "mulde.png")

func test_value_colours_match_what_players_expect() -> void:
	var w := WerteAnzeige.new()
	spawn(w)
	assert_eq(w.strahlung.farbe, UI.GELB, "Strahlung ist gelb")
	assert_eq(w.waerme.farbe, UI.FEUER, "Waerme ist feuerrot")
	assert_eq(w.leben.farbe, UI.ROT)
	assert_eq(w.durst.farbe, UI.BLAU)
	var farben := {}
	for n in WERTE:
		farben[(w.get(n) as Balken).farbe.to_html()] = true
	assert_eq(farben.size(), 6, "jeder Wert hat seine eigene Farbe")
