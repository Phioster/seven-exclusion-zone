class_name Buehne
extends Control
## Das Bild ueber dem Raid: Schauplatz, Spielfigur, Gegner, Licht und Wetter.
## Zeigt nur, was BuehneZustand vorgibt; kennt keine Regeln.

signal gegner_getippt(index: int)

const PIXEL := 4
const PIXEL_ENG := 3   ## Gegner bei drei Gegnern
const BREITE := 720.0
const HOEHE := 400.0
const SCHILD_UEBERHANG := 20.0   ## so weit ragt das Ortsschild unter das Bild
const SCHILD_BREITE := 560.0     ## breiter wird das Ortsschild nie
const BLENDE_ZEIT := 0.2
const LICHT := {
	"tag": Color(1, 1, 1),
	"morgen": Color(0.86, 0.83, 0.78),
	"daemmerung": Color(0.72, 0.6, 0.62),
	"nacht": Color(0.32, 0.38, 0.55),
}
const GEGNER_VERSATZ := 170.0
const GEGNER_VERSATZ_ENG := 150.0

var kopf: Label
var _hintergrund: TextureRect
var _figur: TextureRect
var _gegner: Array[Button] = []
var _gegner_index: Array[int] = [-1, -1, -1]
var _licht: ColorRect
var _schichten := {}
var _blende: ColorRect
var _kopfzeile: Label
var _schild: PanelContainer
var _rahmen: NinePatchRect
var _leiste: ColorRect
var _tween: Tween
var _ort := ""
var _abstand := GEGNER_VERSATZ

