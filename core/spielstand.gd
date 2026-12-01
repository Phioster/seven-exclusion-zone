class_name Spielstand
extends RefCounted
## Verpackt Charakter und laufenden Raid fuer die Datei, prueft und migriert alte Staende.

const VERSION := 3
## Ausgangsversion -> Callable(Dictionary) -> Dictionary. Jede neue Version bekommt hier einen Eintrag.
const MIGRATIONEN := {1: "_v1_nach_v2", 2: "_v2_nach_v3"}

## Version 2 bringt Perks, "erstes Mal" und Haendler. Erfahrung bleibt; Level und Perkpunkte
## ergeben sich beim Laden aus der neuen Kurve.
static func _v1_nach_v2(d: Dictionary) -> Dictionary:
	if d.get("charakter") is Dictionary:
		var c: Dictionary = d.charakter
		for feld in ["perks", "entdeckt", "haendler"]:
			if not c.get(feld) is Dictionary:
				c[feld] = {}
		c.entdeckt["sektion:7"] = true
		# Bargeld war frueher 5 wert, jetzt 1: die Menge wird angepasst, die Herkunft entfaellt.
		var stapel: Array = []
		if c.get("inventar") is Dictionary and c.inventar.get("stapel") is Array:
			stapel.append_array(c.inventar.stapel)
		if c.get("lager") is Array:
			stapel.append_array(c.lager)
		for sd in stapel:
			if sd is Dictionary and str(sd.get("id", "")) == "bargeld":
				sd["n"] = int(sd.get("n", 0)) * 5
				sd["h"] = ""
				if sd.has("nb"):
					sd["nb"] = int(sd.nb) * 5
		if not c.has("raid_minuten"):
			c["raid_minuten"] = 0
	return d

## Version 3 bringt die Schnellfaecher. Damit die Reihe nicht leer beginnt, werden die verbrauchbaren
## Arten aus dem Rucksack der Reihe nach zugewiesen.
static func _v2_nach_v3(d: Dictionary) -> Dictionary:
	if d.get("charakter") is Dictionary:
		var c: Dictionary = d.charakter
		var schnell: Array = []
		if c.get("inventar") is Dictionary and c.inventar.get("stapel") is Array:
			for sd in c.inventar.stapel:
				if sd is Dictionary:
					var id := str(sd.get("id", ""))
					if Charakter.schnell_tauglich(id) and not schnell.has(id) and schnell.size() < Charakter.SCHNELL_PLAETZE:
						schnell.append(id)
		while schnell.size() < Charakter.SCHNELL_PLAETZE:
			schnell.append("")
		c["schnell"] = schnell
	return d

static func packe(c: Charakter, r: Raid) -> Dictionary:
	return {"version": VERSION, "charakter": c.to_dict(), "raid": r.to_dict() if r != null else null}

## Hebt einen Stand Schritt fuer Schritt auf die Zielversion. Leer, wenn das nicht geht.
static func migriere(d: Dictionary, ziel := VERSION, kette: Dictionary = MIGRATIONEN) -> Dictionary:
	var v := int(d.get("version", 0))
	if v > ziel or v < 1:
		return {}
	var out := d.duplicate(true)
	while v < ziel:
		if not kette.has(v):
			return {}
		var schritt: Variant = kette[v]
		if schritt is String:
			out = _eigene_migration(str(schritt), out)
		else:
			out = (schritt as Callable).call(out)
		v += 1
		out["version"] = v
	return out

static func _eigene_migration(name: String, d: Dictionary) -> Dictionary:
	match name:
		"_v1_nach_v2":
			return _v1_nach_v2(d)
		"_v2_nach_v3":
			return _v2_nach_v3(d)
	return {}

static func _fehler(grund: String) -> Dictionary:
	return {"ok": false, "grund": grund, "charakter": null, "raid": null}

static func _stapel_ok(sd: Variant) -> bool:
	return sd is Dictionary and Daten.db().has_item(str(sd.get("id", "")))

static func _liste_ok(liste: Variant) -> bool:
	if not liste is Array:
		return false
	for sd in liste:
		if not _stapel_ok(sd):
			return false
	return true

static func _pruefe(d: Dictionary) -> String:
	var c: Variant = d.get("charakter")
	if not c is Dictionary:
		return "Charakter fehlt"
	var inv: Variant = c.get("inventar")
	if not inv is Dictionary:
		return "Inventar fehlt"
	if not _liste_ok(inv.get("stapel", [])) or not _liste_ok(c.get("lager", [])):
		return "Unbekannter Gegenstand"
	for platz in Inventar.AUSRUESTUNG:
		var sd: Variant = inv.get(platz)
		if sd != null and not _stapel_ok(sd):
			return "Unbekannte Ausrüstung"
	var r: Variant = d.get("raid")
	if r == null:
		return ""
	if not r is Dictionary:
		return "Raid kaputt"
	if Daten.sektion(int(r.get("sektion", 0))).is_empty():
		return "Unbekannte Sektion"
	var offen: Variant = r.get("offen", {})
	var kampf: Variant = r.get("kampf", {})
	if not offen is Dictionary or not kampf is Dictionary:
		return "Raid kaputt"
	if not _liste_ok(offen.get("beute", [])) or not _liste_ok(kampf.get("danach", [])):
		return "Unbekannter Gegenstand im Raid"
	for g in kampf.get("gegner", []):
		if not g is Dictionary or Daten.gegner(str(g.get("id", ""))).is_empty():
			return "Unbekannter Gegner"
	return ""

static func entpacke(roh: Dictionary) -> Dictionary:
	var v := int(roh.get("version", 0))
	if v > VERSION:
		return _fehler("Spielstand stammt aus einer neueren Version")
	var d := migriere(roh)
	if d.is_empty():
		return _fehler("Spielstand nicht lesbar")
	var grund := _pruefe(d)
	if grund != "":
		return _fehler(grund)
	var c := Charakter.from_dict(d.charakter)
	c.aktualisiere_boni()
	var r: Raid = Raid.from_dict(d.raid) if d.raid is Dictionary else null
	return {"ok": true, "grund": "", "charakter": c, "raid": r}
