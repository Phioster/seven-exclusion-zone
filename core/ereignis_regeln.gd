class_name EreignisRegeln
extends RefCounted
## Erzeugt Ereignisse und loest die Wahl des Spielers auf.
## Ein offenes Ereignis liegt als Dictionary in Raid.offen und ist speicherbar.

const DIETRICH_CHANCE := 60
const DIETRICH_PLUS := 20
const AUFBRECHEN_LAERM := 0.30
const FALLE_SCHADEN := 15.0
const FALLE_FEHLER := 0.30
const FALLE_BEMERKEN := 50.0
const DIETRICH_MAX := 95
const ORT_SCHRITTE := 3
const UEBERLEBENDER_FEINDLICH := 0.10
const UEBERLEBENDER_BRAUCHT := 0.5
const HELFEN_KARMA := 2
const HELFEN_GABE := 0.4
const UEBERFALL_KARMA := -3
const ANOMALIE_CHANCE := 0.40
const ANOMALIE_SCHADEN := 20.0
const ANOMALIE_SCHRITTE := 2
const STRAHLUNG_DOSIS := 15.0
const STRAHLUNG_SCHRITTE := 3
const ORT_RISIKO := "Hier könnte jemand sein"
const ZWEI_GEGNER_AB := 12
const ZWEI_GEGNER_CHANCE := 0.25
const RUDEL_CHANCE := 0.30

# ---------- Hilfen ----------

static func _opt(id: String, text: String, risiko := "", aktiv := true) -> Dictionary:
	return {"id": id, "text": text, "risiko": risiko, "aktiv": aktiv}

static func _ereignis(typ: String, titel: String, text: String, optionen: Array, daten := {}) -> Dictionary:
	return {"typ": typ, "titel": titel, "text": text, "optionen": optionen, "daten": daten, "beute": []}

static func beute_fenster(titel: String, text: String, beute: Array[ItemStack]) -> Dictionary:
	var liste := []
	for s in beute:
		liste.append(s.to_dict())
	return {"typ": "beute", "titel": titel, "text": text, "optionen": [], "daten": {}, "beute": liste}

static func _name(id: String, n: int) -> String:
	var name := str(Daten.item(id).get("name", id))
	return "%d× %s" % [n, name] if n > 1 else name

static func _zeit_toedlich(r: Raid, c: Charakter, schritte: int) -> bool:
	var probe := Werte.from_dict(c.werte.to_dict())
	for i in schritte:
		probe.schritt(SchrittRegeln.ctx(r, c))
	return probe.tot()

static func _zeit_risiko(r: Raid, c: Charakter, schritte: int, sonst := "") -> String:
	return "Das würdest du nicht überleben!" if _zeit_toedlich(r, c, schritte) else sonst

## Laesst Zeit vergehen, ohne die Tiefe zu aendern. false, wenn die Figur dabei stirbt.
static func _zeit(r: Raid, c: Charakter, schritte: int) -> bool:
	for i in schritte:
		c.minuten += SchrittRegeln.MINUTEN_PRO_SCHRITT
		for m in c.werte.schritt(SchrittRegeln.ctx(r, c), r.rng):
			r.schreibe(m)
		if c.werte.tot():
			_tod(r, "Deine Kräfte verlassen dich.")
			return false
	return true

static func _tod(r: Raid, text: String) -> void:
	r.schreibe(text)
	r.beendet = "tot"
	r.offen = {}
	r.kampf = {}

static func _beute_oder_schluss(r: Raid, titel: String, text: String, beute: Array[ItemStack]) -> void:
	if beute.is_empty():
		r.offen = {}
	else:
		r.offen = beute_fenster(titel, text, beute)

static func _kampf_mit_beute(r: Raid, c: Charakter, gegner: Array, danach: Array[ItemStack], ueberfall := false) -> void:
	Kampf.beginne(r, c, gegner, ueberfall)
	var liste := []
	for s in danach:
		liste.append(s.to_dict())
	r.kampf["danach"] = liste

