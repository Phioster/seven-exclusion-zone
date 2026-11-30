class_name Kampf
extends RefCounted
## Rundenbasierter Kampf. Der Zustand liegt als Dictionary in Raid.kampf und ist speicherbar.

const KOPF_ABZUG := 25
const KOPF_FAKTOR := 2.0
const TREFFER_PLUS := 10
const ZUSTAND_GRENZE := 70.0
const ZUSTAND_ABZUG_MAX := 15.0
const KLEMM_MAX := 0.15
const MUEDE_AB := 25.0
const MUEDE_ABZUG := 10
const STREUUNG := 0.15
const VERSTAERKUNG_CHANCE := 0.08
const MAX_GEGNER := 3
const RUESTUNG_MAX := 0.8
const SCHADEN_MIN := 0.30
const RUESTUNG_VERSCHLEISS := 0.1
const FLUCHT_BASIS := 50
const FLUCHT_PLUS := 15
const FLUCHT_PRO_GEGNER := 10
const FLUCHT_LANGSAM := 15
const FAUST := {"name": "Fäuste", "schaden": 4.0, "treffer": 70.0, "verschleiss": 0.0}
const UEBERFALL_ANTEIL := 0.5
const LOG_MAX := 30

static func _log(r: Raid, zeile: String) -> void:
	r.kampf.log.append(zeile)
	while r.kampf.log.size() > LOG_MAX:
		r.kampf.log.remove_at(0)
	r.schreibe(zeile)

static func _gegner_eintrag(id: String) -> Dictionary:
	var g := Daten.gegner(id)
	return {"id": id, "name": str(g.get("name", id)), "leben": float(g.get("leben", 1.0)), "max": float(g.get("leben", 1.0))}

static func beginne(r: Raid, c: Charakter, gegner_ids: Array, ueberfall := false) -> void:
	r.offen = {}
	r.kampf = {"gegner": [], "runde": 0, "verstaerkung": false, "neu_verstaerkung": false, "klemmt": false,
		"auto": false, "log": []}
	var namen := []
	for id in gegner_ids:
		var e := _gegner_eintrag(str(id))
		r.kampf.gegner.append(e)
		namen.append(e.name)
	var auftritt: Array = Daten.gegner(str(gegner_ids[0])).get("auftritt", []) if not gegner_ids.is_empty() else []
	if not auftritt.is_empty():
		_log(r, str(r.rng.pick(auftritt)))
	_log(r, ("Überfall! " if ueberfall else "") + "Vor dir: " + ", ".join(namen) + ".")
	if ueberfall:
		# Perk "Wachsam": der Kampf findet statt, aber ohne den Erstschlag.
		var abwehr := Boni.summe(c, "ueberfall_abwehr")
		if abwehr > 0.0 and r.rng.chance(abwehr):
			_log(r, "Du hast sie kommen hören. Sie erwischen dich nicht unvorbereitet.")
		else:
			gegner_zug(r, c, false)

static func lebende(r: Raid) -> Array:
	var out := []
	for g in r.kampf.get("gegner", []):
		if float(g.leben) > 0.0:
			out.append(g)
	return out

static func ist_laut(waffe: ItemStack) -> bool:
	if waffe == null or not bool(waffe.data().get("laut", false)):
		return false
	for platz in waffe.mods:
		if bool(Daten.item(str(waffe.mods[platz])).get("leise", false)):
			return false
	return true

static func schaden_basis(waffe: ItemStack, kopf: bool) -> float:
	var d := waffe.data()
	var s := float(d.get("schaden", 0.0))
	for platz in waffe.mods:
		s *= float(Daten.item(str(waffe.mods[platz])).get("schaden_faktor", 1.0))
	return s * (KOPF_FAKTOR if kopf else 1.0)

static func _zustand_abzug(zustand: float) -> float:
	if zustand >= ZUSTAND_GRENZE:
		return 0.0
	return (ZUSTAND_GRENZE - zustand) / ZUSTAND_GRENZE * ZUSTAND_ABZUG_MAX

static func treffer_chance(c: Charakter, waffe: ItemStack, kopf: bool) -> int:
	var t := float(waffe.data().get("treffer", 0.0)) if waffe != null else float(FAUST.treffer)
	t += Boni.summe(c, "treffer")
	if kopf:
		t -= KOPF_ABZUG
	if waffe != null:
		t -= _zustand_abzug(waffe.zustand)
	if c.werte.energie < MUEDE_AB:
		t -= MUEDE_ABZUG
	return int(clampf(round(t), 5.0, 95.0))

