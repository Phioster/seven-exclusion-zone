class_name ItemStack
extends RefCounted
## Ein Stapel gleicher Gegenstaende.

var id := ""
var n := 1:
	set(v):
		n = v
		# Verbrauch geht zuerst vom Gefundenen ab; mitgebracht kann nie mehr sein als vorhanden.
		if mit > n:
			mit = maxi(n, 0)
var zustand := 100.0        ## 0..100, wichtig bei Waffen und Ruestung
var mit := 0                ## wie viele von n mitgebracht sind; der Rest wurde im Raid gefunden
## true, wenn der ganze Stapel mitgebracht ist. Setzen markiert den ganzen Stapel.
var gebracht: bool:
	get:
		return n > 0 and mit >= n
	set(v):
		mit = n if v else 0
## Woher der Gegenstand stammt: "" (unbekannt/gekauft/Startpaket), "fund" (im Raid gefunden),
## spaeter "bau" (selbst hergestellt). Auftraege koennen das verlangen.
var herkunft := ""
var geladen := 0            ## Patronen im Magazin
var geladen_gefunden := 0   ## davon im Raid gefunden
var mods := {}              ## Platz -> Item-ID

static func make(item_id: String, anzahl := 1, ist_gebracht := false, z := 100.0) -> ItemStack:
	var s := ItemStack.new()
	s.id = item_id
	s.n = anzahl
	s.gebracht = ist_gebracht
	s.zustand = z
	return s

## Verbrauchsgueter, bei denen die Herkunft keine Rolle spielt und die deshalb immer zusammen stapeln.
const OHNE_HERKUNFT := ["med", "munition", "geld"]

## Markiert den Stapel als im Raid gefunden (ausser Medizin und Munition). Gibt sich selbst zurueck.
func als_fund() -> ItemStack:
	if not OHNE_HERKUNFT.has(str(data().get("kat", ""))):
		herkunft = "fund"
	return self

func data() -> Dictionary:
	return Daten.item(id)

func gewicht() -> float:
	var d := data()
	var g := float(d.get("gewicht", 0.0)) * n
	if geladen > 0:
		g += float(Daten.item(str(d.get("kaliber", ""))).get("gewicht", 0.0)) * geladen
	for platz in mods:
		g += float(Daten.item(str(mods[platz])).get("gewicht", 0.0))
	return g

func kopie() -> ItemStack:
	return ItemStack.from_dict(to_dict())

func to_dict() -> Dictionary:
	return {"id": id, "n": n, "z": zustand, "b": gebracht, "nb": mit, "h": herkunft, "l": geladen, "lf": geladen_gefunden, "m": mods.duplicate()}

static func from_dict(d: Dictionary) -> ItemStack:
	var s := ItemStack.new()
	s.id = str(d.get("id", ""))
	s.n = int(d.get("n", 1))
	s.zustand = float(d.get("z", 100.0))
	if d.has("nb"):
		s.mit = clampi(int(d.nb), 0, s.n)
	else:
		s.gebracht = bool(d.get("b", false))
	s.herkunft = str(d.get("h", ""))
	s.geladen = int(d.get("l", 0))
	s.geladen_gefunden = int(d.get("lf", 0))
	var m: Dictionary = d.get("m", {})
	for k in m:
		s.mods[str(k)] = str(m[k])
	return s
