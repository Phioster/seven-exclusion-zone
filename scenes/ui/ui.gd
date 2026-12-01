class_name UI
extends RefCounted
## Bausteine fuer alle Bildschirme. Alles ist fuer einen Daumen im Hochformat gebaut.

const KNOPF_HOEHE := 96
const KNOPF_KLEIN := 72
const ABSTAND := 16
const RAND := 24
## Schriftgroessen: nur diese fuenf. Auf dem Geraet des Spielers (Faktor 1,75) faellt jedes Schriftpixel
## damit auf ganze Geraetepixel (3, 4, 5, 7, 10).
const SCHRIFT_WINZIG := 17
const SCHRIFT_KLEIN := 23
const SCHRIFT := 29
const SCHRIFT_SCHILD := 40
const SCHRIFT_TITEL := 57
const GROESSEN: Array[int] = [57, 40, 29, 23, 17]
const THEMA_PFAD := "res://assets/ui/thema/"
const SCHATTEN := Color("0e1110")

const HINTERGRUND := Color("0e1110")
const FLAECHE := Color("171c1a")
const FLAECHE_HELL := Color("2e3833")
const KANTE := Color("4d5a50")
const TEXT := Color("d8d4c8")
const TEXT_MATT := Color("8f8c82")
const ROT := Color("b3392f")
const GELB := Color("d9a520")
const TUERKIS := Color("3fb8a8")
const GRUEN := Color("6f8a5a")
const BLAU := Color("5a7f9a")
const ORANGE := Color("c9772e")
const FEUER := Color("d2542b")   ## Waerme: heller und oranger als das Rot des Lebens

static var _thema: Theme
static var _schrift: Font
static var _titel_schrift: Font
static var _stile: Dictionary = {}

const SIGNALFARBEN := {"rot": ROT, "gelb": GELB, "tuerkis": TUERKIS, "gruen": GRUEN, "blau": BLAU, "orange": ORANGE}

## Die Pixelschrift fuer alle Texte (Jersey 10, OFL).
static func schrift() -> Font:
	if _schrift == null:
		var pfad := "res://assets/schrift/Jersey10-Regular.ttf"
		_schrift = load(pfad) if ResourceLoader.exists(pfad) else ThemeDB.fallback_font
	return _schrift

## Schablonenschrift nur fuer das Logo (Saira Stencil One, OFL): wie mit der Schablone aufgespruehlt.
static func titel_schrift() -> Font:
	if _titel_schrift == null:
		var pfad := "res://assets/schrift/SairaStencilOne-Regular.ttf"
		_titel_schrift = load(pfad) if ResourceLoader.exists(pfad) else schrift()
	return _titel_schrift

## Neun-Felder-Stil aus einem Bild der Blech-Oberflaeche. Raender und Mitte werden gekachelt, nie gestreckt.
## rand: Breite des festen Rahmens im Bild; innen: Abstand des Inhalts zur Kante.
static func stil(bild: String, rand := 16, innen := 16) -> StyleBoxTexture:
	var schluessel := "%s/%d/%d" % [bild, rand, innen]
	if _stile.has(schluessel):
		return _stile[schluessel]
	var s := StyleBoxTexture.new()
	var pfad := THEMA_PFAD + bild + ".png"
	if ResourceLoader.exists(pfad):
		s.texture = load(pfad)
	s.set_texture_margin_all(rand)
	s.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	s.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	s.set_content_margin_all(innen)
	_stile[schluessel] = s
	return s

## Stil des Hauptknopfs: oben und unten sitzen die Warnstreifen im festen Rand.
static func _haupt_stil(bild: String) -> StyleBoxTexture:
	if _stile.has(bild):
		return _stile[bild]
	var s := stil(bild, 16, 16).duplicate() as StyleBoxTexture
	s.texture_margin_top = 24
	s.texture_margin_bottom = 24
	s.content_margin_top = 28
	s.content_margin_bottom = 28
	_stile[bild] = s
	return s