static func klemm_chance(waffe: ItemStack, c: Charakter = null) -> float:
	if waffe == null or waffe.zustand >= ZUSTAND_GRENZE:
		return 0.0
	var k := (ZUSTAND_GRENZE - waffe.zustand) / ZUSTAND_GRENZE * KLEMM_MAX
	return k * (Boni.faktor(c, "klemmen") if c != null else 1.0)

## Zustandsverlust nach Perk "Pfleglich".
static func _verschleiss(c: Charakter, menge: float) -> float:
	return menge * Boni.faktor(c, "abnutzung")

## Die einzige Stelle fuer erhaltenen Schaden: Anteil, der nach Ruestung und Perks durchkommt.
## Nie unter 30 %, damit keine Kombination unverwundbar macht.
static func schaden_faktor(c: Charakter) -> float:
	return maxf((1.0 - ruestung_abzug(c)) * Boni.faktor(c, "schaden_erhalten"), SCHADEN_MIN)

static func hat_munition(c: Charakter) -> bool:
	var w := c.inventar.waffe
	if w == null:
		return false
	return w.geladen > 0 or c.inventar.count_of(str(w.data().get("kaliber", ""))) > 0

static func flucht_chance(r: Raid, c: Charakter) -> int:
	var l := lebende(r)
	var f := FLUCHT_BASIS
	f += int(Boni.summe(c, "flucht"))
	f -= FLUCHT_PRO_GEGNER * maxi(l.size() - 1, 0)
	var malus := 0
	for g in l:
		malus = maxi(malus, int(Daten.gegner(str(g.id)).get("flucht_malus", 0)))
	f -= malus
	if c.inventar.ist_langsam():
		f -= FLUCHT_LANGSAM
	if c.werte.energie < MUEDE_AB:
		f -= MUEDE_ABZUG
	return clampi(f, 10, 90)

static func ruestung_abzug(c: Charakter) -> float:
	var a := 0.0
	for s in [c.inventar.weste, c.inventar.helm]:
		if s != null:
			a += float(s.data().get("schutz", 0.0)) * s.zustand / 100.0
	return minf(a / 100.0 * Boni.faktor(c, "ruestung"), RUESTUNG_MAX)

## Hoechstmoeglicher Schaden aller lebenden Gegner in einem Zug.
static func max_gegner_schaden(r: Raid, c: Charakter) -> float:
	var summe := 0.0
	for g in lebende(r):
		var d := Daten.gegner(str(g.id))
		summe += float(d.schaden[1]) * int(d.get("angriffe", 1))
	return summe * schaden_faktor(c)

static func aktionen(r: Raid, c: Charakter) -> Dictionary:
	var w := c.inventar.waffe
	var kann_schiessen := w != null and w.geladen > 0
	var kaliber := str(w.data().get("kaliber", "")) if w != null else ""
	var kann_laden := w != null and w.geladen < int(w.data().get("magazin", 0)) and c.inventar.count_of(kaliber) > 0
	var nk := c.inventar.nahkampf
	var hat_item := false
	for s in c.inventar.stapel:
		if ["essen", "trinken", "med"].has(s.data().get("kat", "")):
			hat_item = true
	return {
		"schuss_koerper": {"aktiv": kann_schiessen, "chance": treffer_chance(c, w, false) if w != null else 0, "text": "Körper"},
		"schuss_kopf": {"aktiv": kann_schiessen, "chance": treffer_chance(c, w, true) if w != null else 0, "text": "Kopf"},
		"nahkampf": {"aktiv": true, "chance": treffer_chance(c, nk, false), "text": str(nk.data().name) if nk != null else str(FAUST.name)},
		"item": {"aktiv": hat_item, "chance": 0, "text": "Item"},
		"nachladen": {"aktiv": kann_laden, "chance": 0, "text": "Nachladen"},
		"fliehen": {"aktiv": true, "chance": flucht_chance(r, c), "text": "Fliehen"},
	}

static func _ziel(r: Raid, arg: int) -> Dictionary:
	var l := lebende(r)
	if arg >= 0 and arg < r.kampf.gegner.size() and float(r.kampf.gegner[arg].leben) > 0.0:
		return r.kampf.gegner[arg]
	return l[0] if not l.is_empty() else {}

