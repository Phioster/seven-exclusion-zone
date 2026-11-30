class_name Handel
extends RefCounted
## Kaufen und Verkaufen bei den Haendlern in der Basis. Bargeld ist ein Gegenstand.

const GELD := "bargeld"
const ANTEIL_EIGEN := 0.45     ## Verkaufspreis beim passenden Haendler
const ANTEIL_FREMD := 0.30
const AUFFUELLEN_MINUTEN := 900

static func alle() -> Array:
	var v: Variant = Daten.tabelle("haendler")
	return v if v is Array else []

static func haendler(id: String) -> Dictionary:
	for h in alle():
		if str(h.id) == id:
			return h
	return {}

# ---------- Geld ----------

static func _lager_geld(c: Charakter) -> int:
	var n := 0
	for s in c.lager:
		if s.id == GELD:
			n += s.n
	return n

## Bargeld aus Rucksack und Lager zusammen.
static func geld(c: Charakter) -> int:
	return c.inventar.count_of(GELD) + _lager_geld(c)

## Zieht den Betrag ab, erst aus dem Rucksack, dann aus dem Lager. Alles oder nichts.
static func zahle(c: Charakter, betrag: int) -> bool:
	if betrag < 0 or geld(c) < betrag:
		return false
	var rest := betrag
	var aus_rucksack := mini(rest, c.inventar.count_of(GELD))
	if aus_rucksack > 0:
		c.inventar.remove(GELD, aus_rucksack)
		rest -= aus_rucksack
	for i in range(c.lager.size() - 1, -1, -1):
		if rest <= 0:
			break
		var s := c.lager[i]
		if s.id != GELD:
			continue
		var k := mini(rest, s.n)
		s.n -= k
		rest -= k
		if s.n <= 0:
			c.lager.remove_at(i)
	return true

## Legt Geld in den Rucksack; was dort keinen Platz findet, kommt ins Lager.
static func gib(c: Charakter, betrag: int) -> void:
	_lege_ab(c, GELD, betrag)

## In den Rucksack, der Rest ins Lager (dort ohne Platzgrenze: beim Handel geht nie etwas verloren).
static func _lege_ab(c: Charakter, id: String, menge: int) -> void:
	if menge <= 0:
		return
	var rest := c.inventar.add(id, menge)
	if rest <= 0:
		return
	var smax := int(Daten.item(id).get("stapel", 1))
	for s in c.lager:
		if rest <= 0:
			return
		if s.id == id and s.herkunft == "" and s.n < smax:
			var k := mini(rest, smax - s.n)
			s.n += k
			rest -= k
	while rest > 0:
		var k := mini(rest, smax)
		c.lager.append(ItemStack.make(id, k))
		rest -= k

# ---------- Preise ----------

## Preis fuer ein Stueck beim Kauf.
static func kaufpreis(c: Charakter, id: String) -> int:
	var wert := float(Daten.item(id).get("wert", 0))
	if wert <= 0.0:
		return 0
	return maxi(1, int(ceil(wert * Boni.faktor(c, "kauf") - 0.0001)))

static func _handelbar(d: Dictionary) -> bool:
	return float(d.get("wert", 0)) > 0.0 and str(d.get("kat", "")) != "geld"

## Was der Haendler fuer `menge` Stueck dieses Stapels zahlt. 0 = nimmt er nicht.
static func verkaufspreis(c: Charakter, haendler_id: String, s: ItemStack, menge := 1) -> int:
	var d := s.data()
	if not _handelbar(d):
		return 0
	var kat := str(d.get("kat", ""))
	var anteil := ANTEIL_EIGEN if (haendler(haendler_id).get("gruppen", []) as Array).has(kat) else ANTEIL_FREMD
	var f := anteil
	if kat == "waffe" or kat == "ruestung":
		f *= clampf(s.zustand / 100.0, 0.0, 1.0)
	if kat == "material":
		f *= Boni.faktor(c, "verkauf_material")
	return int(floor(float(d.wert) * f * clampi(menge, 0, s.n) + 0.0001))

# ---------- Angebot ----------

static func _bestand(c: Charakter, haendler_id: String) -> Dictionary:
	var b: Variant = c.haendler.get("bestand", {})
	if not b is Dictionary:
		return {}
	var h: Variant = b.get(haendler_id, {})
	return h if h is Dictionary else {}

static func _eintrag(haendler_id: String, id: String) -> Dictionary:
	for e in haendler(haendler_id).get("angebot", []):
		if str(e.id) == id:
			return e
	return {}

