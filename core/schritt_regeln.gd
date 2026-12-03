class_name SchrittRegeln
extends RefCounted
## Der Kern des Spiels: ein Tipp auf "Weiter" ist ein Schritt.

const MINUTEN_PRO_SCHRITT := 10
const MINUTEN_LANGSAM := 15
const RUECKWEG_TIEFE := 2
const NACHT_AB := 21 * 60
const NACHT_BIS := 6 * 60
const WAERME_TAG := 70.0
const WAERME_NACHT := -35.0
const WAERME_REGEN := -15.0
const WAERME_KAELTE := -40.0
const WAERME_NEBEL := -8.0
const RAST_SCHRITTE := 6
const RAST_ENERGIE := 25.0
const RAST_WAERME := 15.0
const RAST_UEBERFALL := 0.08
const HART_QUALITAET := 0.15
const FUND_RUHE := 1

static func start(c: Charakter, sektion: int, seed_value: int) -> Raid:
	var r := Raid.new()
	r.sektion = sektion
	r.rng = Rng.new(seed_value)
	r.start_minuten = c.minuten
	for s in c.inventar.stapel + c.inventar.ausruestung():
		s.gebracht = true
		s.geladen_gefunden = 0
	r.schreibe(Texte.zufall_sektion("start", sektion, r.rng))
	Erfahrung.erstes_mal(r, c, "sektion", str(sektion))
	return r

static func ist_nacht(minuten: int) -> bool:
	var m := minuten % 1440
	return m >= NACHT_AB or m < NACHT_BIS

static func kleidung_waerme(c: Charakter) -> float:
	var w := 0.0
	for s in [c.inventar.weste, c.inventar.helm]:
		if s != null:
			w += float(s.data().get("waerme", 0.0))
	return w

static func ziel_waerme(r: Raid, c: Charakter) -> float:
	var z := WAERME_TAG + kleidung_waerme(c)
	var k := Boni.faktor(c, "kaelte")   # Perk "Wetterfest"
	if ist_nacht(c.minuten):
		z += WAERME_NACHT * k
	if r.wetter == "regen":
		z += WAERME_REGEN * k
	elif r.wetter == "kaelte":
		z += WAERME_KAELTE * k
	elif r.wetter == "nebel":
		z += WAERME_NEBEL * k
	return clampf(z, 0.0, 100.0)

static func ctx(r: Raid, c: Charakter) -> Dictionary:
	return {"ueberladen": c.inventar.ist_langsam(), "ziel_waerme": ziel_waerme(r, c), "in_basis": false}

static func qualitaet(r: Raid, c: Charakter) -> float:
	var d := r.daten()
	var q := minf(r.tiefe * float(d.get("qualitaet_pro_tiefe", 0.02)), float(d.get("qualitaet_max", 0.6)))
	return q + (HART_QUALITAET if c.hart else 0.0)

## Was der Spieler gerade tun darf, mit Grund und Warnung.
static func erlaubt(r: Raid, c: Charakter) -> Dictionary:
	var e := {"weiter": true, "umkehren": true, "rasten": true, "grund": "", "warnung": "", "rast_warnung": ""}
	if r.beendet != "" or not r.offen.is_empty() or not r.kampf.is_empty():
		e.weiter = false
		e.umkehren = false
		e.rasten = false
		return e
	if c.werte.hat("erschoepft"):
		e.weiter = false
		e.grund = "Du bist erschöpft. Raste erst."
	elif not c.inventar.kann_gehen():
		e.weiter = false
		e.grund = "Zu schwer beladen. Wirf etwas weg."
	if e.weiter and c.werte.naechster_schritt_toedlich(ctx(r, c)):
		e.warnung = "Der nächste Schritt wäre tödlich!"
	var probe := Werte.from_dict(c.werte.to_dict())
	for i in RAST_SCHRITTE:
		probe.schritt(ctx(r, c))
	if probe.tot():
		e.rast_warnung = "Eine Rast würdest du so nicht überleben!"
	return e

static func gewichte(r: Raid, c: Charakter) -> Dictionary:
	var d := r.daten()
	var basis: Dictionary = d.get("gewichte", {})
	var gegner := float(basis.get("gegner", 0.0))
	gegner += minf(r.tiefe * float(d.get("tiefe_gegner_plus", 0.0)), float(d.get("tiefe_gegner_max", 10.0)))
	if ist_nacht(c.minuten):
		gegner *= float(d.get("nacht_gegner_faktor", 1.0))
	var g := {}
	if r.rueckweg:
		var rw: Dictionary = d.get("rueckweg", {})
		g = {"nichts": float(rw.get("nichts", 80.0)), "ueberlebender": float(rw.get("ueberlebender", 4.0)),
			"gegner": gegner * float(rw.get("gegner_faktor", 0.5))}
	else:
		for k in basis:
			g[k] = float(basis[k])
		g["gegner"] = gegner
		g["fund"] = float(g.get("fund", 0.0)) + minf(r.pech * float(d.get("pech_plus", 0.0)), float(d.get("pech_max", 0.0)))
	if r.nach_kampf:
		g["gegner"] = 0.0
	if r.fund_ruhe > 0:
		g["fund"] = 0.0
	return g