static func _treffe(r: Raid, ziel: Dictionary, schaden: float) -> void:
	var s := schaden * r.rng.randf_range(1.0 - STREUUNG, 1.0 + STREUUNG)
	ziel.leben = snappedf(maxf(float(ziel.leben) - s, 0.0), 0.001)
	if float(ziel.leben) <= 0.0:
		_log(r, "%s geht zu Boden." % ziel.name)

static func _schiesse(r: Raid, c: Charakter, kopf: bool, arg: int) -> bool:
	var w := c.inventar.waffe
	if r.rng.chance(klemm_chance(w, c)):
		r.kampf.klemmt = true
		_log(r, "Ladehemmung! Du verlierst die Runde.")
		return false
	var chance := treffer_chance(c, w, kopf) / 100.0
	var schuesse := mini(int(w.data().get("schuesse", 1)), w.geladen)
	var treffer := 0
	for i in schuesse:
		var ziel := _ziel(r, arg)
		if ziel.is_empty():
			break   # niemand mehr da: keine Patrone verschwenden
		w.geladen -= 1
		if w.geladen_gefunden > 0:
			w.geladen_gefunden -= 1
		w.zustand = snappedf(maxf(w.zustand - _verschleiss(c, float(w.data().get("verschleiss", 0.0))), 0.0), 0.001)
		if r.rng.chance(chance):
			treffer += 1
			_treffe(r, ziel, schaden_basis(w, kopf))
	_log(r, "Du schießt %s: %d von %d Treffern." % ["auf den Kopf" if kopf else "auf den Körper", treffer, schuesse])
	return ist_laut(w)

static func _schlage(r: Raid, c: Charakter, arg: int) -> void:
	var nk := c.inventar.nahkampf
	var ziel := _ziel(r, arg)
	if ziel.is_empty():
		return
	var schaden := float(FAUST.schaden)
	if nk != null:
		schaden = float(nk.data().get("schaden", 0.0))
		nk.zustand = snappedf(maxf(nk.zustand - _verschleiss(c, float(nk.data().get("verschleiss", 0.0))), 0.0), 0.001)
	schaden *= Boni.faktor(c, "nahkampf")
	if r.rng.chance(treffer_chance(c, nk, false) / 100.0):
		_log(r, "Dein Schlag trifft.")
		_treffe(r, ziel, schaden)
	else:
		_log(r, "Dein Schlag geht daneben.")

## Laedt die Waffe aus dem Rucksack nach. false, wenn nichts zu laden ist.
static func lade(c: Charakter) -> bool:
	var w := c.inventar.waffe
	if w == null:
		return false
	var kaliber := str(w.data().get("kaliber", ""))
	var k := mini(int(w.data().get("magazin", 0)) - w.geladen, c.inventar.count_of(kaliber))
	if k <= 0:
		return false
	var weg := c.inventar.remove(kaliber, k)
	w.geladen += weg.x + weg.y
	w.geladen_gefunden += weg.x
	return true

static func _lade_nach(r: Raid, c: Charakter) -> void:
	if lade(c):
		_log(r, "Du lädst nach.")

## Benutzt ein Item aus dem Rucksack. false, wenn es nichts bringen wuerde.
static func benutze_item(r: Raid, c: Charakter, index: int) -> bool:
	var name := c.benutze(index, r.rng)
	if name == "":
		return false
	r.schreibe("Du benutzt: %s." % name)
	return true

## Zug aller lebenden Gegner. gewaehlt=false (Ueberfall) laesst mindestens 1 Leben.
static func gegner_zug(r: Raid, c: Charakter, gewaehlt: bool) -> void:
	var abzug := ruestung_abzug(c)
	var durch := schaden_faktor(c)
	var abgefangen := 0.0
	for g in lebende(r):
		if bool(g.get("neu", false)):
			g.erase("neu")
			continue
		var d := Daten.gegner(str(g.id))
		for i in int(d.get("angriffe", 1)):
			if not r.rng.chance(float(d.treffer) / 100.0):
				_log(r, "%s verfehlt dich." % g.name)
				continue
			var roh := r.rng.randf_range(float(d.schaden[0]), float(d.schaden[1]))
			var menge := roh * durch
			if not gewaehlt:
				# Ueberfall: der Erstschlag nimmt hoechstens die Haelfte des aktuellen Lebens.
				menge = minf(menge, c.werte.leben * UEBERFALL_ANTEIL)
			var echt := c.werte.schaden(menge, gewaehlt)
			abgefangen += roh * abzug
			_log(r, "%s trifft dich (−%d)." % [g.name, int(round(echt))])
			if r.rng.chance(float(d.get("blutung_chance", 0.0))):
				if gewaehlt and r.rng.chance(float(d.get("schwer_anteil", 0.0))):
					c.werte.setze("blutung_schwer")
					_log(r, "Du blutest stark!")
				elif not c.werte.hat("blutung_leicht"):
					c.werte.setze("blutung_leicht")
					_log(r, "Du blutest.")
			if gewaehlt and not c.werte.hat("krank") and r.rng.chance(float(d.get("krank_chance", 0.0)) * c.werte.fk("krankheit")):
				c.werte.setze("krank")
				_log(r, "Die Wunde entzündet sich. Du wirst krank.")
	if abgefangen > 0.0:
		for s in [c.inventar.weste, c.inventar.helm]:
			if s != null:
				s.zustand = snappedf(maxf(s.zustand - _verschleiss(c, abgefangen * RUESTUNG_VERSCHLEISS), 0.0), 0.001)

