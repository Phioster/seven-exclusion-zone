class_name EreignisRegeln
extends RefCounted
## Erzeugt und loest Ereignisse auf. (Wird in Schritt 8 ausgebaut.)

static func beginne(typ: String, r: Raid, _c: Charakter) -> void:
	r.offen = {"typ": typ, "titel": typ, "text": "", "optionen": [{"id": "weiter", "text": "Weiter", "risiko": "", "aktiv": true}]}

static func waehle(r: Raid, _c: Charakter, _option_id: String) -> void:
	r.offen = {}
