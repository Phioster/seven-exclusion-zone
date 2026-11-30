class_name SimBot
extends RefCounted
## Spielt einen Raid nur ueber die Regeln, so wie ein vorsichtiger Spieler.

const MAX_AKTIONEN := 900

static func _finde(c: Charakter, ids: Array) -> int:
	for i in c.inventar.stapel.size():
		if ids.has(c.inventar.stapel[i].id):
			return i
	return -1

static func _finde_kat(c: Charakter, kat: String, feld: String) -> int:
	for i in c.inventar.stapel.size():
		var d := c.inventar.stapel[i].data()
		if d.get("kat", "") == kat and float(d.get("wirkung", {}).get(feld, 0.0)) > 0.0 \
				and float(d.get("wirkung", {}).get("risiko_krank", 0.0)) == 0.0:
			return i
	return -1

## Index eines Items, das jetzt sinnvoll waere, oder -1.
static func _pflege(c: Charakter, im_kampf: bool) -> int:
	var w := c.werte
	if w.hat("blutung_schwer"):
		var i := _finde(c, ["druckverband", "verbandskasten"])
		if i >= 0:
			return i
	if w.hat("blutung_leicht") and not im_kampf:
		var i := _finde(c, ["verband", "druckverband"])
		if i >= 0:
			return i
	if w.leben < w.max_leben() * (0.4 if im_kampf else 0.6):
		var i := _finde(c, ["verbandskasten", "schmerzmittel"])
		if i >= 0:
			return i
	if im_kampf:
		return -1
	if w.hat("krank"):
		var i := _finde(c, ["antibiotikum"])
		if i >= 0:
			return i
	if w.hunger < 50.0:
		var i := _finde_kat(c, "essen", "hunger")
		if i >= 0:
			return i
	if w.durst < 50.0:
		var i := _finde_kat(c, "trinken", "durst")
		if i >= 0:
			return i
	return -1

static func _waehle(r: Raid, c: Charakter) -> String:
	var aktiv := {}
	for o in r.offen.optionen:
		if bool(o.aktiv) and not str(o.risiko).contains("nicht überleben"):
			aktiv[o.id] = o
	var gesund := c.werte.leben > c.werte.max_leben() * 0.6
	var wunsch: Array = []
	match str(r.offen.typ):
		"ort":
			wunsch = ["durchsuchen", "weiter"]
		"versteck":
			wunsch = ["dietrich", "aufbrechen", "entschaerfen", "lassen"] if gesund else ["dietrich", "lassen"]
		"ueberlebender":
			wunsch = ["helfen", "tauschen", "weiter"]
		"anomalie", "strahlung":
			wunsch = ["umgehen", "durchgehen"]
		_:
			for o in r.offen.optionen:
				if str(o.risiko) == "":
					wunsch.append(o.id)
			for o in r.offen.optionen:
				wunsch.append(o.id)
	for id in wunsch:
		if aktiv.has(id):
			return id
	for o in r.offen.optionen:
		if bool(o.aktiv):
			return o.id
	return ""

## Ergebnis: {ende: "heim"|"tot"|"haengt"|"sackgasse", wert, tiefe, aktionen, gegner: {id: n}}
static func spiele(paket: String, ziel_tiefe: int, seed_value: int, hart := false) -> Dictionary:
	return spiele_mit(Charakter.neu("Bot", paket, hart), 7, ziel_tiefe, seed_value)

## Ein Charakter fuer Simulationen: Level, Perks und zusaetzliche Ausruestung wie nach einigen Raids.
static func charakter(paket: String, level: int, perks := {}, ausruestung := {}, extras := []) -> Charakter:
	var c := Charakter.neu("Bot", paket, false)
	c.xp = Erfahrung.fuer_level(level)
	c.perks = perks.duplicate()
	for platz in ausruestung:
		var s := ItemStack.make(str(ausruestung[platz]))
		if platz == "waffe":
			s.geladen = int(s.data().get("magazin", 0))
		c.inventar.set(platz, s)
	c.aktualisiere_boni()
	for e in extras:
		c.inventar.add(str(e[0]), int(e[1]))
	c.werte.leben = c.werte.max_leben()
	return c

