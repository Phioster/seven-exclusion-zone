class_name Boni
extends RefCounted
## Die einzige Stelle, an der Perks und Paket-Vorteile zu Zahlen werden.
## Regeln fragen hier nach einem benannten Bonus; niemand sonst liest Perk-Stufen.
##
## Arten: "punkte" und "chance" werden addiert (summe), "senkung" wird multipliziert,
## "mehr" wird addiert und als 1 + Summe zurueckgegeben (faktor).

const KATEGORIEN: Array[String] = ["ueberleben", "kampf", "pluendern", "ausruestung", "medizin", "handel"]
const KATEGORIE_NAMEN := {"ueberleben": "Überleben", "kampf": "Kampf", "pluendern": "Plündern und Erkundung",
	"ausruestung": "Ausrüstung und Handwerk", "medizin": "Medizin und Widerstandsfähigkeit", "handel": "Handel und Basis"}
const AB_TEXT := {"werkbank": "kommt mit der Werkbank", "funk": "kommt mit der Funkstation"}
## Unter diesen Wert faellt ein Senkungs-Faktor nie, egal wie viele Quellen zusammenkommen.
const UNTERGRENZE := {"hunger_durst": 0.5, "energie_schritt": 0.5, "energie_kampf": 0.5, "strahlung": 0.3}
const UNTERGRENZE_SONST := 0.1

static func alle_perks() -> Array:
	var v: Variant = Daten.tabelle("perks")
	return v if v is Array else []

static func perk(id: String) -> Dictionary:
	for p in alle_perks():
		if str(p.id) == id:
			return p
	return {}

## Alle Quellen eines Bonus als Liste von [art, wert].
static func _quellen(c: Charakter, bonus: String) -> Array:
	var out := []
	for id in c.perks:
		var stufe := clampi(int(c.perks[id]), 0, 2)
		if stufe <= 0:
			continue
		for b in perk(str(id)).get("boni", []):
			if str(b.bonus) == bonus:
				out.append([str(b.art), float(b.werte[stufe - 1])])
	var vt: Variant = Daten.tabelle("vorteile")
	if vt is Dictionary:
		for v in c.vorteile:
			var e: Variant = vt.get(v)
			if e is Dictionary and str(e.bonus) == bonus:
				out.append([str(e.art), float(e.wert)])
	return out

## Fuer Boni der Arten "punkte" und "chance". Chancen bleiben zwischen 0 und 1.
static func summe(c: Charakter, bonus: String) -> float:
	var s := 0.0
	var chance := false
	for q in _quellen(c, bonus):
		s += float(q[1])
		chance = chance or q[0] == "chance"
	return clampf(s, 0.0, 1.0) if chance else s

## Fuer Boni der Arten "senkung" (Ergebnis <= 1) und "mehr" (Ergebnis >= 1).
static func faktor(c: Charakter, bonus: String) -> float:
	var f := 1.0
	var mehr := 0.0
	var senkung := false
	for q in _quellen(c, bonus):
		if q[0] == "senkung":
			f *= 1.0 - float(q[1])
			senkung = true
		else:
			mehr += float(q[1])
	if senkung:
		f = maxf(f, float(UNTERGRENZE.get(bonus, UNTERGRENZE_SONST)))
	return snappedf(f * (1.0 + mehr), 0.0001)