static func thema() -> Theme:
	if _thema != null:
		return _thema
	var t := Theme.new()
	t.default_font = schrift()
	t.default_font_size = SCHRIFT
	t.set_color("font_color", "Label", TEXT)
	for zustand in ["normal", "hover", "focus"]:
		t.set_stylebox(zustand, "Button", stil("knopf"))
	t.set_stylebox("pressed", "Button", stil("knopf_gedrueckt"))
	t.set_stylebox("disabled", "Button", stil("knopf_gesperrt"))
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_pressed_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", TEXT)
	t.set_color("font_focus_color", "Button", TEXT)
	t.set_color("font_disabled_color", "Button", TEXT_MATT)
	t.set_color("icon_disabled_color", "Button", Color(1, 1, 1, 0.35))
	t.set_stylebox("panel", "PanelContainer", stil("blech", 16, 20))
	t.set_stylebox("normal", "LineEdit", stil("mulde"))
	t.set_stylebox("focus", "LineEdit", stil("mulde"))
	t.set_color("font_color", "LineEdit", TEXT)
	t.set_stylebox("background", "ProgressBar", stil("mulde", 8, 0))
	var trenner := stil("trenner", 0, 0).duplicate() as StyleBoxTexture
	trenner.content_margin_top = 4
	trenner.content_margin_bottom = 4
	t.set_stylebox("separator", "HSeparator", trenner)
	t.set_constant("separation", "HSeparator", 8)
	t.set_constant("separation", "VBoxContainer", ABSTAND)
	t.set_constant("separation", "HBoxContainer", ABSTAND)
	_thema = t
	return t

static func knopf(text: String, name := "", gross := true) -> Button:
	var b := Button.new()
	b.text = text
	if name != "":
		b.name = name
	b.custom_minimum_size = Vector2(0, KNOPF_HOEHE if gross else KNOPF_KLEIN)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.focus_mode = Control.FOCUS_NONE
	b.clip_text = false
	if gross:
		b.add_to_group("gross")
	return b

## Groesste erlaubte Schriftgroesse (hoechstens "groesse", mindestens "mindest"), bei der das laengste Wort
## noch in die Breite passt. So bricht ein langer Name nicht mitten im Wort um.
static func schrift_fuer(text: String, breite: float, groesse: int, mindest := SCHRIFT_KLEIN) -> int:
	var f := schrift()
	for g in GROESSEN:
		if g > groesse or g < mindest:
			continue
		var passt := true
		for wort in text.replace("\n", " ").split(" ", false):
			if f.get_string_size(wort, HORIZONTAL_ALIGNMENT_LEFT, -1, g).x > breite:
				passt = false
				break
		if passt:
			return g
	return mindest

## Name der Signalfarbe, die einer Farbe am naechsten liegt ("rot", "blau" ...).
static func signal_name(farbe: Color) -> String:
	var bester := ""
	var abstand := 99.0
	for n in SIGNALFARBEN:
		var s: Color = SIGNALFARBEN[n]
		var d := absf(s.r - farbe.r) + absf(s.g - farbe.g) + absf(s.b - farbe.b)
		if d < abstand:
			abstand = d
			bester = n
	return bester

## Lackiertes Blech in einer Signalfarbe.
static func faerbe(b: Button, farbe: Color) -> Button:
	var n := signal_name(farbe)
	for zustand in ["normal", "hover", "focus"]:
		b.add_theme_stylebox_override(zustand, stil("knopf_" + n))
	b.add_theme_stylebox_override("pressed", stil("knopf_%s_gedrueckt" % n))
	return b

## Der eine wichtigste Knopf eines Bildschirms: graues Blech mit Warnstreifen.
static func haupt(b: Button) -> Button:
	for zustand in ["normal", "hover", "focus"]:
		b.add_theme_stylebox_override(zustand, _haupt_stil("haupt"))
	b.add_theme_stylebox_override("pressed", _haupt_stil("haupt_gedrueckt"))
	b.add_theme_font_size_override("font_size", SCHRIFT_SCHILD)
	b.add_to_group("haupt")
	return b

