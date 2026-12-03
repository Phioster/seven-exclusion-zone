class_name Charakter
extends RefCounted
## Ein Spielcharakter: Name, Startpaket, Modus, Fortschritt, Inventar, Lager, Werte.

const LAGER_PLAETZE := 30
const MAX_NAME := 16
const START_MINUTEN := 480   ## 08:00
const LEBEN_PRO_LEVEL := 2.0
const SCHNELL_PLAETZE := 6
const SCHNELL_ARTEN := ["essen", "trinken", "med"]

var name := "Namenlos"
var paket := "streuner"
var hart := false
var xp := 0
var karma := 0
var vorteile: Array[String] = []
var perks := {}            ## Perk-ID -> Stufe (1 oder 2)
var entdeckt := {}         ## "art:id" -> true; fuer Erfahrung beim ersten Mal
var haendler := {}         ## Bestaende der Haendler und Zeitpunkt des letzten Auffuellens
var raid_minuten := 0      ## insgesamt im Raid verbrachte Zeit
var inventar := Inventar.new()
var lager: Array[ItemStack] = []
var werte := Werte.new()
var minuten := START_MINUTEN
## Schnellfaecher: je Platz die Kennung einer verbrauchbaren Art, "" = leer. Immer SCHNELL_PLAETZE lang.
var schnell: Array[String] = ["", "", "", "", "", ""]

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
	c.entdeckt["sektion:7"] = true   # Kaiserfeld ist die Heimat; nur neue Sektionen zaehlen als Entdeckung
	c.aktualisiere_boni()
	c.schnell_fuelle()
	return c

# ---------- Schnellfaecher ----------

## Nur Essen, Trinken und Medizin gehoeren auf ein Schnellfach.
static func schnell_tauglich(id: String) -> bool:
	return id != "" and SCHNELL_ARTEN.has(str(Daten.item(id).get("kat", "")))

func schnell_hat(id: String) -> bool:
	return id != "" and schnell.has(id)

## Legt die Art auf das erste freie Fach. false, wenn sie nicht taugt, schon liegt oder alles belegt ist.
func schnell_lege(id: String) -> bool:
	if not schnell_tauglich(id) or schnell_hat(id):
		return false
	var frei := schnell.find("")
	if frei < 0:
		return false
	schnell[frei] = id
	return true

## Legt eine Art auf genau dieses Fach. Lag sie schon woanders, tauschen die beiden Faecher.
func schnell_setze(platz: int, id: String) -> bool:
	if platz < 0 or platz >= SCHNELL_PLAETZE or not schnell_tauglich(id):
		return false
	var alt := schnell.find(id)
	if alt >= 0:
		schnell[alt] = schnell[platz]
	schnell[platz] = id
	return true

func schnell_tausche(a: int, b: int) -> void:
	if a < 0 or b < 0 or a >= SCHNELL_PLAETZE or b >= SCHNELL_PLAETZE:
		return
	var t := schnell[a]
	schnell[a] = schnell[b]
	schnell[b] = t

func schnell_nimm(id: String) -> void:
	var i := schnell.find(id)
	if id != "" and i >= 0:
		schnell[i] = ""

func schnell_id(platz: int) -> String:
	return schnell[platz] if platz >= 0 and platz < schnell.size() else ""

## Wie viele Stueck dieser Art im Rucksack liegen (ueber alle Stapel).
func schnell_menge(platz: int) -> int:
	var id := schnell_id(platz)
	return inventar.count_of(id) if schnell_tauglich(id) else 0

## Index des ersten Rucksack-Stapels dieser Art, sonst -1.
func schnell_index(platz: int) -> int:
	var id := schnell_id(platz)
	if id == "":
		return -1
	for i in inventar.stapel.size():
		if inventar.stapel[i].id == id:
			return i
	return -1

## Weist die verbrauchbaren Arten im Rucksack der Reihe nach freien Faechern zu.
func schnell_fuelle() -> void:
	for s in inventar.stapel:
		schnell_lege(s.id)

func hat(vorteil: String) -> bool:
	return vorteile.has(vorteil)

func level() -> int:
	return Erfahrung.level(xp)

func heil_faktor() -> float:
	return Boni.faktor(self, "heilung")

