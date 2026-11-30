class_name Rng
extends RefCounted
## Zufall mit Startwert. Der Zustand laesst sich speichern und exakt fortsetzen.

var _r := RandomNumberGenerator.new()

func _init(seed_value: int = 0) -> void:
	_r.seed = seed_value

func randf() -> float:
	return _r.randf()

func randi_range(a: int, b: int) -> int:
	return _r.randi_range(a, b)

func randf_range(a: float, b: float) -> float:
	return _r.randf_range(a, b)

## p zwischen 0 und 1.
func chance(p: float) -> bool:
	if p <= 0.0:
		return false
	if p >= 1.0:
		return true
	return _r.randf() < p

## Waehlt einen Schluessel nach Gewicht. Gewichte <= 0 kommen nie. Ohne gueltige Gewichte: null.
func pick_weighted(gewichte: Dictionary) -> Variant:
	var total := 0.0
	for k in gewichte:
		var w := float(gewichte[k])
		if w > 0.0:
			total += w
	if total <= 0.0:
		return null
	var x := _r.randf() * total
	var last: Variant = null
	for k in gewichte:
		var w := float(gewichte[k])
		if w <= 0.0:
			continue
		last = k
		if x < w:
			return k
		x -= w
	return last

func pick(liste: Array) -> Variant:
	if liste.is_empty():
		return null
	return liste[_r.randi_range(0, liste.size() - 1)]

## Als Text gespeichert, weil JSON grosse Ganzzahlen nicht exakt haelt.
func to_dict() -> Dictionary:
	return {"seed": str(_r.seed), "state": str(_r.state)}

static func from_dict(d: Dictionary) -> Rng:
	var r := Rng.new(int(str(d.get("seed", "0"))))
	r._r.state = int(str(d.get("state", "0")))
	return r
