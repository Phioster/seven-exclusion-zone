class_name Bilder
extends RefCounted
## Liefert zu einer Kennung das passende Bild. Fehlt eines, kommt ein Ersatzbild,
## damit neue Daten das Spiel nie abstuerzen lassen.

const ARTEN := {
	"ort": "res://assets/orte/",
	"gegner": "res://assets/gegner/",
	"item": "res://assets/items/",
	"figur": "res://assets/figuren/",
	"haendler": "res://assets/haendler/",
	"perk": "res://assets/perks/",
}
const ERSATZ_PFAD := "res://assets/ui/ersatz.png"
## Gegner, deren Bild 64 statt 48 Pixel breit ist.
const GROSSE_GEGNER: Array[String] = []

static var _puffer: Dictionary = {}
static var _ersatz: Texture2D

static func ersatz() -> Texture2D:
	if _ersatz == null:
		if ResourceLoader.exists(ERSATZ_PFAD):
			_ersatz = load(ERSATZ_PFAD)
		if _ersatz == null:
			var bild := Image.create(32, 32, false, Image.FORMAT_RGBA8)
			bild.fill(Color("2e3833"))
			_ersatz = ImageTexture.create_from_image(bild)
	return _ersatz

static func _pfad(art: String, id: String) -> String:
	if id.is_empty() or not ARTEN.has(art):
		return ""
	return "%s%s.png" % [ARTEN[art], id]

static func hat(art: String, id: String) -> bool:
	var p := _pfad(art, id)
	return not p.is_empty() and ResourceLoader.exists(p)

static func hole(art: String, id: String) -> Texture2D:
	var p := _pfad(art, id)
	if p.is_empty():
		return ersatz()
	if _puffer.has(p):
		return _puffer[p]
	var t: Texture2D = null
	if ResourceLoader.exists(p):
		t = load(p)
	if t == null:
		t = ersatz()
	_puffer[p] = t
	return t

static func weg(nr: int) -> Texture2D:
	return hole("ort", "weg_%02d" % nr)

## Wie viele Bilder es fuer diese Kennung gibt: <id>.png, <id>_2.png, <id>_3.png ...
static func varianten(art: String, id: String) -> int:
	if not hat(art, id):
		return 0
	var n := 1
	while hat(art, "%s_%d" % [id, n + 1]):
		n += 1
	return n

## Bild eines Gegners; mehrere Gegner derselben Art bekommen der Reihe nach verschiedene Varianten.
static func gegner_bild(id: String, nr: int) -> Texture2D:
	var n := varianten("gegner", id)
	if n <= 1:
		return hole("gegner", id)
	var k := posmod(nr, n)
	return hole("gegner", id if k == 0 else "%s_%d" % [id, k + 1])