func _init() -> void:
	name = "Buehne"
	custom_minimum_size = Vector2(0, HOEHE + SCHILD_UEBERHANG)
	size_flags_horizontal = Control.SIZE_FILL
	clip_contents = true
	var grund := ColorRect.new()
	grund.color = Color("0e1110")
	grund.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(UI.fuelle(grund))
	_hintergrund = TextureRect.new()
	_hintergrund.name = "hintergrund"
	_hintergrund.stretch_mode = TextureRect.STRETCH_SCALE
	_hintergrund.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hintergrund.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hintergrund.size = Vector2(BREITE, HOEHE)
	add_child(_hintergrund)
	# Der Nebel liegt hinter Figur und Gegnern, damit sie klar erkennbar bleiben.
	var nebel := BuehneSchicht.new("nebel")
	nebel.visible = false
	_schichten["nebel"] = nebel
	add_child(nebel)
	# Hintere Gegner zuerst, damit der vorderste oben liegt.
	for i in [1, 2, 0]:
		var b := Button.new()
		b.name = "gegner_%d" % i
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.visible = false
		for zustand in ["normal", "hover", "pressed", "focus", "disabled"]:
			b.add_theme_stylebox_override(zustand, StyleBoxEmpty.new())
		var bild := TextureRect.new()
		bild.name = "bild"
		bild.stretch_mode = TextureRect.STRETCH_SCALE
		bild.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bild.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(bild)
		var leben := ProgressBar.new()
		leben.name = "leben"
		leben.show_percentage = false
		leben.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var fuell := StyleBoxFlat.new()
		fuell.bg_color = UI.ROT
		leben.add_theme_stylebox_override("fill", fuell)
		var leer := StyleBoxFlat.new()
		leer.bg_color = Color(0, 0, 0, 0.6)
		leben.add_theme_stylebox_override("background", leer)
		b.add_child(leben)
		var schild := UI.label("", UI.SCHRIFT_WINZIG, UI.TEXT)
		schild.name = "name"
		schild.autowrap_mode = TextServer.AUTOWRAP_OFF
		schild.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		schild.mouse_filter = Control.MOUSE_FILTER_IGNORE
		schild.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
		schild.add_theme_constant_override("outline_size", 6)
		b.add_child(schild)
		var ziel := Panel.new()
		ziel.name = "ziel"
		ziel.visible = false
		ziel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var rahmen := StyleBoxFlat.new()
		rahmen.bg_color = Color(0, 0, 0, 0)
		rahmen.border_color = UI.GELB
		rahmen.set_border_width_all(4)
		ziel.add_theme_stylebox_override("panel", rahmen)
		b.add_child(UI.fuelle(ziel))
		b.pressed.connect(func() -> void:
			if _gegner_index[i] >= 0:
				gegner_getippt.emit(_gegner_index[i]))
		add_child(b)
	for i in 3:
		_gegner.append(get_node("gegner_%d" % i) as Button)
	_figur = TextureRect.new()
	_figur.name = "figur"
	_figur.stretch_mode = TextureRect.STRETCH_SCALE
	_figur.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_figur.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_figur)
	for art in ["regen", "kaelte"]:
		var s := BuehneSchicht.new(art)
		s.visible = false
		_schichten[art] = s
		add_child(s)
	_licht = ColorRect.new()
	_licht.name = "licht"
	_licht.color = Color.WHITE
	_licht.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_MUL
	_licht.material = mat
	add_child(UI.fuelle(_licht))
	var rauschen := BuehneSchicht.new("rauschen")
	rauschen.visible = false
	_schichten["rauschen"] = rauschen
	add_child(rauschen)
	_blende = ColorRect.new()
	_blende.name = "blende"
	_blende.color = Color(0.05, 0.07, 0.06, 0.0)
	_blende.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(UI.fuelle(_blende))
	var leiste := ColorRect.new()
	_leiste = leiste
	leiste.name = "kopf_leiste"
	leiste.color = Color(0.03, 0.04, 0.04, 0.72)
	leiste.mouse_filter = Control.MOUSE_FILTER_IGNORE
	leiste.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	leiste.offset_bottom = 44
	add_child(leiste)
	kopf = UI.label("", UI.SCHRIFT_KLEIN, UI.TEXT)
	kopf.name = "buehne_kopf"
	kopf.autowrap_mode = TextServer.AUTOWRAP_OFF
	kopf.clip_text = true
	kopf.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	kopf.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	kopf.offset_left = UI.RAND
	kopf.offset_right = -UI.RAND
	kopf.offset_bottom = 44
	add_child(kopf)
	# Blechrahmen liegt ueber dem Rand des Bildes.
	_rahmen = NinePatchRect.new()
	_rahmen.name = "rahmen"
	_rahmen.texture = load(UI.THEMA_PFAD + "rahmen.png") if ResourceLoader.exists(UI.THEMA_PFAD + "rahmen.png") else null
	for seite in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		_rahmen.set_patch_margin(seite, 16)
	_rahmen.axis_stretch_horizontal = NinePatchRect.AXIS_STRETCH_MODE_TILE
	_rahmen.axis_stretch_vertical = NinePatchRect.AXIS_STRETCH_MODE_TILE
	_rahmen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rahmen)
	# Ortsschild: ein eigenes Blech, das unten aus dem Rahmen ragt.
	_schild = PanelContainer.new()
	_schild.name = "schild"
	_schild.add_theme_stylebox_override("panel", UI.stil("schild", 16, 12))
	_schild.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_schild.visible = false
	_kopfzeile = UI.label("", UI.SCHRIFT_SCHILD, UI.GELB)
	_kopfzeile.name = "kopfzeile"
	_kopfzeile.uppercase = true
	_kopfzeile.autowrap_mode = TextServer.AUTOWRAP_OFF
	_kopfzeile.clip_text = true
	_kopfzeile.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_kopfzeile.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_schild.add_child(_kopfzeile)
	add_child(_schild)
	# Licht, Wetter und Blende decken nur das Bild, nicht den Streifen, in den das Ortsschild ragt.
	for schicht in [_licht, _blende] + _schichten.values():
		(schicht as Control).offset_bottom = -SCHILD_UEBERHANG
	resized.connect(_ordne)

func _einstellungen() -> Node:
	return get_node_or_null("/root/Einstellungen") if is_inside_tree() else null

## Auf breiten Geraeten sitzt das Bild mittig; die Seiten bleiben dunkel.
func _versatz() -> float:
	return maxf((size.x - BREITE) / 2.0, 0.0)

func _stelle(t: TextureRect, tex: Texture2D, pixel := PIXEL) -> Vector2:
	t.texture = tex
	var g := Vector2(tex.get_width(), tex.get_height()) * pixel
	t.size = g
	return g

func _ordne() -> void:
	var x0 := _versatz()
	_hintergrund.position = Vector2(x0, 0)
	var bild_breite := minf(BREITE, size.x) if size.x > 0.0 else BREITE
	_rahmen.position = Vector2(x0, 0)
	_rahmen.size = Vector2(bild_breite, HOEHE)
	# Das Schild ist so breit wie sein Text, aber nie breiter als erlaubt; zu langer Text wird abgeschnitten.
	var text_breite := UI.schrift().get_string_size(_kopfzeile.text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, UI.SCHRIFT_SCHILD).x
	var breite := minf(text_breite + 64.0, minf(SCHILD_BREITE, bild_breite - 32.0))
	var hoehe := maxf(64.0, _schild.get_combined_minimum_size().y)
	_schild.size = Vector2(breite, hoehe)
	_schild.position = Vector2(x0 + (bild_breite - breite) / 2.0, HOEHE + SCHILD_UEBERHANG - hoehe)
	if _figur.texture != null:
		_figur.position = Vector2(x0 + 20, HOEHE - 8 - _figur.size.y)
	for i in _gegner.size():
		var b := _gegner[i]
		var g := b.size
		var hinten := 16.0 if i == 1 else 0.0
		b.position = Vector2(x0 + BREITE - 16 - g.x - i * _abstand, HOEHE - 8 - hinten - g.y)

