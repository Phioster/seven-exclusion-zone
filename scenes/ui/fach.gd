class_name Fach
extends Button
## Ein Fach im Inventar-Raster: Bild, Menge, Zustand und Raidfund-Ecke eines Stapels.

## Gehalten statt getippt: das Fach will gezogen werden.
signal gehalten(fach: Fach)

const HALTE_ZEIT := 0.28      ## Sekunden, bis aus dem Druck ein Ziehen wird
const HALTE_SPIEL := 14.0     ## so weit darf der Finger dabei wandern, sonst ist es ein Wischen

var stapel: ItemStack
var zone := ""                ## wozu das Fach gehoert ("inv", "lager", ...); leer = nicht ziehbar
var platz: Variant = -1       ## Index im Raster oder Name des Ausruestungsplatzes
var _druck := 0               ## zaehlt jeden Druck, damit ein alter Zeitgeber nichts ausloest
var _druck_ort := Vector2.ZERO
var _bild: TextureRect
var _kurz: Label
var _menge: Label
var _zustand: ProgressBar
var _fund: Polygon2D
var _wahl: Panel
var _rahmen: Panel   ## farbiger Rand aus setze_rand, liegt ueber der Mulde
var _rand := Color(0, 0, 0, 0)
var leer_text := ""   ## Beschriftung, wenn das Fach leer ist (z. B. Name des Ausruestungsplatzes)

static func _kasten(farbe: Color, kante: Color, breite := 2) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = farbe
	s.border_color = kante
	s.set_border_width_all(breite)
	s.draw_center = farbe.a > 0.0
	return s

func _init(kante := 128) -> void:
	custom_minimum_size = Vector2(kante, kante)
	focus_mode = Control.FOCUS_NONE
	clip_contents = true
	# Damit ein Wischen auf einem Fach die Liste rollt.
	mouse_filter = Control.MOUSE_FILTER_PASS
	var innen := int(kante * 0.09)
	_bild = TextureRect.new()
	_bild.name = "bild"
	_bild.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_bild.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bild.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(UI.fuelle(_bild))
	_bild.offset_left = innen
	_bild.offset_top = innen
	_bild.offset_right = -innen
	_bild.offset_bottom = -innen
	_kurz = UI.label("", UI.SCHRIFT_WINZIG, UI.TEXT)
	_kurz.name = "kurz"
	_kurz.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_kurz.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_kurz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_kurz.clip_text = true
	add_child(UI.fuelle(_kurz))
	_kurz.offset_left = 4
	_kurz.offset_right = -4
	_zustand = ProgressBar.new()
	_zustand.name = "zustand"
	_zustand.show_percentage = false
	_zustand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_zustand.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_zustand.offset_top = -10
	_zustand.offset_left = 6
	_zustand.offset_right = -6
	_zustand.offset_bottom = -4
	var leer := StyleBoxFlat.new()
	leer.bg_color = Color(0, 0, 0, 0.6)
	_zustand.add_theme_stylebox_override("background", leer)
	add_child(_zustand)
	_menge = UI.label("", UI.SCHRIFT_KLEIN if kante >= 96 else UI.SCHRIFT_WINZIG, UI.TEXT)
	_menge.name = "menge"
	_menge.autowrap_mode = TextServer.AUTOWRAP_OFF
	_menge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_menge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menge.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	_menge.add_theme_constant_override("outline_size", 6)
	_menge.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_menge.offset_top = -40
	_menge.offset_right = -8
	_menge.offset_bottom = -10
	add_child(_menge)
	_fund = Polygon2D.new()
	_fund.name = "fund"
	var e := kante * 0.2
	_fund.polygon = PackedVector2Array([Vector2(0, 0), Vector2(e, 0), Vector2(0, e)])
	_fund.color = UI.GELB
	add_child(_fund)
	_rahmen = Panel.new()
	_rahmen.name = "rand"
	_rahmen.visible = false
	_rahmen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(UI.fuelle(_rahmen))
	_wahl = Panel.new()
	_wahl.name = "wahl"
	_wahl.visible = false
	_wahl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wahl.add_theme_stylebox_override("panel", _kasten(Color(0, 0, 0, 0), UI.TEXT, 4))
	add_child(UI.fuelle(_wahl))
	zeige(null)

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_druck += 1
		if not (e as InputEventMouseButton).pressed or zone == "" or stapel == null or disabled:
			return
		_druck_ort = (e as InputEventMouseButton).global_position
		var nr := _druck
		get_tree().create_timer(HALTE_ZEIT).timeout.connect(func() -> void:
			if nr == _druck and is_inside_tree() and stapel != null:
				gehalten.emit(self))
	elif e is InputEventMouseMotion and (e as InputEventMouseMotion).global_position.distance_to(_druck_ort) > HALTE_SPIEL:
		_druck += 1

func leer() -> bool:
	return stapel == null

func setze_rand(farbe: Color) -> void:
	_rand = farbe

func zeige(s: ItemStack) -> void:
	stapel = s
	var bild := "fach" if s != null else "fach_leer"
	for zustand_name in ["normal", "hover", "focus", "disabled"]:
		add_theme_stylebox_override(zustand_name, UI.stil(bild, 8, 0))
	# Gedrueckt wird ein belegtes Fach dunkel: so sieht man jeden Tipp.
	add_theme_stylebox_override("pressed", UI.stil("fach_leer", 8, 0))
	_rahmen.visible = _rand.a > 0.0 and s != null
	if _rahmen.visible:
		_rahmen.add_theme_stylebox_override("panel", _kasten(Color(0, 0, 0, 0), _rand, 4))
	_bild.visible = false
	_kurz.visible = false
	_menge.visible = false
	_zustand.visible = false
	_fund.visible = false
	if s == null:
		_kurz.text = leer_text
		_kurz.visible = leer_text != ""
		_kurz.add_theme_color_override("font_color", UI.TEXT_MATT)
		return
	_kurz.add_theme_color_override("font_color", UI.TEXT)
	var d := s.data()
	_kurz.text = str(d.get("name", s.id))
	if Bilder.hat("item", s.id):
		_bild.texture = Bilder.hole("item", s.id)
		_bild.visible = true
	else:
		_kurz.visible = true
	_menge.text = str(s.n)
	_menge.visible = s.n > 1
	var kat := str(d.get("kat", ""))
	if kat == "waffe" or kat == "ruestung":
		_zustand.visible = true
		_zustand.value = s.zustand
		var fuell := StyleBoxFlat.new()
		fuell.bg_color = UI.GRUEN if s.zustand >= 50.0 else (UI.GELB if s.zustand >= 25.0 else UI.ROT)
		_zustand.add_theme_stylebox_override("fill", fuell)
	_fund.visible = s.herkunft == "fund"

func markiere(an: bool) -> void:
	_wahl.visible = an and stapel != null
