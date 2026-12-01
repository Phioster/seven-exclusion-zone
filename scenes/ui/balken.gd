class_name Balken
extends HBoxContainer
## Ein Wertebalken (Leben, Hunger ...): Sinnbild oder Wort, Segmentbalken in einer Mulde, Zahl.

const SEGMENT := 24   ## Abstand der Trennstriche (6 Oberflaechen-Pixel)
const RAND := 8       ## Rand der Mulde

var farbe := UI.GRUEN
var _name_label: Label
var _sinnbild: TextureRect
var _bar: Control
var _wert_label: Label
var _wert := 0.0
var _max := 100.0

func _init(titel := "", balken_farbe := UI.GRUEN, sinnbild := "") -> void:
	farbe = balken_farbe
	add_theme_constant_override("separation", 8)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tooltip_text = titel
	var pfad := "%ssinn_%s.png" % [UI.THEMA_PFAD, sinnbild]
	if sinnbild != "" and ResourceLoader.exists(pfad):
		var m := PanelContainer.new()
		m.add_theme_stylebox_override("panel", UI.stil("mulde", 8, 4))
		m.custom_minimum_size = Vector2(36, 36)
		m.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_sinnbild = TextureRect.new()
		_sinnbild.name = "sinnbild"
		_sinnbild.texture = load(pfad)
		_sinnbild.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		_sinnbild.mouse_filter = Control.MOUSE_FILTER_IGNORE
		m.add_child(_sinnbild)
		add_child(m)
	else:
		_name_label = UI.label(titel, UI.SCHRIFT_KLEIN, UI.TEXT_MATT)
		_name_label.name = "wort"
		_name_label.custom_minimum_size.x = 130
		_name_label.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		_name_label.autowrap_mode = TextServer.AUTOWRAP_OFF
		add_child(_name_label)
	_bar = Control.new()
	_bar.name = "fuellung"
	_bar.custom_minimum_size = Vector2(0, 28)
	_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bar.draw.connect(_zeichne)
	add_child(_bar)
	_wert_label = UI.label("", UI.SCHRIFT_KLEIN)
	_wert_label.custom_minimum_size.x = 56
	_wert_label.size_flags_horizontal = Control.SIZE_SHRINK_END
	_wert_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_wert_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	add_child(_wert_label)

## Fuer zweispaltige Anzeige: schmalere Beschriftung.
func schmal() -> void:
	if _name_label != null:
		_name_label.custom_minimum_size.x = 112
	_wert_label.custom_minimum_size.x = 44

## Breite der Fuellung in Pixeln beim jetzigen Wert.
func fuellbreite() -> float:
	var innen := maxf(_bar.size.x - 2.0 * RAND, 0.0)
	return innen * (clampf(_wert, 0.0, _max) / _max if _max > 0.0 else 0.0)

func _zeichne() -> void:
	var g := _bar.size
	_bar.draw_style_box(UI.stil("mulde", 8, 0), Rect2(Vector2.ZERO, g))
	var b := fuellbreite()
	var h := g.y - 2.0 * RAND
	if b > 0.0:
		_bar.draw_rect(Rect2(RAND, RAND, b, h), farbe)
		_bar.draw_rect(Rect2(RAND, RAND, b, 4), farbe.lightened(0.25))
	var x := RAND + SEGMENT
	while x < g.x - RAND:
		_bar.draw_rect(Rect2(x - 4, RAND, 4, h), UI.SCHATTEN)
		x += SEGMENT

func setze(wert: float, maximum := 100.0) -> void:
	_max = maximum
	_wert = clampf(wert, 0.0, maximum)
	_wert_label.text = str(int(ceil(wert)))
	_bar.queue_redraw()

func wert() -> float:
	return _wert