func zeige(z: Dictionary, sofort := false) -> void:
	var ort := str(z.get("ort", ""))
	_hintergrund.texture = Bilder.hole("ort", ort)
	var fig := str(z.get("figur", ""))
	_stelle(_figur, Bilder.hole("figur", fig if Bilder.hat("figur", fig) else "standard"))
	_figur.visible = not bool(z.get("ohne_figur", false))
	_leiste.visible = kopf.text != ""
	var gegner: Array = z.get("gegner", [])
	for i in _gegner.size():
		var b := _gegner[i]
		b.visible = i < gegner.size()
		_gegner_index[i] = -1
		if not b.visible:
			continue
		var g: Dictionary = gegner[i]
		_gegner_index[i] = int(g.get("index", i))
		var bild := b.get_node("bild") as TextureRect
		# Zu dritt stehen die Gegner etwas kleiner, damit sie nebeneinander passen und die Figur frei bleibt.
		var groesse := _stelle(bild, Bilder.gegner_bild(str(g.get("id", "")), int(g.get("variante", 0))), PIXEL_ENG if gegner.size() >= 3 else PIXEL)
		b.custom_minimum_size = groesse
		b.size = groesse
		var leben := b.get_node("leben") as ProgressBar
		leben.position = Vector2((groesse.x - 110) / 2.0, -22)
		leben.size = Vector2(110, 14)
		leben.max_value = maxf(float(g.get("max", 1.0)), 0.001)
		leben.value = float(g.get("leben", 0.0))
		var schild := b.get_node("name") as Label
		schild.text = str(g.get("name", ""))
		# Der mittlere Name sitzt hoeher, damit sich die Namen nicht verdecken.
		schild.position = Vector2(-40, -52 - (26 if i == 1 else 0))
		schild.size = Vector2(groesse.x + 80, 28)
	_abstand = GEGNER_VERSATZ_ENG if gegner.size() >= 3 else GEGNER_VERSATZ
	_ordne()
	_licht.color = LICHT.get(str(z.get("licht", "tag")), Color.WHITE)
	var wetter := str(z.get("wetter", "klar"))
	var e := _einstellungen()
	var bewegt: bool = e == null or bool(e.get("effekte"))
	for art in _schichten:
		var s: BuehneSchicht = _schichten[art]
		s.visible = (art == wetter) or (art == "rauschen" and bool(z.get("strahlung", false)))
		s.bewege(bewegt and s.visible)
		s.queue_redraw()
	var name_text := str(z.get("ort_name", ""))
	_kopfzeile.text = name_text
	_schild.visible = name_text != ""
	_ordne()
	if ort != _ort and _ort != "" and not sofort and bewegt and is_inside_tree():
		_blende_ueber()
	_ort = ort

func _blende_ueber() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_blende.color.a = 0.7
	_tween = create_tween()
	_tween.tween_property(_blende, "color:a", 0.0, BLENDE_ZEIT)

## Laesst ein Bild kurz aufblitzen: index = Platz des Gegners auf der Buehne, -1 = die Figur.
func treffer(index: int) -> void:
	var ziel: CanvasItem = _figur
	if index >= 0 and index < _gegner.size():
		ziel = _gegner[index]
	if not is_inside_tree() or not ziel.visible:
		return
	ziel.modulate = Color(2.2, 2.2, 2.2)
	create_tween().tween_property(ziel, "modulate", Color.WHITE, 0.15)

func _platz(kampf_index: int) -> int:
	return _gegner_index.find(kampf_index) if kampf_index >= 0 else -1

## Markiert den Gegner mit diesem Kampf-Index als gewaehltes Ziel; -1 = keiner.
func markiere(kampf_index: int) -> void:
	var platz := _platz(kampf_index)
	for i in _gegner.size():
		(_gegner[i].get_node("ziel") as CanvasItem).visible = i == platz and _gegner[i].visible

## Wie treffer(), aber mit dem Kampf-Index des Gegners.
func treffer_kampf(kampf_index: int) -> void:
	var platz := _platz(kampf_index)
	if platz >= 0:
		treffer(platz)
