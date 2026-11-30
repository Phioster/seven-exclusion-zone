extends Node
## Laedt alle Inhalte aus data/*.json.

const SEKTIONEN := {7: "07_kaiserfeld", 6: "06_kaltwasser", 5: "05_stellwerk"}

var _items := {}
var _item_liste: Array = []
var _gegner := {}
var _cache := {}

func _ready() -> void:
	for it in _lade("items", []):
		_items[it.id] = it
		_item_liste.append(it)
	for g in _lade("gegner", []):
		_gegner[g.id] = g

func _lade(name: String, ersatz: Variant) -> Variant:
	var v: Variant = tabelle(name)
	return ersatz if v == null else v

## Rohe JSON-Datei data/<name>.json. Fehlt sie oder ist sie kaputt: null.
func tabelle(name: String) -> Variant:
	if _cache.has(name):
		return _cache[name]
	var path := "res://data/%s.json" % name
	var v: Variant = null
	if FileAccess.file_exists(path):
		v = JSON.parse_string(FileAccess.get_file_as_string(path))
		if v == null:
			push_error("Daten kaputt: " + path)
	_cache[name] = v
	return v

func item(id: String) -> Dictionary:
	return _items.get(id, {})

func has_item(id: String) -> bool:
	return _items.has(id)

func all_items() -> Array:
	return _item_liste

func gegner(id: String) -> Dictionary:
	return _gegner.get(id, {})

func sektion(nr: int) -> Dictionary:
	if not SEKTIONEN.has(nr):
		return {}
	var v: Variant = tabelle("sektionen/" + SEKTIONEN[nr])
	return v if v is Dictionary else {}