## Name der Beutetabelle fuer diese Sektion ("fund", "versteck", "kleinfund"); Kaiserfeld nutzt die Grundtabellen.
static func tabelle(r: Raid, art: String) -> String:
	var t: Variant = r.daten().get("tabellen", {})
	return str(t.get(art, art)) if t is Dictionary else art

static func _gegner_aus(gewichte: Dictionary, r: Raid) -> Array:
	var id: Variant = r.rng.pick_weighted(gewichte)
	if id == null:
		return ["hund"]
	var liste := [str(id)]
	var gruppe: Variant = Daten.gegner(str(id)).get("gruppe")
	if gruppe is Array:
		# Diese Gegnerart tritt von sich aus zu mehreren auf.
		var n := mini(r.rng.randi_range(int(gruppe[0]), int(gruppe[1])), Kampf.MAX_GEGNER)
		for i in n - 1:
			liste.append(str(id))
	elif str(id) == "hund":
		if r.rng.chance(RUDEL_CHANCE):
			liste.append("hund")
	elif r.tiefe >= ZWEI_GEGNER_AB and r.rng.chance(ZWEI_GEGNER_CHANCE):
		liste.append(str(id))
	return liste

# ---------- Einstieg ----------

## friedlich: direkt nach einem Kampf beginnt kein neuer Kampf.
static func beginne(typ: String, r: Raid, c: Charakter, friedlich := false) -> void:
	match typ:
		"fund":
			r.xp_plus(1, c)
			r.schreibe("Du findest etwas.")
			var fund := Beute.wuerfle(tabelle(r, "fund"), r.rng, SchrittRegeln.qualitaet(r, c))
			Beute.reste(fund, c, r.rng)
			_beute_oder_schluss(r, "Fund", "Zwischen Gerümpel liegt etwas Brauchbares.", fund)
		"versteck":
			var z := str(r.rng.pick_weighted(r.daten().get("versteck", {"offen": 60, "verschlossen": 30, "falle": 10})))
			if z == "falle":
				z = "falle_bemerkt" if r.rng.chance((FALLE_BEMERKEN + Boni.summe(c, "falle_bemerken")) / 100.0) else "falle_unbemerkt"
			versteck(r, c, z)
		"ort":
			ort(r, c, str(r.rng.pick(r.daten().get("orte", []))))
		"gegner":
			var gruppe := _gegner_aus(r.daten().get("gegner", {}), r)
			var blick := Boni.summe(c, "tiere_bemerken")
			if blick > 0.0 and _nur_tiere(gruppe) and r.rng.chance(blick):
				spuren(r, c, gruppe)
			else:
				# Manche Gegner lauern: der Kampf beginnt dann als Ueberfall (Perk "Wachsam" hilft).
				var lauer := 0.0
				for id in gruppe:
					lauer = maxf(lauer, float(Daten.gegner(str(id)).get("hinterhalt", 0.0)))
				Kampf.beginne(r, c, gruppe, lauer > 0.0 and r.rng.chance(lauer))
		"ueberfall":
			Kampf.beginne(r, c, [str(r.rng.pick_weighted(r.daten().get("gegner", {})))], true)
		"ueberlebender":
			var u: Dictionary = Daten.tabelle("ereignisse").ueberlebender
			var bitte := r.rng.randi_range(0, u.bitten.size() - 1) if r.rng.chance(UEBERLEBENDER_BRAUCHT) else -1
			var feindlich := r.rng.chance(UEBERLEBENDER_FEINDLICH) and not friedlich
			ueberlebender(r, c, feindlich, r.rng.randi_range(0, u.tausch.size() - 1), bitte)
		"anomalie":
			r.offen = _ereignis("anomalie", "Etwas stimmt hier nicht",
				"Die Luft über dem Weg flimmert, obwohl es nicht warm ist. Laub hängt reglos in der Luft.", [
				_opt("umgehen", "Umgehen (20 Minuten)", _zeit_risiko(r, c, ANOMALIE_SCHRITTE)),
				_opt("durchgehen", "Durchgehen", "%d %% Verletzung (%d Schaden)" % [int(ANOMALIE_CHANCE * 100), int(ANOMALIE_SCHADEN)])])
		"strahlung":
			var dosis := STRAHLUNG_DOSIS * Boni.faktor(c, "strahlung")
			r.offen = _ereignis("strahlung", "Ein Warnschild",
				"Ein verrostetes Warnschild hängt schief am Zaun. Dahinter ist das Gras gelb und tot.", [
				_opt("durchgehen", "Durchgehen", "+%d Strahlung" % int(round(dosis))),
				_opt("umgehen", "Umgehen (30 Minuten)", _zeit_risiko(r, c, STRAHLUNG_SCHRITTE))], {"dosis": dosis})
		"besonders":
			var ids := []
			for e in Daten.tabelle("ereignisse").besonders:
				if int(e.get("sektion", 0)) == r.sektion:
					ids.append(e.id)
			besonders(r, c, str(r.rng.pick(ids)))

