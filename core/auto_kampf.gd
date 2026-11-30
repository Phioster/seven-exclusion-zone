class_name AutoKampf
extends RefCounted
## Automatischer Kampf mit Absicherung: haelt an, bevor es gefaehrlich wird.
## Benutzt nie Items und flieht nie – das entscheidet der Spieler.

const TEXTE := {
	"toedlich": "Auto gestoppt: Der nächste Angriff könnte dich töten!",
	"leben": "Auto gestoppt: Leben unter %d %%.",
	"blutung": "Auto gestoppt: Du blutest stark.",
	"munition": "Auto gestoppt: Keine Munition mehr.",
	"klemmt": "Auto gestoppt: Ladehemmung.",
	"verstaerkung": "Auto gestoppt: Ein weiterer Gegner ist da.",
}

static func grund_text(grund: String, schwelle: int) -> String:
	var t := str(TEXTE.get(grund, ""))
	return t % schwelle if grund == "leben" else t

## Schlimmster Fall der naechsten Runde: alle Gegner treffen voll, dazu Blutung
## (auch eine, die erst in dieser Runde entsteht).
static func schlimmster_schaden(r: Raid, c: Charakter) -> float:
	return Kampf.max_gegner_schaden(r, c) + Werte.KAMPF_BLUTUNG_LEICHT + Werte.KAMPF_BLUTUNG_SCHWER

## Leer = weiterkaempfen.
static func stopp_grund(r: Raid, c: Charakter, schwelle: int) -> String:
	if r.kampf.is_empty():
		return ""
	if schlimmster_schaden(r, c) >= c.werte.leben:
		return "toedlich"
	if c.werte.leben < c.werte.max_leben() * schwelle / 100.0:
		return "leben"
	if c.werte.hat("blutung_schwer"):
		return "blutung"
	if c.inventar.waffe != null and not Kampf.hat_munition(c) and not bool(r.kampf.get("muni_gemeldet", false)):
		return "munition"
	if bool(r.kampf.get("klemmt", false)):
		return "klemmt"
	if bool(r.kampf.get("neu_verstaerkung", false)):
		return "verstaerkung"
	return ""

static func naechste_aktion(r: Raid, c: Charakter) -> String:
	var ak := Kampf.aktionen(r, c)
	if bool(ak.schuss_koerper.aktiv):
		return "schuss_koerper"
	if bool(ak.nachladen.aktiv):
		return "nachladen"
	return "nahkampf"

static func _halte(r: Raid, grund: String) -> void:
	r.kampf.auto = false
	r.kampf.klemmt = false
	r.kampf.neu_verstaerkung = false
	if grund == "munition":
		r.kampf["muni_gemeldet"] = true

## Eine Auto-Runde. Prueft vor der Aktion und danach. Rueckgabe: {stopp, ergebnis}.
static func runde(r: Raid, c: Charakter, schwelle: int) -> Dictionary:
	var grund := stopp_grund(r, c, schwelle)
	if grund != "":
		_halte(r, grund)
		return {"stopp": grund, "ergebnis": ""}
	var ergebnis := Kampf.tue(r, c, naechste_aktion(r, c))
	if ergebnis == "" and not r.kampf.is_empty():
		grund = stopp_grund(r, c, schwelle)
		if grund != "":
			_halte(r, grund)
	return {"stopp": grund, "ergebnis": ergebnis}
