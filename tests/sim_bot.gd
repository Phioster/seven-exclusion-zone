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

static func spiele_mit(c: Charakter, sektion: int, ziel_tiefe: int, seed_value: int) -> Dictionary:
	var r := SchrittRegeln.start(c, sektion, seed_value)
	var gegner := {}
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
	var wert := 0.0
	for s in c.inventar.stapel + c.inventar.ausruestung():
		if not s.gebracht:
			wert += float(s.data().get("wert", 0.0)) * s.n
	return {"ende": ende, "wert": wert if ende == "heim" else 0.0, "tiefe": r.max_tiefe, "aktionen": aktionen, "gegner": gegner, "xp": r.xp}
