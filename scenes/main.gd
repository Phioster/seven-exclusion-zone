extends Control
## Wurzel des Spiels. Wechselt spaeter zwischen den Bildschirmen.

func _ready() -> void:
	var l := Label.new()
	l.text = "SEVEN\nEXCLUSION ZONE"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.add_theme_font_size_override("font_size", 56)
	add_child(l)