static func _verstaerkung(r: Raid) -> void:
	if bool(r.kampf.verstaerkung) or r.kampf.gegner.size() >= MAX_GEGNER:
		return
	if not r.rng.chance(VERSTAERKUNG_CHANCE):
		return
	var id: Variant = r.rng.pick_weighted(r.daten().get("gegner", {}))
	if id == null:
		return
	var e := _gegner_eintrag(str(id))
	e["neu"] = true   # greift in der Runde der Ankunft noch nicht an
	r.kampf.gegner.append(e)
	r.kampf.verstaerkung = true
	r.kampf.neu_verstaerkung = true
	_log(r, "Der Lärm lockt jemanden an: %s!" % e.name)

static func _sieg(r: Raid, c: Charakter) -> void:
	var beute: Array[ItemStack] = []
	var q := SchrittRegeln.qualitaet(r, c)
	for g in r.kampf.gegner:
		var d := Daten.gegner(str(g.id))
		r.xp_plus(int(d.get("xp", 0)), c)
		Erfahrung.erstes_mal(r, c, "gegner", str(g.id))
		var extra := 1 if (c.hat("jagd_plus") and g.id == "hund") else 0
		beute.append_array(Beute.wuerfle(str(d.get("beute_tabelle", "")), r.rng, q, extra))
	Beute.reste(beute, c, r.rng)
	for sd in r.kampf.get("danach", []):
		beute.append(ItemStack.from_dict(sd))
	r.kampf = {}
	r.nach_kampf = true
	r.schreibe("Der Kampf ist vorbei.")
	if not beute.is_empty():
		r.offen = EreignisRegeln.beute_fenster("Beute", "Du durchsuchst, was übrig ist.", beute)

## Fuehrt eine Spieleraktion aus. Rueckgabe: "" | "sieg" | "flucht" | "tot".
static func tue(r: Raid, c: Charakter, aktion: String, arg := -1) -> String:
	if r.kampf.is_empty() or r.beendet != "":
		return ""
	var ak := aktionen(r, c)
	if not ak.has(aktion) or not bool(ak[aktion].aktiv):
		return ""
	r.kampf.klemmt = false
	r.kampf.neu_verstaerkung = false
	var laut := false
	match aktion:
		"schuss_koerper":
			laut = _schiesse(r, c, false, arg)
		"schuss_kopf":
			laut = _schiesse(r, c, true, arg)
		"nahkampf":
			_schlage(r, c, arg)
		"nachladen":
			_lade_nach(r, c)
			# Perk "Schnelllader": manchmal kostet das Nachladen die Runde nicht.
			var frei := Boni.summe(c, "nachladen_frei")
			if frei > 0.0 and r.rng.chance(frei):
				_log(r, "Schnell nachgeladen – du bist sofort wieder dran.")
				return ""
		"item":
			if not benutze_item(r, c, arg):
				return ""
		"fliehen":
			if r.rng.chance(flucht_chance(r, c) / 100.0):
				r.kampf = {}
				r.nach_kampf = true
				r.schreibe("Du entkommst.")
				return "flucht"
			_log(r, "Die Flucht misslingt!")
	r.kampf.runde = int(r.kampf.runde) + 1
	if lebende(r).is_empty():
		_sieg(r, c)
		return "sieg"
	if laut:
		_verstaerkung(r)
	gegner_zug(r, c, true)
	c.werte.kampfrunde()
	if c.werte.tot():
		r.schreibe("Du gehst zu Boden.")
		r.beendet = "tot"
		r.kampf = {}
		r.offen = {}
		return "tot"
	return ""