## Spielt einen begonnenen Raid zu Ende. Gibt "heim", "tot", "haengt" oder "sackgasse" zurueck.
static func _spiele_raid(r: Raid, c: Charakter, ziel_tiefe: int, gegner := {}, zaehler := [0]) -> String:
	var aktionen := 0
	var ende := "haengt"
	while aktionen < MAX_AKTIONEN:
		aktionen += 1
		if r.beendet != "":
			ende = r.beendet
			break
		if not r.kampf.is_empty():
			if int(r.kampf.runde) == 0:
				for g in r.kampf.gegner:
					gegner[g.id] = int(gegner.get(g.id, 0)) + 1
			var item := _pflege(c, true)
			if item >= 0 and Kampf.tue(r, c, "item", item) != "" or r.kampf.is_empty() or r.beendet != "":
				continue
			if c.werte.leben < c.werte.max_leben() * 0.3 or AutoKampf.schlimmster_schaden(r, c) >= c.werte.leben:
				Kampf.tue(r, c, "fliehen")
			else:
				Kampf.tue(r, c, AutoKampf.naechste_aktion(r, c))
			continue
		if not r.offen.is_empty():
			if str(r.offen.typ) == "beute":
				EreignisRegeln.nimm_alles(r, c)
				EreignisRegeln.beute_schliessen(r)
			else:
				var id := _waehle(r, c)
				if id == "":
					ende = "sackgasse"
					break
				EreignisRegeln.waehle(r, c, id)
			continue
		var item := _pflege(c, false)
		if item >= 0 and c.benutze(item, r.rng) != "":
			continue
		Kampf.lade(c)
		var schwach := c.werte.leben < c.werte.max_leben() * 0.45
		if not r.rueckweg and (r.tiefe >= ziel_tiefe or schwach):
			SchrittRegeln.umkehren(r, c)
			continue
		var e := SchrittRegeln.erlaubt(r, c)
		if bool(e.weiter):
			SchrittRegeln.weiter(r, c)
		elif not c.inventar.kann_gehen() and not c.inventar.stapel.is_empty():
			var schwer := 0
			for i in c.inventar.stapel.size():
				if c.inventar.stapel[i].gewicht() > c.inventar.stapel[schwer].gewicht():
					schwer = i
			EreignisRegeln.lege_ab(r, c, schwer)
			EreignisRegeln.beute_schliessen(r)
		elif bool(e.rasten):
			SchrittRegeln.rasten(r, c)
		else:
			ende = "sackgasse"
			break
	zaehler[0] = aktionen
	return ende

static func spiele_mit(c: Charakter, sektion: int, ziel_tiefe: int, seed_value: int) -> Dictionary:
	var r := SchrittRegeln.start(c, sektion, seed_value)
	var gegner := {}
	var zaehler := [0]
	var ende := _spiele_raid(r, c, ziel_tiefe, gegner, zaehler)
	var aktionen: int = zaehler[0]
	var wert := 0.0
	for s in c.inventar.stapel + c.inventar.ausruestung():
		if not s.gebracht:
			wert += float(s.data().get("wert", 0.0)) * s.n
	return {"ende": ende, "wert": wert if ende == "heim" else 0.0, "tiefe": r.max_tiefe, "aktionen": aktionen, "gegner": gegner, "xp": r.xp}

# ---------- Karriere: viele Raids hintereinander mit Leveln, Perks und Handel ----------

const PERK_FOLGE := ["deckungssucher", "zaeh", "ruhige_hand", "robuster_koerper", "feldscher", "leichtfuss", "packesel", "eisenlunge",
	"wachsam", "spuernase", "ortskenntnis", "pfleglich", "ruestungsexperte", "erste_hilfe", "abgehaertet", "kampferprobt"]