# ---------- Versteck ----------

static func _versteck_beute(r: Raid, c: Charakter) -> Array[ItemStack]:
	var b := Beute.wuerfle(tabelle(r, "versteck"), r.rng, SchrittRegeln.qualitaet(r, c))
	Beute.reste(b, c, r.rng)
	return b

static func _hat_brecheisen(c: Charakter) -> bool:
	return (c.inventar.nahkampf != null and c.inventar.nahkampf.id == "brecheisen") or c.inventar.count_of("brecheisen") > 0

static func _dietrich_chance(c: Charakter) -> int:
	return mini(DIETRICH_CHANCE + int(Boni.summe(c, "dietrich")), DIETRICH_MAX)

static func _versteck_verschlossen(r: Raid, c: Charakter) -> void:
	r.offen = _ereignis("versteck", "Ein verschlossenes Versteck",
		"Unter einer losen Diele steht eine Blechkiste mit Vorhängeschloss.", [
		_opt("dietrich", "Dietrich benutzen (%d %%)" % _dietrich_chance(c), "Bei Fehlschlag bricht der Dietrich", c.inventar.count_of("dietrich") > 0),
		_opt("aufbrechen", "Mit dem Brecheisen aufbrechen", "%d %% lockt jemanden an" % int(AUFBRECHEN_LAERM * 100), _hat_brecheisen(c)),
		_opt("lassen", "Lassen")], {"zustand": "verschlossen"})

## zustand: offen | verschlossen | falle_bemerkt | falle_unbemerkt
static func versteck(r: Raid, c: Charakter, zustand: String) -> void:
	match zustand:
		"verschlossen":
			r.schreibe("Du entdeckst ein verschlossenes Versteck.")
			_versteck_verschlossen(r, c)
		"falle_bemerkt":
			r.schreibe("Du entdeckst ein Versteck. Ein dünner Draht spannt sich über den Deckel.")
			r.offen = _ereignis("versteck", "Ein Versteck mit Falle",
				"Ein Draht führt vom Deckel zu etwas, das du nicht genau erkennst.", [
				_opt("entschaerfen", "Entschärfen", "%d %% Verletzung (%d Schaden)" % [int(FALLE_FEHLER * 100), int(FALLE_SCHADEN)]),
				_opt("lassen", "Lassen")])
		"falle_unbemerkt":
			var echt := c.werte.schaden(FALLE_SCHADEN, false)
			r.schreibe("Du öffnest ein Versteck – eine Sprengfalle! (−%d)" % int(round(echt)))
			_oeffne_versteck(r, c)
		_:
			r.schreibe("Du entdeckst ein Versteck.")
			_oeffne_versteck(r, c)