static func _rest(c: Charakter, haendler_id: String, e: Dictionary) -> int:
	return int(_bestand(c, haendler_id).get(str(e.id), int(e.n)))

## Was der Haendler diesem Charakter anbietet: {id, n (Packungen uebrig), pack (Stueck je Kauf), preis (je Kauf)}.
static func angebot(c: Charakter, haendler_id: String) -> Array:
	var out := []
	for e in haendler(haendler_id).get("angebot", []):
		if int(e.get("ab_level", 1)) > c.level():
			continue
		var pack := int(e.get("pack", 1))
		out.append({"id": str(e.id), "n": _rest(c, haendler_id, e), "pack": pack, "preis": kaufpreis(c, str(e.id)) * pack})
	return out

## Ware, die mit einem Aufstieg neu ins Angebot kommt (fuer die Aufstiegs-Anzeige).
static func neu_ab(level_vorher: int, level_nachher: int) -> Array:
	var out := []
	for h in alle():
		for e in h.get("angebot", []):
			var ab := int(e.get("ab_level", 1))
			if ab > level_vorher and ab <= level_nachher:
				out.append("%s: %s" % [h.name, Daten.item(str(e.id)).get("name", e.id)])
	return out

## "" bei Erfolg, sonst der Grund. Bei einem Fehler aendert sich nichts.
static func kaufe(c: Charakter, haendler_id: String, id: String) -> String:
	var e := _eintrag(haendler_id, id)
	if e.is_empty() or int(e.get("ab_level", 1)) > c.level():
		return "Das führt er nicht"
	if _rest(c, haendler_id, e) <= 0:
		return "Ausverkauft"
	var pack := int(e.get("pack", 1))
	var preis := kaufpreis(c, id) * pack
	if geld(c) < preis:
		return "Zu wenig Geld"
	# Bezahlen und einpacken am echten Rucksack (das Geld kann dabei einen Platz frei machen).
	# Passt die Ware nicht, wird alles genau so zurueckgestellt, wie es war.
	var rucksack_vorher := c.inventar.to_dict()
	var lager_vorher: Array[ItemStack] = []
	for s in c.lager:
		lager_vorher.append(s.kopie())
	zahle(c, preis)
	if not c.inventar.add_stack(ItemStack.make(id, pack)):
		c.inventar = Inventar.from_dict(rucksack_vorher)
		c.lager = lager_vorher
		c.aktualisiere_boni()
		return "Kein Platz im Rucksack"
	if not c.haendler.get("bestand") is Dictionary:
		c.haendler["bestand"] = {}
	if not c.haendler.bestand.get(haendler_id) is Dictionary:
		c.haendler.bestand[haendler_id] = {}
	c.haendler.bestand[haendler_id][id] = _rest(c, haendler_id, e) - 1
	return ""

## Verkauft `menge` Stueck aus dem Rucksack. Gibt den erhaltenen Betrag zurueck (0 = kein Handel).
static func verkaufe(c: Charakter, haendler_id: String, inv_index: int, menge := 1) -> int:
	if inv_index < 0 or inv_index >= c.inventar.stapel.size() or haendler(haendler_id).is_empty():
		return 0
	var s := c.inventar.stapel[inv_index]
	menge = clampi(menge, 1, s.n)
	var preis := verkaufspreis(c, haendler_id, s, menge)
	if preis <= 0:
		return 0
	var patronen := s.geladen if s.n - menge <= 0 else 0
	var kaliber := str(s.data().get("kaliber", ""))
	s.n -= menge
	if s.n <= 0:
		c.inventar.stapel.remove_at(inv_index)
	# Eine geladene Waffe wird entladen verkauft; die Patronen bleiben beim Spieler.
	if patronen > 0 and kaliber != "":
		_lege_ab(c, kaliber, patronen)
	gib(c, preis)
	return preis

# ---------- Auffuellen ----------

static func auffuell_zeit(c: Charakter) -> int:
	return int(round(AUFFUELLEN_MINUTEN * Boni.faktor(c, "auffuellen")))

## Fuellt alle Bestaende auf, wenn seit dem letzten Mal genug Raid-Zeit vergangen ist. true, wenn aufgefuellt.
static func fuelle_auf(c: Charakter) -> bool:
	if c.raid_minuten - int(c.haendler.get("zuletzt", 0)) < auffuell_zeit(c):
		return false
	c.haendler = {"zuletzt": c.raid_minuten, "bestand": {}}
	return true