static func _wetter(r: Raid) -> void:
	var d := r.daten()
	if not r.rng.chance(float(d.get("wetter_wechsel", 0.0))):
		return
	var neu: Variant = r.rng.pick_weighted(d.get("wetter", {}))
	if neu != null and str(neu) != r.wetter:
		r.wetter = str(neu)
		r.schreibe(Texte.zufall("wetter_" + r.wetter, r.rng))

static func _stirb(r: Raid) -> void:
	r.beendet = "tot"
	r.offen = {}
	r.kampf = {}

static func weiter(r: Raid, c: Charakter) -> void:
	if not erlaubt(r, c).weiter:
		return
	r.ort_bild = ""
	c.minuten += MINUTEN_LANGSAM if c.inventar.ist_langsam() else MINUTEN_PRO_SCHRITT
	if r.rueckweg:
		r.tiefe = maxi(r.tiefe - RUECKWEG_TIEFE, 0)
	else:
		r.tiefe += 1
		if r.tiefe > r.max_tiefe:
			r.max_tiefe = r.tiefe
			r.xp_plus(1, c)
			if r.tiefe % Erfahrung.TIEFEN_MARKE == 0:
				Erfahrung.erstes_mal(r, c, "tiefe", "%d:%d" % [r.sektion, r.tiefe])
	_wetter(r)
	for m in c.werte.schritt(ctx(r, c), r.rng):
		r.schreibe(m)
	if c.werte.tot():
		r.schreibe(Texte.zufall("tot_werte", r.rng))
		_stirb(r)
		return
	if r.rueckweg and r.tiefe == 0:
		r.schreibe(Texte.zufall("heim", r.rng))
		r.beendet = "heim"
		return
	var typ := str(r.rng.pick_weighted(gewichte(r, c)))
	var friedlich := r.nach_kampf
	r.nach_kampf = false
	# Nach einem Fund kommt im naechsten Schritt keiner: so haeufen sich Funde nicht.
	r.fund_ruhe = FUND_RUHE if typ == "fund" else maxi(r.fund_ruhe - 1, 0)
	if typ == "nichts" or typ == "<null>":
		_nichts(r, c)
		return
	if ["fund", "versteck", "ort"].has(typ):
		r.pech = 0
	EreignisRegeln.beginne(typ, r, c, friedlich)

static func _nichts(r: Raid, c: Charakter) -> void:
	var d := r.daten()
	if r.rueckweg:
		r.schreibe(Texte.zufall_sektion("rueckweg", r.sektion, r.rng))
		return
	if r.rng.chance(float(d.get("kleinfund_chance", 0.0)) * Boni.faktor(c, "kleinfund")):
		var s := Beute.kleinfund(r.rng, EreignisRegeln.tabelle(r, "kleinfund"))
		if s != null:
			Beute.reste([s], c, r.rng)
			var rest := c.inventar.add(s.id, s.n, false, s.zustand, s.herkunft)
			if rest < s.n and str(s.data().get("kat", "")) == "dokument":
				Erfahrung.erstes_mal(r, c, "dok", s.id)
			if rest < s.n:
				s.n -= rest
				r.schreibe(Texte.zufall_sektion("kleinfund", r.sektion, r.rng, {"item": Texte.stapel_name(s)}))
				r.pech = 0
				r.xp_plus(1, c)
			else:
				r.schreibe(Texte.zufall("kleinfund_voll", r.rng, {"item": Texte.stapel_name(s)}))
			return
	r.pech += 1
	var key := "nichts_tag"
	if ist_nacht(c.minuten):
		key = "nichts_nacht"
	elif r.wetter == "regen":
		key = "nichts_regen"
	elif r.wetter == "nebel":
		key = "nichts_nebel"
	r.schreibe(Texte.zufall_sektion(key, r.sektion, r.rng))

static func umkehren(r: Raid, _c: Charakter) -> void:
	if r.beendet != "" or not r.offen.is_empty() or not r.kampf.is_empty():
		return
	r.rueckweg = not r.rueckweg
	r.schreibe(Texte.zufall("umkehr" if r.rueckweg else "weiter_rein", r.rng))

static func rasten(r: Raid, c: Charakter) -> void:
	if not erlaubt(r, c).rasten:
		return
	r.schreibe(Texte.zufall("rast", r.rng))
	for i in RAST_SCHRITTE:
		c.minuten += MINUTEN_PRO_SCHRITT
		for m in c.werte.schritt({"ueberladen": false, "ziel_waerme": ziel_waerme(r, c), "in_basis": false}, r.rng):
			r.schreibe(m)
		c.werte.energie += Werte.ENERGIE_PRO_SCHRITT
		if c.werte.tot():
			r.schreibe(Texte.zufall("tot_werte", r.rng))
			_stirb(r)
			return
	c.werte.energie += RAST_ENERGIE
	c.werte.waerme += RAST_WAERME
	c.werte.aktualisiere()
	if r.rng.chance(RAST_UEBERFALL):
		EreignisRegeln.beginne("ueberfall", r, c)
