class_name LagerAktionen
extends RefCounted
## Was man in der Basis tun kann: Lager, Schlafen, Aufbruch.

const SCHLAF_HUNGER := 0.35   ## pro 10 Minuten, halbe normale Rate
const SCHLAF_DURST := 0.5
const SCHLAF_UNTERGRENZE := 10.0
const MORGEN := 6 * 60
const ABEND := 20 * 60

static func ins_lager(c: Charakter, inv_index: int) -> bool:
	if inv_index < 0 or inv_index >= c.inventar.stapel.size():
		return false
	var s := c.inventar.stapel[inv_index]
	if not _lager_nimmt(c, s):
		return false
	c.inventar.stapel.remove_at(inv_index)
	return true

static func _lager_nimmt(c: Charakter, s: ItemStack) -> bool:
	var smax := int(s.data().get("stapel", 1))
	var rest := s.n
	if smax > 1:
		var frei := 0
		for l in c.lager:
			if l.id == s.id and l.herkunft == s.herkunft:
				frei += smax - l.n
		var neue := int(ceil(maxf(rest - frei, 0) / float(smax)))
		if c.lager.size() + neue > Charakter.LAGER_PLAETZE:
			return false
		for l in c.lager:
			if l.id == s.id and l.herkunft == s.herkunft and l.n < smax and rest > 0:
				var k := mini(rest, smax - l.n)
				l.n += k
				rest -= k
		while rest > 0:
			var k := mini(rest, smax)
			var neu := ItemStack.make(s.id, k)
			neu.herkunft = s.herkunft
			c.lager.append(neu)
			rest -= k
		return true
	if c.lager.size() >= Charakter.LAGER_PLAETZE:
		return false
	s.gebracht = false
	c.lager.append(s)
	return true

static func ausruestung_ins_lager(c: Charakter, platz: String) -> bool:
	if not Inventar.AUSRUESTUNG.has(platz):
		return false
	var s: ItemStack = c.inventar.get(platz)
	if s == null:
		return false
	if platz == "rucksack" and c.inventar.stapel.size() > Inventar.BASIS_PLAETZE:
		return false
	if not _lager_nimmt(c, s):
		return false
	c.inventar.set(platz, null)
	return true

## Gibt zurueck, wie viele Stueck in den Rucksack gewandert sind.
static func ins_inventar(c: Charakter, lager_index: int) -> int:
	if lager_index < 0 or lager_index >= c.lager.size():
		return 0
	var s := c.lager[lager_index]
	var genommen := 0
	if int(s.data().get("stapel", 1)) > 1:
		var rest := c.inventar.add(s.id, s.n, false, s.zustand, s.herkunft)
		genommen = s.n - rest
		s.n = rest
	elif c.inventar.add_stack(s.kopie()):
		genommen = s.n
		s.n = 0
	if s.n <= 0:
		c.lager.remove_at(lager_index)
	return genommen

## Isst, trinkt oder verbindet direkt aus dem Lager. Gibt den Namen zurueck, "" wenn es nichts bringt.
static func benutze(c: Charakter, lager_index: int, rng: Rng) -> String:
	if lager_index < 0 or lager_index >= c.lager.size():
		return ""
	var s := c.lager[lager_index]
	var name := c.benutze_stapel(s, rng)
	if s.n <= 0:
		c.lager.remove_at(lager_index)
	return name

## Ordnet um: der Stapel wandert an die Stelle "nach" (hinter dem Ende = ans Ende).
static func verschiebe(liste: Array, von: int, nach: int) -> void:
	if von < 0 or von >= liste.size() or nach < 0 or von == nach:
		return
	var s: Variant = liste[von]
	if nach < liste.size():
		liste[von] = liste[nach]
		liste[nach] = s
	else:
		liste.remove_at(von)
		liste.append(s)

## bis: "morgen" (06:00) oder "abend" (20:00), jeweils der naechste Zeitpunkt.
static func schlafen(c: Charakter, bis: String) -> void:
	var ziel := MORGEN if bis == "morgen" else ABEND
	var jetzt := c.minuten % 1440
	var dauer := ziel - jetzt
	if dauer <= 0:
		dauer += 1440
	c.minuten += dauer
	var schritte := dauer / 10.0
	var w := c.werte
	w.hunger = maxf(w.hunger - schritte * SCHLAF_HUNGER, minf(w.hunger, SCHLAF_UNTERGRENZE))
	w.durst = maxf(w.durst - schritte * SCHLAF_DURST, minf(w.durst, SCHLAF_UNTERGRENZE))
	w.lindere_blutung()
	w.energie = 100.0
	w.waerme = 80.0
	w.leben = w.max_leben()
	w.aktualisiere(true)

## Leer = die Sektion ist fuer diesen Charakter offen, sonst die Bedingung.
static func sektion_grund(c: Charakter, sektion: int) -> String:
	var d := Daten.sektion(sektion)
	if d.is_empty():
		return "Noch nicht erreichbar"
	var ab := int(d.get("ab_level", 1))
	return "" if c.level() >= ab else "Ab Level %d" % ab

## Leer = Aufbruch erlaubt, sonst der Grund.
static func aufbruch_grund(c: Charakter, sektion: int) -> String:
	var gesperrt := sektion_grund(c, sektion)
	if gesperrt != "":
		return gesperrt
	if not c.inventar.kann_gehen():
		return "Zu schwer beladen. Lege etwas ins Lager."
	if c.werte.hat("erschoepft"):
		return "Du bist erschöpft. Schlaf erst."
	return ""
