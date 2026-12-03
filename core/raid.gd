class_name Raid
extends RefCounted
## Zustand eines laufenden Raids. Komplett speicherbar.

const LOG_MAX := 50
const HART_XP_FAKTOR := 1.25

var sektion := 7
var tiefe := 0
var max_tiefe := 0
var rueckweg := false
var wetter := "klar"
var pech := 0
var fund_ruhe := 0   ## Schritte, in denen nach einem Fund kein weiterer Fund kommt
var nach_kampf := false
var offen := {}     ## anstehendes Ereignis; leer = keins
var kampf := {}     ## laufender Kampf; leer = keiner
var xp := 0
var log: Array[String] = []
var rng := Rng.new(0)
var start_minuten := 0   ## Uhrzeit des Charakters beim Aufbruch; fuer die im Raid verbrachte Zeit
var beendet := ""   ## "" | "heim" | "tot"
var ort_bild := ""  ## nur fuers Bild: Schauplatz, an dem der Spieler gerade steht

func schreibe(zeile: String) -> void:
	if zeile == "":
		return
	log.append(zeile)
	while log.size() > LOG_MAX:
		log.remove_at(0)

func xp_plus(n: int, c: Charakter) -> void:
	xp += int(round(n * (HART_XP_FAKTOR if c.hart else 1.0) * float(daten().get("xp_faktor", 1.0))))

func daten() -> Dictionary:
	return Daten.sektion(sektion)

func to_dict() -> Dictionary:
	return {"sektion": sektion, "tiefe": tiefe, "max_tiefe": max_tiefe, "rueckweg": rueckweg, "wetter": wetter,
		"pech": pech, "fr": fund_ruhe, "nach_kampf": nach_kampf, "offen": offen.duplicate(true), "kampf": kampf.duplicate(true),
		"xp": xp, "log": log.duplicate(), "rng": rng.to_dict(), "beendet": beendet, "start_minuten": start_minuten, "ob": ort_bild}

static func from_dict(d: Dictionary) -> Raid:
	var r := Raid.new()
	r.sektion = int(d.get("sektion", 7))
	r.start_minuten = int(d.get("start_minuten", -1))
	r.tiefe = int(d.get("tiefe", 0))
	r.max_tiefe = int(d.get("max_tiefe", 0))
	r.rueckweg = bool(d.get("rueckweg", false))
	r.wetter = str(d.get("wetter", "klar"))
	r.pech = int(d.get("pech", 0))
	r.fund_ruhe = int(d.get("fr", 0))
	r.nach_kampf = bool(d.get("nach_kampf", false))
	r.offen = (d.get("offen", {}) as Dictionary).duplicate(true)
	r.kampf = (d.get("kampf", {}) as Dictionary).duplicate(true)
	# JSON macht aus Ganzzahlen Fliesskommazahlen: Stapel und Zaehler wieder sauber machen.
	if r.offen.has("beute"):
		r.offen.beute = _stapel_liste(r.offen.beute)
	if r.kampf.has("danach"):
		r.kampf.danach = _stapel_liste(r.kampf.danach)
	if r.kampf.has("runde"):
		r.kampf.runde = int(r.kampf.runde)
	r.xp = int(d.get("xp", 0))
	for z in d.get("log", []):
		r.log.append(str(z))
	r.rng = Rng.from_dict(d.get("rng", {}))
	r.beendet = str(d.get("beendet", ""))
	r.ort_bild = str(d.get("ob", ""))
	return r

static func _stapel_liste(liste: Array) -> Array:
	var out := []
	for sd in liste:
		out.append(ItemStack.from_dict(sd).to_dict())
	return out