static func label(text: String, groesse := SCHRIFT, farbe := TEXT, schatten := true) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", groesse)
	l.add_theme_color_override("font_color", farbe)
	if schatten:
		# Versatz von einem Schriftpixel, damit der Schatten nie breiter ist als der Strich.
		var v := maxi(2, roundi(groesse / 10.0))
		l.add_theme_color_override("font_shadow_color", SCHATTEN)
		l.add_theme_constant_override("shadow_offset_x", v)
		l.add_theme_constant_override("shadow_offset_y", v)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

static func spalte(abstand := ABSTAND) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", abstand)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return v

static func zeile(abstand := ABSTAND) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", abstand)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return h

## Flaeche aus Blech. Der Farbparameter ist nur noch fuer alte Aufrufe da.
static func flaeche(inhalt: Control = null, _farbe := FLAECHE, innen := 20) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", stil("blech", 16, innen))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if inhalt != null:
		p.add_child(inhalt)
	return p

## Vertiefte, dunkle Flaeche fuer Text und Listen.
static func mulde(inhalt: Control = null) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", stil("mulde", 16, 16))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if inhalt != null:
		p.add_child(inhalt)
	return p

static func rollen(inhalt: Control) -> ScrollContainer:
	var s := ScrollContainer.new()
	# Damit ein Wischen auf dem Inhalt die Liste rollt statt vom Inhalt verschluckt zu werden.
	inhalt.mouse_filter = Control.MOUSE_FILTER_PASS
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.add_child(inhalt)
	return s

static func fuelle(c: Control) -> Control:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return c

## Hintergrund plus Rand; gibt die Spalte zurueck, in die der Bildschirm seinen Inhalt legt.
## Der Rand beachtet Aussparungen des Displays (Kamera, runde Ecken).
static func grund(bildschirm: Control) -> VBoxContainer:
	fuelle(bildschirm)
	var bg := ColorRect.new()
	bg.color = HINTERGRUND
	bildschirm.add_child(fuelle(bg))
	var m := rand_behaelter(bildschirm)
	bildschirm.add_child(fuelle(m))
	var v := spalte()
	m.add_child(v)
	return v

## Wie grund(), aber mit einem Kopf (z. B. der Buehne), der randlos ueber die volle Breite geht.
## Ueber dem Kopf bleibt nur die Aussparung des Displays frei.
static func grund_mit_kopf(bildschirm: Control, kopf: Control) -> VBoxContainer:
	fuelle(bildschirm)
	var bg := ColorRect.new()
	bg.color = HINTERGRUND
	bildschirm.add_child(fuelle(bg))
	var aussen := VBoxContainer.new()
	aussen.add_theme_constant_override("separation", 0)
	bildschirm.add_child(fuelle(aussen))
	var r := sichere_raender(bildschirm)
	if r.x > RAND:
		var luft := Control.new()
		luft.custom_minimum_size.y = r.x - RAND
		aussen.add_child(luft)
	aussen.add_child(kopf)
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", RAND)
	m.add_theme_constant_override("margin_right", RAND)
	m.add_theme_constant_override("margin_top", ABSTAND)
	m.add_theme_constant_override("margin_bottom", r.y)
	m.size_flags_vertical = Control.SIZE_EXPAND_FILL
	aussen.add_child(m)
	var v := spalte()
	m.add_child(v)
	return v

## Rand oben/unten inklusive Aussparungen des Displays (Kamera, runde Ecken, Gestenleiste).
static func sichere_raender(c: Control) -> Vector2i:
	var oben := RAND
	var unten := RAND
	if OS.has_feature("mobile") and c.is_inside_tree():
		var sicher := DisplayServer.get_display_safe_area()
		var fenster := DisplayServer.window_get_size()
		if fenster.y > 0 and sicher.size.y > 0:
			var faktor := c.get_viewport_rect().size.y / float(fenster.y)
			oben += int(sicher.position.y * faktor)
			unten += int(maxi(fenster.y - sicher.end.y, 0) * faktor)
	return Vector2i(oben, unten)

