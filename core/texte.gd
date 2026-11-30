class_name Texte
extends RefCounted
## Stimmungstexte aus data/texte.json.

static func zufall(schluessel: String, rng: Rng, ersatz := {}) -> String:
	var alle: Variant = Daten.tabelle("texte")
	var liste: Array = alle.get(schluessel, []) if alle is Dictionary else []
	if liste.is_empty():
		return ""
	return str(rng.pick(liste)).format(ersatz)

## Wie zufall(), bevorzugt aber Texte der Sektion (Schluessel "<name>_<nr>"), wenn es welche gibt.
static func zufall_sektion(schluessel: String, sektion: int, rng: Rng, ersatz := {}) -> String:
	var alle: Variant = Daten.tabelle("texte")
	var eigener := "%s_%d" % [schluessel, sektion]
	if alle is Dictionary and not (alle.get(eigener, []) as Array).is_empty():
		return zufall(eigener, rng, ersatz)
	return zufall(schluessel, rng, ersatz)

static func stapel_name(s: ItemStack) -> String:
	var n := str(s.data().get("name", s.id))
	return "%d× %s" % [s.n, n] if s.n > 1 else n
