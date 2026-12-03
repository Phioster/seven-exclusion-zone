class_name Schnellreihe
extends HBoxContainer
## Die sechs Schnellfaecher: je ein Fach fuer eine verbrauchbare Art, mit Bild und Menge im Rucksack.
## Kennt keine Regeln – meldet nur, welches Fach getippt wurde.

signal getippt(platz: int)
signal gehalten(fach: Fach)

var _faecher: Array[Fach] = []

func _init(praefix := "schnell", kante := 100) -> void:
	name = "%sreihe" % praefix
	add_theme_constant_override("separation", 8)
	alignment = BoxContainer.ALIGNMENT_CENTER
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i in Charakter.SCHNELL_PLAETZE:
		var f := Fach.new(kante)
		f.name = "%s_%d" % [praefix, i]
		f.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		f.pressed.connect(func() -> void: getippt.emit(i))
		f.zone = "schnell"
		f.platz = i
		f.gehalten.connect(func(x: Fach) -> void: gehalten.emit(x))
		add_child(f)
		_faecher.append(f)

func zeige(c: Charakter) -> void:
	for i in _faecher.size():
		var f := _faecher[i]
		var id := c.schnell_id(i) if c != null else ""
		if not Charakter.schnell_tauglich(id):
			f.zeige(null)
			f.modulate = Color.WHITE
			continue
		var menge := c.schnell_menge(i)
		f.zeige(ItemStack.make(id, maxi(menge, 1)))
		# Aufgebraucht: das Fach bleibt zugewiesen, aber grau.
		f.modulate = Color(1, 1, 1, 1.0 if menge > 0 else 0.35)

## Menge, die ein Fach gerade zeigt (0 = leer oder aufgebraucht). Fuer Tests und Anzeigen.
func menge(platz: int) -> int:
	if platz < 0 or platz >= _faecher.size() or _faecher[platz].leer() or _faecher[platz].modulate.a < 1.0:
		return 0
	return _faecher[platz].stapel.n