static func _oeffne_versteck(r: Raid, c: Charakter) -> void:
	r.xp_plus(2, c)
	_beute_oder_schluss(r, "Versteck", "Jemand hat hier Vorräte gebunkert.", _versteck_beute(r, c))

static func _waehle_versteck(r: Raid, c: Charakter, id: String) -> void:
	match id:
		"dietrich":
			if r.rng.chance(_dietrich_chance(c) / 100.0):
				r.schreibe("Das Schloss springt auf.")
				_oeffne_versteck(r, c)
			else:
				c.inventar.remove("dietrich", 1)
				r.schreibe("Der Dietrich bricht ab.")
				_versteck_verschlossen(r, c)
		"aufbrechen":
			r.schreibe("Du hebelst die Kiste auf. Das Blech kreischt.")
			r.xp_plus(2, c)
			var beute := _versteck_beute(r, c)
			if r.rng.chance(AUFBRECHEN_LAERM):
				r.schreibe("Der Lärm bleibt nicht unbemerkt.")
				_kampf_mit_beute(r, c, [str(r.rng.pick_weighted(r.daten().get("gegner", {})))], beute)
			else:
				_beute_oder_schluss(r, "Versteck", "Jemand hat hier Vorräte gebunkert.", beute)
		"entschaerfen":
			if r.rng.chance(FALLE_FEHLER):
				var echt := c.werte.schaden(FALLE_SCHADEN, true)
				r.schreibe("Die Falle geht los! (−%d)" % int(round(echt)))
				if c.werte.tot():
					_tod(r, "Die Explosion war zu viel.")
					return
			else:
				r.schreibe("Du kappst den Draht. Nichts passiert.")
			_oeffne_versteck(r, c)
		"lassen":
			r.schreibe("Du lässt das Versteck in Ruhe.")
			r.offen = {}

# ---------- Ort ----------

static func ort_daten(id: String) -> Dictionary:
	for o in Daten.tabelle("orte"):
		if o.id == id:
			return o
	return {}

static func ort(r: Raid, c: Charakter, id: String) -> void:
	r.ort_bild = id
	var o := ort_daten(id)
	r.schreibe("Du erreichst: %s." % o.get("name", id))
	Erfahrung.erstes_mal(r, c, "ort", id)
	var ankunft: Array = o.get("ankunft", [])
	var text := str(r.rng.pick(ankunft)) if not ankunft.is_empty() else str(o.get("text", ""))
	r.offen = _ereignis("ort", str(o.get("name", id)), text, [
		_opt("durchsuchen", "Durchsuchen (30 Minuten)", _zeit_risiko(r, c, ORT_SCHRITTE, ORT_RISIKO)),
		_opt("weiter", "Weitergehen")], {"ort": id})

static func _waehle_ort(r: Raid, c: Charakter, id: String) -> void:
	var o := ort_daten(str(r.offen.daten.get("ort", "")))
	r.offen = {}
	if id != "durchsuchen":
		r.schreibe("Du gehst weiter.")
		return
	if not _zeit(r, c, ORT_SCHRITTE):
		return
	r.xp_plus(3, c)
	# Perk "Ortskenntnis": manchmal ein zusaetzlicher Fund.
	var kenntnis := Boni.summe(c, "ort_extra")
	var extra := 1 if kenntnis > 0.0 and r.rng.chance(kenntnis) else 0
	var beute := Beute.wuerfle(str(o.get("beute_tabelle", "")), r.rng, SchrittRegeln.qualitaet(r, c), extra)
	Beute.reste(beute, c, r.rng)
	if r.rng.chance(float(o.get("begegnung_chance", 0.0))):
		r.schreibe("Du bist hier nicht allein.")
		_kampf_mit_beute(r, c, _gegner_aus(o.get("gegner", {}), r), beute)
	else:
		r.schreibe("Du durchsuchst alles gründlich.")
		_beute_oder_schluss(r, str(o.get("name", "Ort")), "Das hast du gefunden.", beute)

