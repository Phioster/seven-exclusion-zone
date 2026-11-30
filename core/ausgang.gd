class_name Ausgang
extends RefCounted
## Was am Ende eines Raids passiert: Heimkehr oder Tod.

const TOD_LEBEN_ANTEIL := 0.5
const TOD_MIN_HUNGER := 40.0
const TOD_MIN_DURST := 40.0
const TOD_MIN_ENERGIE := 50.0
const MORGEN := 480
const NOTWAFFE := "kuechenmesser"

static func _alle(c: Charakter) -> Array[ItemStack]:
	return c.inventar.stapel + c.inventar.ausruestung()

static func _flaggen_weg(c: Charakter) -> void:
	for s in _alle(c):
		s.gebracht = false
		s.geladen_gefunden = 0

## Kopie des Stapels mit nur einem Teil der Menge (fuer die Anzeige "gefunden"/"verloren").
static func _teil(s: ItemStack, menge: int) -> ItemStack:
	var k := s.kopie()
	k.n = menge
	k.mit = 0
	return k

static func heimkehr(c: Charakter, r: Raid) -> Dictionary:
	var gefunden: Array[ItemStack] = []
	for s in _alle(c):
		if s.n - s.mit > 0:
			gefunden.append(_teil(s, s.n - s.mit))
	_raid_zeit(c, r)
	var vorher := c.level()
	var bonus := Erfahrung.heimkehr_bonus(r, c)
	c.xp += r.xp
	c.aktualisiere_boni()
	_flaggen_weg(c)
	return {"xp": r.xp, "bonus": bonus, "gefunden": gefunden, "level_vorher": vorher, "level_nachher": c.level()}

static func _naechster_morgen(minuten: int) -> int:
	var tag := minuten / 1440
	if minuten % 1440 >= MORGEN:
		tag += 1
	return tag * 1440 + MORGEN

## Schreibt die im Raid verbrachte Zeit gut und laesst die Haendler auffuellen, wenn genug vergangen ist.
static func _raid_zeit(c: Charakter, r: Raid) -> void:
	if r.start_minuten >= 0:
		c.raid_minuten += maxi(c.minuten - r.start_minuten, 0)
	Handel.fuelle_auf(c)

static func tod(c: Charakter, r: Raid) -> Dictionary:
	_raid_zeit(c, r)
	var verloren: Array[ItemStack] = []
	var inv := c.inventar
	if c.hart:
		for s in _alle(c):
			verloren.append(s)
		inv.stapel.clear()
		for platz in Inventar.AUSRUESTUNG:
			inv.set(platz, null)
	else:
		for i in range(inv.stapel.size() - 1, -1, -1):
			var s := inv.stapel[i]
			var kat := str(s.data().get("kat", ""))
			if s.mit <= 0 or kat == "essen" or kat == "trinken":
				verloren.append(s)
				inv.stapel.remove_at(i)
			elif s.mit < s.n:
				# Gemischter Stapel: nur der gefundene Anteil geht verloren.
				verloren.append(_teil(s, s.n - s.mit))
				s.n = s.mit
		for platz in Inventar.AUSRUESTUNG:
			var s: ItemStack = inv.get(platz)
			if s != null and not s.gebracht:
				verloren.append(s)
				inv.set(platz, null)
		for s in _alle(c):
			if s.geladen_gefunden > 0:
				s.geladen = maxi(s.geladen - s.geladen_gefunden, 0)
				s.geladen_gefunden = 0
		_lege_mitgebrachtes_an(inv)
		while inv.stapel.size() > inv.plaetze():
			c.lager.append(inv.stapel.pop_back())
	var xp := r.xp / 2
	var vorher := c.level()
	c.xp += xp
	c.aktualisiere_boni()
	_flaggen_weg(c)
	_notwaffe(c)

	var w := c.werte
	w.heile("blutung_leicht")
	w.heile("blutung_schwer")
	w.heile("vergiftet")
	w.leben = w.max_leben() * TOD_LEBEN_ANTEIL
	w.hunger = maxf(w.hunger, TOD_MIN_HUNGER)
	w.durst = maxf(w.durst, TOD_MIN_DURST)
	w.energie = maxf(w.energie, TOD_MIN_ENERGIE)
	w.waerme = maxf(w.waerme, 60.0)
	w.aktualisiere(true)
	c.minuten = _naechster_morgen(c.minuten)
	return {"xp": xp, "bonus": 0, "verloren": verloren, "level_vorher": vorher, "level_nachher": c.level()}

## Freie Ausruestungsplaetze mit Mitgebrachtem aus dem Rucksack fuellen.
static func _lege_mitgebrachtes_an(inv: Inventar) -> void:
	for platz in Inventar.AUSRUESTUNG:
		if inv.get(platz) != null:
			continue
		for i in inv.stapel.size():
			if Inventar.platz_fuer(inv.stapel[i].data()) == platz:
				inv.set(platz, inv.stapel[i])
				inv.stapel.remove_at(i)
				break

static func _ist_waffe(s: ItemStack) -> bool:
	return str(s.data().get("kat", "")) == "waffe"

## Ohne jede Waffe kaeme der Charakter nicht mehr los: dann gibt es ein Kuechenmesser.
static func _notwaffe(c: Charakter) -> void:
	for s in _alle(c) + c.lager:
		if _ist_waffe(s):
			return
	c.inventar.nahkampf = ItemStack.make(NOTWAFFE)
