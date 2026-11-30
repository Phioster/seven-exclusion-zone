class_name Charakter
extends RefCounted
## Ein Spielcharakter: Name, Startpaket, Modus, Fortschritt, Inventar, Lager, Werte.

const LAGER_PLAETZE := 30
const MAX_NAME := 16
const START_MINUTEN := 480   ## 08:00
const XP_PRO_LEVEL := 50.0

var name := "Namenlos"
var paket := "streuner"
var hart := false
var xp := 0
var karma := 0
var vorteile: Array[String] = []
var inventar := Inventar.new()
var lager: Array[ItemStack] = []
var werte := Werte.new()
var minuten := START_MINUTEN

static func paket_daten(paket_id: String) -> Dictionary:
	var liste: Variant = Daten.tabelle("pakete")
	if liste is Array:
		for p in liste:
			if p.id == paket_id:
				return p
	return {}

static func saubere_name(roh: String) -> String:
	var n := roh.strip_edges().left(MAX_NAME).strip_edges()
	return "Namenlos" if n == "" else n

static func neu(roh_name: String, paket_id: String, ist_hart: bool) -> Charakter:
	var p := paket_daten(paket_id)
	if p.is_empty():
		paket_id = "streuner"
		p = paket_daten(paket_id)
	var c := Charakter.new()
	c.name = saubere_name(roh_name)
	c.paket = paket_id
	c.hart = ist_hart
	for v in p.get("vorteile", []):
		c.vorteile.append(str(v))
	var aus: Dictionary = p.get("ausruestung", {})
	for platz in aus:
		var s := ItemStack.make(str(aus[platz]))
		if platz == "waffe":
			s.geladen = int(p.get("geladen", 0))
			var mods: Dictionary = p.get("mods", {})
			for m in mods:
				s.mods[str(m)] = str(mods[m])
		c.inventar.set(platz, s)
	for e in p.get("items", []):
		c.inventar.add(str(e[0]), int(e[1]))
	c.aktualisiere_boni()
	return c

func hat(vorteil: String) -> bool:
	return vorteile.has(vorteil)

func level() -> int:
	return 1 + int(floor(sqrt(xp / XP_PRO_LEVEL)))

func heil_faktor() -> float:
	return 1.25 if hat("heilung_plus") else 1.0

## Tragkraft aus Level und Paket neu berechnen.
func aktualisiere_boni() -> void:
	inventar.bonus_tragkraft = float(level() - 1) + (-4.0 if hat("tragkraft_minus") else 0.0)

## Benutzt Essen, Trinken oder Medizin aus dem Rucksack. Gibt den Namen zurueck, oder "" wenn es nichts braechte.
func benutze(index: int, rng: Rng) -> String:
	if index < 0 or index >= inventar.stapel.size():
		return ""
	var s := inventar.stapel[index]
	var d := s.data()
	if not ["essen", "trinken", "med"].has(d.get("kat", "")):
		return ""
	var faktor := heil_faktor() if d.kat == "med" else 1.0
	if not werte.wirkung(d.get("wirkung", {}), faktor, rng):
		return ""
	s.n -= 1
	if s.n <= 0:
		inventar.stapel.remove_at(index)
	return str(d.name)

func uhrzeit() -> String:
	var m := minuten % 1440
	return "%02d:%02d" % [m / 60, m % 60]

func tag() -> int:
	return 1 + minuten / 1440

func to_dict() -> Dictionary:
	var l := []
	for s in lager:
		l.append(s.to_dict())
	return {"name": name, "paket": paket, "hart": hart, "xp": xp, "karma": karma, "vorteile": vorteile.duplicate(),
		"inventar": inventar.to_dict(), "lager": l, "werte": werte.to_dict(), "minuten": minuten}

static func from_dict(d: Dictionary) -> Charakter:
	var c := Charakter.new()
	c.name = saubere_name(str(d.get("name", "")))
	c.paket = str(d.get("paket", "streuner"))
	c.hart = bool(d.get("hart", false))
	c.xp = int(d.get("xp", 0))
	c.karma = int(d.get("karma", 0))
	for v in d.get("vorteile", []):
		c.vorteile.append(str(v))
	c.inventar = Inventar.from_dict(d.get("inventar", {}))
	c.inventar.verdichte()   # alte Spielstaende hatten Mitgebrachtes und Gefundenes getrennt
	for sd in d.get("lager", []):
		c.lager.append(ItemStack.from_dict(sd))
	c.werte = Werte.from_dict(d.get("werte", {}))
	c.minuten = int(d.get("minuten", START_MINUTEN))
	return c