# ---------- Spuren (Perk "Jaegerblick") ----------

static func _nur_tiere(gruppe: Array) -> bool:
	for id in gruppe:
		if not bool(Daten.gegner(str(id)).get("tier", false)):
			return false
	return not gruppe.is_empty()

## Der Spieler hat Tiere bemerkt, bevor sie ihn bemerken.
static func spuren(r: Raid, c: Charakter, gruppe: Array) -> void:
	r.schreibe("Du bemerkst frische Spuren.")
	r.offen = _ereignis("spuren", "Frische Spuren",
		"Abdrücke im Schlamm, ganz frisch. Hinter der nächsten Ecke scharrt etwas. Noch hat es dich nicht bemerkt.", [
		_opt("ausweichen", "Ausweichen (10 Minuten)", _zeit_risiko(r, c, 1)),
		_opt("anschleichen", "Anschleichen und zuerst zuschlagen", "Kampf")], {"gegner": gruppe.duplicate()})

static func _waehle_spuren(r: Raid, c: Charakter, id: String) -> void:
	var gruppe: Array = r.offen.daten.get("gegner", [])
	r.offen = {}
	if id == "ausweichen":
		r.schreibe("Du machst einen weiten Bogen.")
		_zeit(r, c, 1)
		return
	Kampf.beginne(r, c, gruppe)
	for g in r.kampf.gegner:
		g["neu"] = true   # sie setzen in der ersten Runde aus
	Kampf._log(r, "Du bist nah dran, bevor sie dich bemerken. Der erste Zug gehört dir.")

# ---------- Ueberlebender ----------

static func ueberlebender(r: Raid, c: Charakter, feindlich: bool, tausch_index: int, bitte_index: int) -> void:
	var u: Dictionary = Daten.tabelle("ereignisse").ueberlebender
	if feindlich:
		r.schreibe(str(r.rng.pick(u.feindlich)))
		Kampf.beginne(r, c, [str(r.rng.pick_weighted({"pluenderer": 60, "einzelgaenger": 40}))])
		return
	var t: Dictionary = u.tausch[tausch_index]
	var text := str(r.rng.pick(u.texte))
	r.schreibe("Du triffst einen Überlebenden.")
	var optionen := [_opt("tauschen", "Tauschen: %s gegen dein(e) %s" % [_name(t.gibt[0], int(t.gibt[1])), _name(t.will[0], int(t.will[1]))],
		"", c.inventar.count_of(str(t.will[0])) >= int(t.will[1]))]
	var daten := {"tausch": t}
	if bitte_index >= 0:
		var b: Array = u.bitten[bitte_index]
		daten["bitte"] = b
		text += " „Hast du %s für mich übrig?“" % _name(b[0], int(b[1]))
		optionen.append(_opt("helfen", "Helfen: %s geben" % _name(b[0], int(b[1])), "", c.inventar.count_of(str(b[0])) >= int(b[1])))
	optionen.append(_opt("weiter", "Weitergehen"))
	optionen.append(_opt("ueberfallen", "Überfallen", "Kampf, Karma %d" % UEBERFALL_KARMA))
	r.offen = _ereignis("ueberlebender", "Ein Überlebender", text, optionen, daten)

static func _gib(r: Raid, c: Charakter, items: Array, titel: String) -> void:
	var rest: Array[ItemStack] = []
	for e in items:
		var uebrig := c.inventar.add(str(e[0]), int(e[1]), false)
		if uebrig > 0:
			rest.append(ItemStack.make(str(e[0]), uebrig, false))
	if rest.is_empty():
		r.offen = {}
	else:
		r.schreibe("Nicht alles passt in deinen Rucksack.")
		r.offen = beute_fenster(titel, "Das passt nicht mehr hinein.", rest)