static func rand_behaelter(c: Control) -> MarginContainer:
	var m := MarginContainer.new()
	var r := sichere_raender(c)
	m.add_theme_constant_override("margin_left", RAND)
	m.add_theme_constant_override("margin_right", RAND)
	m.add_theme_constant_override("margin_top", r.x)
	m.add_theme_constant_override("margin_bottom", r.y)
	return m

static func leere(n: Node) -> void:
	for k in n.get_children():
		n.remove_child(k)
		k.queue_free()

## Fenster ueber dem Bildschirm: abgedunkelter Hintergrund, Inhalt unten (Daumenbereich).
static func ueberlagerung(eltern: Control, name: String) -> VBoxContainer:
	schliesse(eltern, name)   # nie zwei Fenster mit demselben Namen
	var o := Control.new()
	o.name = name
	eltern.add_child(fuelle(o))
	var dunkel := ColorRect.new()
	dunkel.color = Color(0, 0, 0, 0.72)
	dunkel.mouse_filter = Control.MOUSE_FILTER_STOP
	o.add_child(fuelle(dunkel))
	var m := rand_behaelter(eltern)
	o.add_child(fuelle(m))
	var aussen := spalte()
	aussen.alignment = BoxContainer.ALIGNMENT_END
	m.add_child(aussen)
	var v := spalte()
	var p := flaeche(v)
	p.size_flags_vertical = Control.SIZE_SHRINK_END
	aussen.add_child(p)
	return v

## Fenster, das erst unterhalb von "oben" beginnt (z. B. unter der Buehne) und alles darunter verdeckt.
## Was darueber liegt, bleibt sichtbar und wird nicht abgedunkelt.
static func unterfenster(eltern: Control, name: String, oben: float) -> VBoxContainer:
	schliesse(eltern, name)
	var o := Control.new()
	o.name = name
	eltern.add_child(fuelle(o))
	o.offset_top = oben
	var bg := ColorRect.new()
	bg.color = HINTERGRUND
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	o.add_child(fuelle(bg))
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", RAND)
	m.add_theme_constant_override("margin_right", RAND)
	m.add_theme_constant_override("margin_top", ABSTAND)
	m.add_theme_constant_override("margin_bottom", sichere_raender(eltern).y)
	o.add_child(fuelle(m))
	var aussen := spalte()
	aussen.alignment = BoxContainer.ALIGNMENT_END
	m.add_child(aussen)
	var v := spalte()
	var p := flaeche(v)
	p.size_flags_vertical = Control.SIZE_SHRINK_END
	aussen.add_child(p)
	return v

static func schliesse(eltern: Control, name: String) -> void:
	var o := eltern.get_node_or_null(name)
	if o != null:
		eltern.remove_child(o)
		o.queue_free()

## Rueckfrage mit zwei Knoepfen. Der Knopf "ja" ruft bei_ja auf.
static func frage(eltern: Control, text: String, ja: String, nein: String, bei_ja: Callable) -> void:
	schliesse(eltern, "Frage")
	var v := ueberlagerung(eltern, "Frage")
	v.add_child(label(text))
	var j := faerbe(knopf(ja, "ja"), ROT)
	j.pressed.connect(func() -> void:
		schliesse(eltern, "Frage")
		bei_ja.call())
	v.add_child(j)
	var n := knopf(nein, "nein")
	n.pressed.connect(func() -> void: schliesse(eltern, "Frage"))
	v.add_child(n)

static func hinweis(eltern: Control, text: String) -> void:
	schliesse(eltern, "Hinweis")
	var v := ueberlagerung(eltern, "Hinweis")
	v.add_child(label(text))
	var ok := knopf("OK", "ok")
	ok.pressed.connect(func() -> void: schliesse(eltern, "Hinweis"))
	v.add_child(ok)
