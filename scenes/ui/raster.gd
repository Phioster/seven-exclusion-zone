class_name Raster
extends GridContainer
## Inventar als Raster: ein Fach pro Platz, belegte Faecher zeigen ihren Stapel.

signal gewaehlt(index: int)
signal gehalten(fach: Fach)

const ABSTAND := 8

var kante := 128
var praefix := "fach"

func _init(spalten := 5, fach_kante := 128, namen := "fach") -> void:
	columns = spalten
	kante = fach_kante
	praefix = namen
	add_theme_constant_override("h_separation", ABSTAND)
	add_theme_constant_override("v_separation", ABSTAND)
	mouse_filter = Control.MOUSE_FILTER_PASS

## Zeigt die Stapel; es gibt mindestens "plaetze" Faecher, bei mehr Stapeln entsprechend mehr.
func zeige(stapel: Array, plaetze: int, rand := Color(0, 0, 0, 0)) -> void:
	var soll := maxi(plaetze, stapel.size())
	while get_child_count() > soll:
		var k := get_child(get_child_count() - 1)
		remove_child(k)
		k.queue_free()
	while get_child_count() < soll:
		var i := get_child_count()
		var f := Fach.new(kante)
		f.name = "%s_%d" % [praefix, i]
		f.zone = praefix
		f.platz = i
		f.gehalten.connect(func(x: Fach) -> void: gehalten.emit(x))
		f.pressed.connect(func() -> void:
			if not f.leer():
				gewaehlt.emit(i))
		add_child(f)
	for i in soll:
		var f := get_child(i) as Fach
		f.setze_rand(rand)
		f.zeige(stapel[i] if i < stapel.size() else null)
		f.markiere(false)
		f.disabled = false
		f.modulate.a = 1.0

func markiere(index: int) -> void:
	for i in get_child_count():
		(get_child(i) as Fach).markiere(i == index)

## Sperrt alle belegten Faecher, fuer die "erlaubt" falsch liefert (z. B. im Kampf alles ausser Verbrauchbarem).
func sperre_ausser(erlaubt: Callable) -> void:
	for i in get_child_count():
		var f := get_child(i) as Fach
		if f.leer():
			continue
		var ok: bool = erlaubt.call(f.stapel)
		f.disabled = not ok
		f.modulate.a = 1.0 if ok else 0.35