static func _waehle_ueberlebender(r: Raid, c: Charakter, id: String) -> void:
	var daten: Dictionary = r.offen.daten
	match id:
		"tauschen":
			var t: Dictionary = daten.tausch
			c.inventar.remove(str(t.will[0]), int(t.will[1]))
			r.schreibe("Ihr tauscht. Du bekommst %s." % _name(t.gibt[0], int(t.gibt[1])))
			_gib(r, c, [t.gibt], "Tausch")
		"helfen":
			var b: Array = daten.bitte
			c.inventar.remove(str(b[0]), int(b[1]))
			c.karma += HELFEN_KARMA
			r.xp_plus(2, c)
			r.schreibe("Du hilfst. „Danke. Das vergesse ich dir nicht.“")
			if r.rng.chance(HELFEN_GABE):
				r.schreibe("Zum Dank bekommst du etwas zurück.")
				_beute_oder_schluss(r, "Dankeschön", "„Nimm das. Ich brauch es nicht mehr.“", Beute.wuerfle("fund", r.rng))
			else:
				r.offen = {}
		"ueberfallen":
			c.karma += UEBERFALL_KARMA
			r.schreibe("Du greifst an.")
			Kampf.beginne(r, c, [str(r.rng.pick_weighted({"pluenderer": 60, "einzelgaenger": 40}))])
		_:
			r.schreibe("Ihr nickt euch zu und geht eurer Wege.")
			r.offen = {}

# ---------- Anomalie, Strahlung ----------

static func _waehle_anomalie(r: Raid, c: Charakter, id: String) -> void:
	r.offen = {}
	if id == "umgehen":
		r.schreibe("Du machst einen weiten Bogen.")
		_zeit(r, c, ANOMALIE_SCHRITTE)
		return
	if r.rng.chance(ANOMALIE_CHANCE):
		var echt := c.werte.schaden(ANOMALIE_SCHADEN, true)
		r.schreibe("Etwas reißt an dir, als würde die Luft selbst zupacken. (−%d)" % int(round(echt)))
		if c.werte.tot():
			_tod(r, "Du kommst nicht mehr hoch.")
	else:
		r.schreibe("Du gehst hindurch. Es kribbelt auf der Haut, mehr nicht.")

static func _waehle_strahlung(r: Raid, c: Charakter, id: String) -> void:
	var dosis := float(r.offen.daten.get("dosis", STRAHLUNG_DOSIS))
	r.offen = {}
	if id == "umgehen":
		r.schreibe("Du gehst außen herum.")
		_zeit(r, c, STRAHLUNG_SCHRITTE)
		return
	c.werte.strahlung += dosis
	c.werte.aktualisiere()
	r.schreibe("Du gehst durch das tote Gras. Im Mund schmeckt es nach Metall.")

# ---------- Besondere Ereignisse ----------

static func besonders_daten(id: String) -> Dictionary:
	for e in Daten.tabelle("ereignisse").besonders:
		if e.id == id:
			return e
	return {}

## Hat der Charakter den Gegenstand dabei? Angelegtes (z. B. das Brecheisen in der Hand) zaehlt mit.
static func _hat(c: Charakter, id: String, n: int) -> bool:
	var anzahl := c.inventar.count_of(id)
	for s in c.inventar.ausruestung():
		if s.id == id:
			anzahl += 1
	return anzahl >= n

static func _besonders_optionen(r: Raid, c: Charakter, e: Dictionary) -> Array:
	var optionen := []
	for o in e.get("optionen", []):
		var aktiv := true
		var braucht: Variant = o.get("braucht")
		if braucht is Array:
			aktiv = _hat(c, str(braucht[0]), int(braucht[1]))
		var risiko := str(o.get("risiko", ""))
		var zeit := int(o.get("zeit", 0))
		if zeit > 0:
			risiko = _zeit_risiko(r, c, zeit, risiko)
		optionen.append(_opt(str(o.id), str(o.text), risiko, aktiv))
	return optionen