func _stufen_gekauft() -> int:
	var n := 0
	for id in perks:
		n += int(perks[id])
	return n

func perk_punkte() -> int:
	return maxi(level() - 1 - _stufen_gekauft(), 0)

func perk_stufe(id: String) -> int:
	return int(perks.get(id, 0))

## "" wenn die naechste Stufe gekauft werden kann, sonst der Grund.
func kann_kaufen(id: String) -> String:
	var p := Boni.perk(id)
	if p.is_empty():
		return "Unbekannt"
	if str(p.get("ab", "")) != "":
		return "Kommt später"
	if perk_stufe(id) >= 2:
		return "Schon voll ausgebaut"
	if perk_punkte() <= 0:
		return "Keine Perkpunkte"
	return ""

func kaufe_perk(id: String) -> bool:
	if kann_kaufen(id) != "":
		return false
	perks[id] = perk_stufe(id) + 1
	aktualisiere_boni()
	return true

## Alles, was aus Level, Perks und Paket folgt, neu berechnen.
func aktualisiere_boni() -> void:
	inventar.bonus_tragkraft = float(level() - 1) + Boni.summe(self, "tragkraft")
	werte.bonus_leben = LEBEN_PRO_LEVEL * (level() - 1)
	werte.f = {}
	for n in Werte.FAKTOR_NAMEN:
		var v := Boni.faktor(self, n)
		if not is_equal_approx(v, 1.0):
			werte.f[n] = v
	inventar.gewicht_faktor = Boni.faktor(self, "gewicht")

## Benutzt Essen, Trinken oder Medizin aus dem Rucksack. Gibt den Namen zurueck, oder "" wenn es nichts braechte.
func benutze(index: int, rng: Rng) -> String:
	if index < 0 or index >= inventar.stapel.size():
		return ""
	var s := inventar.stapel[index]
	var name := benutze_stapel(s, rng)
	if s.n <= 0:
		inventar.stapel.remove_at(index)
	return name

## Wendet einen verbrauchbaren Stapel an und zieht ein Stueck ab. Wer ruft, raeumt leere Stapel weg.
func benutze_stapel(s: ItemStack, rng: Rng) -> String:
	var d := s.data()
	if not ["essen", "trinken", "med"].has(d.get("kat", "")):
		return ""
	var faktor := heil_faktor() if d.kat == "med" else 1.0
	if not werte.wirkung(d.get("wirkung", {}), faktor, rng):
		return ""
	# Erste Hilfe: ein einfaches Heilmittel reicht manchmal fuer ein weiteres Mal.
	var spar := Boni.summe(self, "verband_sparen") if bool(d.get("einfach", false)) else 0.0
	if spar > 0.0 and rng != null and rng.chance(spar):
		return "%s (sparsam – nichts verbraucht)" % str(d.name)
	s.n -= 1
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
		"inventar": inventar.to_dict(), "lager": l, "werte": werte.to_dict(), "minuten": minuten,
		"perks": perks.duplicate(), "entdeckt": entdeckt.duplicate(), "haendler": haendler.duplicate(true), "raid_minuten": raid_minuten,
		"schnell": schnell.duplicate()}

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
	var sd_liste: Variant = d.get("schnell", [])
	if sd_liste is Array:
		for i in mini(sd_liste.size(), SCHNELL_PLAETZE):
			var id := str(sd_liste[i])
			# unbekannte, untaugliche oder doppelte Kennungen fallen weg
			if schnell_tauglich(id) and not c.schnell.has(id):
				c.schnell[i] = id
	var pd: Variant = d.get("perks", {})
	if pd is Dictionary:
		for id in pd:
			if not Boni.perk(str(id)).is_empty():
				c.perks[str(id)] = clampi(int(pd[id]), 1, 2)
	var ed: Variant = d.get("entdeckt", {})
	if ed is Dictionary:
		for k in ed:
			c.entdeckt[str(k)] = true
	var hd: Variant = d.get("haendler", {})
	if hd is Dictionary:
		c.haendler = hd.duplicate(true)
	c.raid_minuten = int(d.get("raid_minuten", 0))
	c.aktualisiere_boni()
	return c
