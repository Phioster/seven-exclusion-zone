class_name BuehneZustand
extends RefCounted
## Leitet aus dem Spielzustand ab, was die Buehne zeigt. Reine Rechnung, keine Regel.

const STRAHLUNG_AB := Werte.STRAHLENKRANK_AB
const MORGEN_BIS := 8 * 60
const DAEMMERUNG_AB := 19 * 60
const WETTER := ["klar", "regen", "nebel", "kaelte"]
const MAX_GEGNER := 3

## "nacht" gilt genau dann, wenn auch die Regeln Nacht sagen; Morgen und Daemmerung liegen im Tag.
static func licht(minuten: int) -> String:
	if SchrittRegeln.ist_nacht(minuten):
		return "nacht"
	var m := minuten % 1440
	if m < MORGEN_BIS:
		return "morgen"
	if m >= DAEMMERUNG_AB:
		return "daemmerung"
	return "tag"

static func aus(r: Raid, c: Charakter) -> Dictionary:
	var gegner := []
	var liste: Array = r.kampf.get("gegner", [])
	var gesehen := {}   ## Art -> wie viele davon schon im Kampf standen; bestimmt die Bildvariante
	for i in liste.size():
		var g: Dictionary = liste[i]
		var id := str(g.get("id", ""))
		var variante := int(gesehen.get(id, 0))
		gesehen[id] = variante + 1
		if float(g.get("leben", 0.0)) > 0.0 and gegner.size() < MAX_GEGNER:
			gegner.append({"index": i, "id": id, "variante": variante, "name": str(g.get("name", "")),
				"leben": float(g.leben), "max": float(g.get("max", g.leben))})
	var ort := r.ort_bild
	# Spielstaende von vor Version 0.3 kennen das Anzeigefeld nicht; ein offenes Ortsereignis nennt den Ort trotzdem.
	if ort == "" and str(r.offen.get("typ", "")) == "ort":
		ort = str((r.offen.get("daten", {}) as Dictionary).get("ort", ""))
	return {
		"ort": ort if ort != "" else "weg_%02d" % r.sektion,
		"figur": c.paket,
		"ort_name": str(EreignisRegeln.ort_daten(ort).get("name", ort)) if ort != "" else "",
		"sektion": str(r.daten().get("name", "")),
		"tiefe": r.tiefe,
		"licht": licht(c.minuten),
		"wetter": r.wetter if WETTER.has(r.wetter) else "klar",
		"strahlung": c.werte.strahlung >= STRAHLUNG_AB,
		"gegner": gegner,
	}

## Der Keller. "paket" bestimmt die Figur.
static func basis(paket := "") -> Dictionary:
	return {"ort": "basis", "figur": paket, "ort_name": "Kellerunterschlupf", "sektion": "", "tiefe": 0, "licht": "tag", "wetter": "klar",
		"strahlung": false, "gegner": []}

## Der Startbildschirm: die Zone im Nebel, ohne Figur.
static func titel() -> Dictionary:
	return {"ort": "weg_07", "figur": "", "ohne_figur": true, "ort_name": "", "sektion": "", "tiefe": 0,
		"licht": "daemmerung", "wetter": "nebel", "strahlung": false, "gegner": []}