static func besonders(r: Raid, c: Charakter, id: String) -> void:
	var e := besonders_daten(id)
	r.schreibe(str(e.get("titel", "")) + ".")
	r.offen = _ereignis("besonders", str(e.get("titel", "")), str(e.get("text", "")), _besonders_optionen(r, c, e), {"id": id})

static func _waehle_besonders(r: Raid, c: Charakter, option_id: String) -> void:
	var e := besonders_daten(str(r.offen.daten.get("id", "")))
	var o := {}
	for x in e.get("optionen", []):
		if x.id == option_id:
			o = x
	r.offen = {}
	if o.is_empty():
		return
	if int(o.get("zeit", 0)) > 0 and not _zeit(r, c, int(o.zeit)):
		return
	var gewichte := {}
	var ergebnisse: Array = o.ergebnisse
	for i in ergebnisse.size():
		gewichte[i] = float(ergebnisse[i].gewicht)
	var erg: Dictionary = ergebnisse[int(r.rng.pick_weighted(gewichte))]
	var w: Dictionary = erg.wirkung
	r.schreibe(str(erg.text))
	if bool(w.get("nimm", false)) and o.get("braucht") is Array:
		c.inventar.remove(str(o.braucht[0]), int(o.braucht[1]))
	c.karma += int(w.get("karma", 0))
	if int(w.get("xp", 0)) > 0:
		r.xp_plus(int(w.xp), c)
	if w.has("schaden"):
		c.werte.schaden(float(w.schaden), str(o.get("risiko", "")) != "")
		if c.werte.tot():
			_tod(r, "Das war zu viel.")
			return
	var beute: Array[ItemStack] = []
	for it in w.get("items", []):
		beute.append(ItemStack.make(str(it[0]), int(it[1]), false).als_fund())
	if w.has("beute_tabelle"):
		beute.append_array(Beute.wuerfle(str(w.beute_tabelle), r.rng, SchrittRegeln.qualitaet(r, c)))
	if w.has("kampf"):
		var danach: Array[ItemStack] = beute
		if w.has("danach_tabelle"):
			danach.append_array(Beute.wuerfle(str(w.danach_tabelle), r.rng, SchrittRegeln.qualitaet(r, c)))
		_kampf_mit_beute(r, c, w.kampf, danach)
		return
	_beute_oder_schluss(r, str(e.get("titel", "")), "Das bekommst du.", beute)

# ---------- Wahl ----------

static func _setze(r: Raid, id: String, feld: String, wert: Variant) -> void:
	for o in r.offen.get("optionen", []):
		if o.id == id:
			o[feld] = wert

## Berechnet Risiko und Verfuegbarkeit der Optionen neu – noetig, wenn der Spieler
## waehrend eines offenen Ereignisses etwas aus dem Rucksack benutzt hat.
static func erneuere(r: Raid, c: Charakter) -> void:
	if r.offen.is_empty():
		return
	var daten: Dictionary = r.offen.get("daten", {})
	match str(r.offen.typ):
		"versteck":
			if str(daten.get("zustand", "")) == "verschlossen":
				_setze(r, "dietrich", "aktiv", c.inventar.count_of("dietrich") > 0)
				_setze(r, "aufbrechen", "aktiv", _hat_brecheisen(c))
		"ort":
			_setze(r, "durchsuchen", "risiko", _zeit_risiko(r, c, ORT_SCHRITTE, ORT_RISIKO))
		"ueberlebender":
			var t: Dictionary = daten.get("tausch", {})
			if not t.is_empty():
				_setze(r, "tauschen", "aktiv", c.inventar.count_of(str(t.will[0])) >= int(t.will[1]))
			if daten.has("bitte"):
				_setze(r, "helfen", "aktiv", c.inventar.count_of(str(daten.bitte[0])) >= int(daten.bitte[1]))
		"spuren":
			_setze(r, "ausweichen", "risiko", _zeit_risiko(r, c, 1))
		"anomalie":
			_setze(r, "umgehen", "risiko", _zeit_risiko(r, c, ANOMALIE_SCHRITTE))
		"strahlung":
			_setze(r, "umgehen", "risiko", _zeit_risiko(r, c, STRAHLUNG_SCHRITTE))
		"besonders":
			r.offen.optionen = _besonders_optionen(r, c, besonders_daten(str(daten.get("id", ""))))

