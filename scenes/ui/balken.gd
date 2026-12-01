class_name Balken
extends HBoxContainer
## Ein beschrifteter Wertebalken (Leben, Hunger ...).

var _name_label: Label
var _bar: ProgressBar
var _wert_label: Label

func _init(titel := "", farbe := UI.GRUEN) -> void:
	add_theme_constant_override("separation", 10)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_label = UI.label(titel, UI.SCHRIFT_KLEIN, UI.TEXT_MATT)
	_name_label.custom_minimum_size.x = 130
	_name_label.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_name_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	add_child(_name_label)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(0, 22)
	_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var fill := StyleBoxFlat.new()
	fill.bg_color = farbe
	fill.set_corner_radius_all(4)
	_bar.add_theme_stylebox_override("fill", fill)
	add_child(_bar)
	_wert_label = UI.label("", UI.SCHRIFT_KLEIN)
	_wert_label.custom_minimum_size.x = 70
	_wert_label.size_flags_horizontal = Control.SIZE_SHRINK_END
	_wert_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_wert_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	add_child(_wert_label)

## Fuer zweispaltige Anzeige: schmalere Beschriftung.
func schmal() -> void:
	_name_label.custom_minimum_size.x = 112
	_wert_label.custom_minimum_size.x = 50

func setze(wert: float, maximum := 100.0) -> void:
	_bar.max_value = maximum
	_bar.value = clampf(wert, 0.0, maximum)
	_wert_label.text = str(int(ceil(wert)))

func wert() -> float:
	return _bar.value
