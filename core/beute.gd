class_name Beute
extends RefCounted
## Wuerfelt Beute aus den Tabellen in data/beute.json.

const ZUSTAND_MIN := 30.0
const ZUSTAND_MAX := 85.0

static func _tabelle(id: String) -> Dictionary:
	var alle: Variant = Daten.tabelle("beute")
	if alle is Dictionary and alle.has(id):
		return alle[id]
	return {}

## qualitaet 0..1 verschiebt die Gewichte zugunsten seltener Dinge.
static func wuerfle(tabelle_id: String, rng: Rng, qualitaet := 0.0, extra_wuerfe := 0) -> Array[ItemStack]:
	var out: Array[ItemStack] = []
	var t := _tabelle(tabelle_id)
	if t.is_empty():
		return out
	var gewichte := {}
	var eintraege: Array = t.eintraege
	for i in eintraege.size():
		var e: Dictionary = eintraege[i]
		var selten := int(Daten.item(str(e.id)).get("selten", 0))
		gewichte[i] = float(e.gewicht) * (1.0 + qualitaet * selten)
	var n := rng.randi_range(int(t.wuerfe[0]), int(t.wuerfe[1])) + extra_wuerfe
	for k in n:
		var idx: Variant = rng.pick_weighted(gewichte)
		if idx == null:
			break
		var e: Dictionary = eintraege[int(idx)]
		out.append(_stapel(str(e.id), rng.randi_range(int(e.n[0]), int(e.n[1])), rng))
	return out

static func _stapel(id: String, n: int, rng: Rng) -> ItemStack:
	var s := ItemStack.make(id, n, false).als_fund()
	if ["waffe", "ruestung"].has(Daten.item(id).get("kat", "")):
		s.zustand = snappedf(rng.randf_range(ZUSTAND_MIN, ZUSTAND_MAX), 0.1)
	return s

## Perk "Resteverwerter": Materialfunde bringen manchmal ein Stueck mehr.
static func reste(liste: Array, c: Charakter, rng: Rng) -> void:
	var chance := Boni.summe(c, "material_extra")
	if chance <= 0.0:
		return
	for s in liste:
		if str((s as ItemStack).data().get("kat", "")) == "material" and rng.chance(chance):
			s.n += 1

static func kleinfund(rng: Rng, tabelle := "kleinfund") -> ItemStack:
	var b := wuerfle(tabelle, rng)
	return b[0] if not b.is_empty() else null