static func waehle(r: Raid, c: Charakter, option_id: String) -> void:
	if r.offen.is_empty() or r.beendet != "":
		return
	erneuere(r, c)
	var gefunden := false
	for o in r.offen.get("optionen", []):
		if o.id == option_id:
			if not bool(o.aktiv):
				return
			gefunden = true
	if not gefunden:
		return
	match str(r.offen.typ):
		"versteck":
			_waehle_versteck(r, c, option_id)
		"ort":
			_waehle_ort(r, c, option_id)
		"ueberlebender":
			_waehle_ueberlebender(r, c, option_id)
		"anomalie":
			_waehle_anomalie(r, c, option_id)
		"strahlung":
			_waehle_strahlung(r, c, option_id)
		"besonders":
			_waehle_besonders(r, c, option_id)
		"spuren":
			_waehle_spuren(r, c, option_id)
		_:
			r.offen = {}

# ---------- Beute-Fenster ----------

static func _ist_beute(r: Raid) -> bool:
	return str(r.offen.get("typ", "")) == "beute"

## Nimmt einen Stapel aus dem Beute-Fenster. Gibt zurueck, wie viele Stueck aufgenommen wurden.
static func nimm(r: Raid, c: Charakter, index: int) -> int:
	if not _ist_beute(r) or index < 0 or index >= r.offen.beute.size():
		return 0
	var s := ItemStack.from_dict(r.offen.beute[index])
	var genommen := 0
	if int(s.data().get("stapel", 1)) > 1:
		genommen = c.inventar.nimm_von(s)
	elif c.inventar.add_stack(s.kopie()):
		genommen = s.n
		s.n = 0
	if s.n <= 0:
		r.offen.beute.remove_at(index)
	else:
		r.offen.beute[index] = s.to_dict()
	if genommen > 0 and str(s.data().get("kat", "")) == "dokument":
		Erfahrung.erstes_mal(r, c, "dok", s.id)
	return genommen

## Nimmt alles, was passt. Gibt die Zahl der uebrigen Stapel zurueck; ein leeres Fenster schliesst sich.
static func nimm_alles(r: Raid, c: Charakter) -> int:
	if not _ist_beute(r):
		return 0
	var i := 0
	while i < r.offen.beute.size():
		var vorher: int = r.offen.beute.size()
		nimm(r, c, i)
		if r.offen.beute.size() == vorher:
			i += 1
	var rest: int = r.offen.beute.size()
	if rest == 0:
		r.offen = {}
	return rest

## Legt einen Stapel aus dem Rucksack ab. Ohne offenes Beute-Fenster entsteht eines ("Am Boden").
static func lege_ab(r: Raid, c: Charakter, inv_index: int) -> void:
	if r.beendet != "" or not r.kampf.is_empty():
		return
	if not r.offen.is_empty() and not _ist_beute(r):
		return
	if inv_index < 0 or inv_index >= c.inventar.stapel.size():
		return
	var s := c.inventar.stapel[inv_index]
	c.inventar.stapel.remove_at(inv_index)
	if r.offen.is_empty():
		var leer: Array[ItemStack] = []
		r.offen = beute_fenster("Am Boden", "Was du abgelegt hast, bleibt hier liegen, wenn du weitergehst.", leer)
	r.offen.beute.append(s.to_dict())

static func beute_schliessen(r: Raid) -> void:
	if _ist_beute(r):
		r.offen = {}