static func _kaufe_perks(c: Charakter) -> void:
	while c.perk_punkte() > 0:
		var gekauft := false
		for id in PERK_FOLGE:
			if c.kaufe_perk(id):
				gekauft = true
				break
		if not gekauft:
			for p in Boni.alle_perks():
				if c.kaufe_perk(str(p.id)):
					gekauft = true
					break
		if not gekauft:
			return

static func _bester_preis(c: Charakter, s: ItemStack) -> Array:
	var best := ["", 0]
	for h in Handel.alle():
		var p := Handel.verkaufspreis(c, str(h.id), s, s.n)
		if p > int(best[1]):
			best = [str(h.id), p]
	return best

## Zwischen zwei Raids: verkaufen, was man nicht braucht; bessere Ruestung anlegen; Vorraete nachkaufen; schlafen.
static func _basis(c: Charakter) -> void:
	_kaufe_perks(c)
	var i := 0
	while i < c.inventar.stapel.size():
		var s := c.inventar.stapel[i]
		var d := s.data()
		var kat := str(d.get("kat", ""))
		var platz := Inventar.platz_fuer(d)
		if kat == "ruestung" or kat == "rucksack":
			var alt: ItemStack = c.inventar.get(platz)
			var feld := "schutz" if kat == "ruestung" else "plaetze"
			if alt == null or float(d.get(feld, 0)) > float(alt.data().get(feld, 0)):
				if c.inventar.anlegen(i):
					continue
		if ["material", "wertsache", "waffe", "ruestung", "rucksack", "werkzeug"].has(kat) and s.id != "dietrich":
			var b := _bester_preis(c, s)
			if int(b[1]) > 0 and Handel.verkaufe(c, str(b[0]), i, s.n) > 0:
				continue
		i += 1
	var kaliber := str(c.inventar.waffe.data().get("kaliber", "")) if c.inventar.waffe != null else ""
	var wuensche := [["verband", 3, "arzt"], ["schmerzmittel", 2, "arzt"], ["druckverband", 1, "arzt"], ["dosenbohnen", 2, "kraemer"], ["wasser", 2, "kraemer"]]
	if kaliber != "":
		wuensche.append([kaliber, 24, "waffenmeister"])
	for w in wuensche:
		var versuche := 0
		while c.inventar.count_of(str(w[0])) < int(w[1]) and versuche < 6:
			versuche += 1
			if Handel.kaufe(c, str(w[2]), str(w[0])) != "":
				break
	LagerAktionen.schlafen(c, "morgen")

## Spielt `raids` Raids hintereinander, immer in der hoechsten offenen Sektion.
## Ergebnis: {level: [Level nach jedem Raid], offen: {6: Raid-Nr, 5: Raid-Nr}, tode, geld, xp_pro_raid}
static func karriere(paket: String, raids: int, seed_value: int) -> Dictionary:
	var c := Charakter.neu("Bot", paket, false)
	var level := []
	var offen := {}
	var tode := 0
	var vorsicht := 0   # nach einem Tod geht der Bot wie ein Spieler erst einmal eine Sektion zurueck
	var raids_in := {}
	for n in raids:
		_basis(c)
		var sektion := 7
		for nr in [6, 5]:
			if LagerAktionen.sektion_grund(c, nr) == "":
				sektion = nr
				if not offen.has(nr):
					offen[nr] = n
		if vorsicht > 0:
			vorsicht -= 1
			sektion = mini(sektion + 1, 7)
		if LagerAktionen.aufbruch_grund(c, sektion) != "":
			sektion = 7
		raids_in[sektion] = int(raids_in.get(sektion, 0)) + 1
		var r := SchrittRegeln.start(c, sektion, seed_value * 1000 + n)
		var e := _spiele_raid(r, c, 12)
		if e == "heim":
			Ausgang.heimkehr(c, r)
		else:
			tode += 1
			vorsicht = 2
			r.beendet = "tot"
			Ausgang.tod(c, r)
		level.append(c.level())
	return {"level": level, "offen": offen, "tode": tode, "geld": Handel.geld(c), "xp": c.xp, "raids_in": raids_in}
