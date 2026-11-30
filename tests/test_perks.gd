extends TestCase
## Jeder Perk wird an der Regel gemessen, auf die er wirkt, im Vergleich zu einem Charakter ohne Perk.

func _c(perks := {}, paket := "streuner") -> Charakter:
	var c := Charakter.neu("T", paket, false)
	c.xp = Erfahrung.fuer_level(71)
	c.perks = perks.duplicate()
	c.aktualisiere_boni()
	c.werte.leben = 50.0
	return c

func _alle_auf_2() -> Dictionary:
	var alle := {}
	for p in Boni.alle_perks():
		if str(p.get("ab", "")) == "":
			alle[p.id] = 2
	return alle

func _schritt_verbrauch(c: Charakter, feld: String) -> float:
	var r := SchrittRegeln.start(c, 7, 1)
	c.werte.waerme = SchrittRegeln.ziel_waerme(r, c)
	var vorher: float = c.werte.get(feld)
	c.werte.schritt(SchrittRegeln.ctx(r, c), null)
	return vorher - float(c.werte.get(feld))

func _index(c: Charakter, id: String) -> int:
	for i in c.inventar.stapel.size():
		if c.inventar.stapel[i].id == id:
			return i
	return -1

# ---------- Ueberleben ----------

func test_zaeh() -> void:
	assert_almost_eq(_schritt_verbrauch(_c(), "hunger"), Werte.HUNGER_PRO_SCHRITT)
	assert_almost_eq(_schritt_verbrauch(_c({"zaeh": 1}), "hunger"), Werte.HUNGER_PRO_SCHRITT * 0.9)
	assert_almost_eq(_schritt_verbrauch(_c({"zaeh": 2}), "durst"), Werte.DURST_PRO_SCHRITT * 0.8)

func test_eisenlunge() -> void:
	assert_almost_eq(_schritt_verbrauch(_c({"eisenlunge": 1}), "energie"), Werte.ENERGIE_PRO_SCHRITT * 0.9)
	assert_almost_eq(_schritt_verbrauch(_c({"eisenlunge": 2}), "energie"), Werte.ENERGIE_PRO_SCHRITT * 0.8)

func test_wetterfest_softens_cold_rain_and_night() -> void:
	var c := _c({"wetterfest": 2})
	var o := _c()
	var r := SchrittRegeln.start(c, 7, 1)
	c.minuten = 12 * 60
	o.minuten = 12 * 60
	r.wetter = "klar"
	assert_almost_eq(SchrittRegeln.ziel_waerme(r, c), SchrittRegeln.ziel_waerme(r, o), 0.001, "bei gutem Wetter kein Unterschied")
	r.wetter = "regen"
	assert_almost_eq(SchrittRegeln.ziel_waerme(r, c) - SchrittRegeln.ziel_waerme(r, o), -SchrittRegeln.WAERME_REGEN * 0.3)
	r.wetter = "klar"
	c.minuten = 23 * 60
	o.minuten = 23 * 60
	assert_almost_eq(SchrittRegeln.ziel_waerme(r, c) - SchrittRegeln.ziel_waerme(r, o), -SchrittRegeln.WAERME_NACHT * 0.3)

func test_leichtfuss_and_cap() -> void:
	var o := _c()
	var r := SchrittRegeln.start(o, 7, 1)
	Kampf.beginne(r, o, ["pluenderer"])
	assert_eq(Kampf.flucht_chance(r, _c({"leichtfuss": 1})) - Kampf.flucht_chance(r, o), 8)
	assert_eq(Kampf.flucht_chance(r, _c({"leichtfuss": 2})) - Kampf.flucht_chance(r, o), 15)
	assert_true(Kampf.flucht_chance(r, _c({"leichtfuss": 2}, "schmuggler")) <= 90)

func test_packesel_and_platzsparend() -> void:
	var o := _c()
	assert_almost_eq(_c({"packesel": 1}).inventar.tragkraft(), o.inventar.tragkraft() + 2.0)
	assert_almost_eq(_c({"platzsparend": 2}).inventar.gewicht(), o.inventar.gewicht() * 0.9)
	assert_almost_eq(_c({"platzsparend": 1}).inventar.gewicht(), o.inventar.gewicht() * 0.95)

# ---------- Medizin ----------

func test_feldscher_heals_more() -> void:
	var o := _c()
	var c := _c({"feldscher": 2})
	o.inventar.add("schmerzmittel", 1)
	c.inventar.add("schmerzmittel", 1)
	o.benutze(_index(o, "schmerzmittel"), Rng.new(1))
	c.benutze(_index(c, "schmerzmittel"), Rng.new(1))
	assert_almost_eq(o.werte.leben, 65.0)
	assert_almost_eq(c.werte.leben, 50.0 + 15.0 * 1.3)

func test_erste_hilfe_sometimes_keeps_bandage() -> void:
	var gespart := 0
	for seed in 400:
		var c := _c({"erste_hilfe": 2})
		c.werte.setze("blutung_leicht")
		var n := c.inventar.count_of("verband")
		var name := c.benutze(_index(c, "verband"), Rng.new(seed))
		assert_true(name != "")
		if c.inventar.count_of("verband") == n:
			gespart += 1
		assert_false(c.werte.hat("blutung_leicht"), "die Wirkung tritt immer ein")
	assert_between(gespart, 90, 150)

func test_erste_hilfe_not_for_big_kits_and_never_without_perk() -> void:
	for seed in 100:
		var c := _c({"erste_hilfe": 2})
		c.inventar.add("verbandskasten", 1)
		c.benutze(_index(c, "verbandskasten"), Rng.new(seed))
		assert_eq(c.inventar.count_of("verbandskasten"), 0)
		var o := _c()
		o.benutze(_index(o, "verband"), Rng.new(seed))
		assert_eq(o.inventar.count_of("verband"), 1)

func test_strahlenkundig() -> void:
	var o := _c()
	var c := _c({"strahlenkundig": 2})
	for x in [o, c]:
		var r := SchrittRegeln.start(x, 7, 1)
		EreignisRegeln.beginne("strahlung", r, x)
		EreignisRegeln.waehle(r, x, "durchgehen")
	assert_almost_eq(o.werte.strahlung, EreignisRegeln.STRAHLUNG_DOSIS)
	assert_almost_eq(c.werte.strahlung, EreignisRegeln.STRAHLUNG_DOSIS * 0.8)

func test_robuster_koerper() -> void:
	var o := _c()
	var c := _c({"robuster_koerper": 2})
	for x in [o, c]:
		x.werte.setze("blutung_schwer")
		x.werte.setze("krank")
	assert_almost_eq(_schritt_verbrauch(o, "leben"), Werte.BLUTUNG_SCHWER + Werte.KRANK_SCHADEN)
	assert_almost_eq(_schritt_verbrauch(c, "leben"), (Werte.BLUTUNG_SCHWER + Werte.KRANK_SCHADEN) * 0.8)
	assert_almost_eq(c.werte.kampf_blutung(), Werte.KAMPF_BLUTUNG_SCHWER * 0.8)

func test_abgehaertet() -> void:
	var c := _c({"abgehaertet": 2})
	c.werte.hunger = 0.0
	c.werte.durst = 0.0
	assert_almost_eq(_schritt_verbrauch(c, "leben"), 2.0 * Werte.MANGEL_SCHADEN * 0.8)

func test_krankheitsresistent() -> void:
	var krank_ohne := 0
	var krank_mit := 0
	for seed in 600:
		for paar in [[_c(), false], [_c({"krankheitsresistent": 2}), true]]:
			var x: Charakter = paar[0]
			x.werte.hunger = 20.0
			x.werte.wirkung({"hunger": 10, "risiko_krank": 0.5}, 1.0, Rng.new(seed))
			if x.werte.hat("krank"):
				if paar[1]:
					krank_mit += 1
				else:
					krank_ohne += 1
	assert_between(krank_ohne, 260, 340)
	assert_between(krank_mit, 170, 250)

func test_lethal_warning_uses_perk_factors() -> void:
	var o := _c()
	var c := _c({"robuster_koerper": 2})
	for x in [o, c]:
		x.werte.setze("blutung_schwer")
		x.werte.leben = 2.8
	var r := SchrittRegeln.start(o, 7, 1)
	assert_true(o.werte.naechster_schritt_toedlich(SchrittRegeln.ctx(r, o)))
	assert_false(c.werte.naechster_schritt_toedlich(SchrittRegeln.ctx(r, c)), "3 x 0,8 = 2,4 Schaden bei 2,8 Leben")

func test_factors_survive_save() -> void:
	var c := _c({"zaeh": 2, "robuster_koerper": 1})
	var e := Spielstand.entpacke(JSON.parse_string(JSON.stringify(Spielstand.packe(c, null))))
	assert_almost_eq((e.charakter as Charakter).werte.fk("hunger_durst"), 0.8)
	assert_almost_eq((e.charakter as Charakter).werte.fk("zustand_schaden"), 0.9)

# ---------- Kampf ----------

func test_ruhige_hand() -> void:
	var o := _c()
	assert_eq(Kampf.treffer_chance(_c({"ruhige_hand": 1}), o.inventar.waffe, false) - Kampf.treffer_chance(o, o.inventar.waffe, false), 5)
	assert_eq(Kampf.treffer_chance(_c({"ruhige_hand": 2}), o.inventar.waffe, true) - Kampf.treffer_chance(o, o.inventar.waffe, true), 10)

func _nahkampf_schaden(c: Charakter) -> float:
	var summe := 0.0
	for seed in 300:
		var r := SchrittRegeln.start(c, 7, seed)
		Kampf.beginne(r, c, ["einzelgaenger"])
		r.kampf.gegner[0].leben = 1000.0
		Kampf.tue(r, c, "nahkampf", 0)
		summe += 1000.0 - float(r.kampf.gegner[0].leben)
		c.werte.leben = 50.0
		c.werte.zustaende.clear()
	return summe

func test_messerkaempfer() -> void:
	var ohne := _nahkampf_schaden(_c())
	var mit := _nahkampf_schaden(_c({"messerkaempfer": 2}))
	assert_between(mit / ohne, 1.25, 1.35)

func test_schnelllader_sometimes_keeps_the_turn() -> void:
	var frei := 0
	for seed in 400:
		var c := _c({"schnelllader": 2})
		c.inventar.waffe.geladen = 0
		var r := SchrittRegeln.start(c, 7, seed)
		Kampf.beginne(r, c, ["pluenderer"])
		Kampf.tue(r, c, "nachladen")
		assert_true(c.inventar.waffe.geladen > 0)
		if int(r.kampf.runde) == 0:
			frei += 1
			assert_almost_eq(c.werte.leben, 50.0, 0.001, "kein Gegnerzug")
	assert_between(frei, 90, 150)

func test_reload_always_costs_turn_without_perk() -> void:
	for seed in 50:
		var c := _c()
		c.inventar.waffe.geladen = 0
		var r := SchrittRegeln.start(c, 7, seed)
		Kampf.beginne(r, c, ["pluenderer"])
		Kampf.tue(r, c, "nachladen")
		assert_eq(int(r.kampf.runde), 1)

func test_deckungssucher_and_ruestungsexperte() -> void:
	var o := _c()
	assert_almost_eq(Kampf.schaden_faktor(_c({"deckungssucher": 2})), Kampf.schaden_faktor(o) * 0.9)
	assert_almost_eq(Kampf.ruestung_abzug(_c({"ruestungsexperte": 2})), Kampf.ruestung_abzug(o) * 1.1)
	var r := SchrittRegeln.start(o, 7, 1)
	Kampf.beginne(r, o, ["pluenderer"])
	assert_almost_eq(Kampf.max_gegner_schaden(r, _c({"deckungssucher": 2})), Kampf.max_gegner_schaden(r, o) * 0.9)

func test_nerven_aus_stahl() -> void:
	var o := _c()
	o.inventar.waffe.zustand = 35.0
	assert_almost_eq(Kampf.klemm_chance(o.inventar.waffe, _c({"nerven_aus_stahl": 2})), Kampf.klemm_chance(o.inventar.waffe, o) * 0.6)
	assert_true(Kampf.klemm_chance(o.inventar.waffe, o) > 0.0)

func test_kampferprobt() -> void:
	var c := _c({"kampferprobt": 2})
	var vorher := c.werte.energie
	c.werte.kampfrunde()
	assert_almost_eq(vorher - c.werte.energie, Werte.KAMPF_ENERGIE * 0.8)

func test_pfleglich_slows_weapon_and_armor_wear() -> void:
	var verlust := {}
	for mit in [false, true]:
		var c := _c({"pfleglich": 2} if mit else {})
		var r := SchrittRegeln.start(c, 7, 3)
		Kampf.beginne(r, c, ["einzelgaenger"])
		r.kampf.gegner[0].leben = 1000.0
		var z := c.inventar.waffe.zustand
		Kampf.tue(r, c, "schuss_koerper", 0)
		verlust[mit] = z - c.inventar.waffe.zustand
	assert_true(float(verlust[false]) > 0.0)
	assert_almost_eq(float(verlust[true]), float(verlust[false]) * 0.7, 0.002)

## Review Focus: alles auf Stufe 2 plus Paket-Vorteil bleibt innerhalb der Grenzen.
func test_everything_maxed_stays_inside_caps() -> void:
	var alle := _alle_auf_2()
	assert_eq(alle.size(), 29)
	for paket in ["streuner", "soldat", "schmuggler", "forscher", "sanitaeter", "pluenderer"]:
		var c := _c(alle, paket)
		c.inventar.weste = ItemStack.make("schutzweste_leicht")
		c.inventar.helm = ItemStack.make("bauhelm")
		var r := SchrittRegeln.start(c, 7, 1)
		Kampf.beginne(r, c, ["hund"])
		assert_true(Kampf.flucht_chance(r, c) <= 90, paket)
		if c.inventar.waffe != null:
			assert_true(Kampf.treffer_chance(c, c.inventar.waffe, false) <= 95, paket)
		assert_true(Kampf.schaden_faktor(c) >= 0.30, paket)
		assert_true(Kampf.max_gegner_schaden(r, c) > 0.0, paket)
		assert_true(c.werte.fk("hunger_durst") >= 0.5, paket)
		assert_true(c.werte.fk("strahlung") >= 0.3, paket)
		assert_true(EreignisRegeln._dietrich_chance(c) <= 95, paket)

func test_damage_floor_even_with_absurd_armor() -> void:
	var c := _c({"deckungssucher": 2, "ruestungsexperte": 2})
	c.vorteile.clear()
	c.inventar.weste = ItemStack.make("schutzweste_leicht")
	c.inventar.helm = ItemStack.make("bauhelm")
	assert_true(Kampf.schaden_faktor(c) >= Kampf.SCHADEN_MIN)
	assert_true(Kampf.schaden_faktor(c) < 1.0)

## Der Auto-Kampf darf nie weniger Schaden annehmen, als wirklich kommen kann.
func test_auto_safety_bound_holds_with_damage_perks() -> void:
	for seed in 300:
		var c := _c({"deckungssucher": 2, "ruestungsexperte": 2, "robuster_koerper": 2})
		c.werte.leben = 100.0
		var r := SchrittRegeln.start(c, 7, seed)
		Kampf.beginne(r, c, ["pluenderer", "hund"])
		var grenze := AutoKampf.schlimmster_schaden(r, c)
		var vorher := c.werte.leben
		Kampf.gegner_zug(r, c, true)
		c.werte.kampfrunde()
		assert_true(vorher - c.werte.leben <= grenze + 0.001, "Seed %d: %s > %s" % [seed, vorher - c.werte.leben, grenze])

# ---------- Pluendern ----------

func test_schlossknacker() -> void:
	var o := _c()
	assert_eq(EreignisRegeln._dietrich_chance(_c({"schlossknacker": 1})) - EreignisRegeln._dietrich_chance(o), 15)
	assert_eq(EreignisRegeln._dietrich_chance(_c({"schlossknacker": 2}, "pluenderer")), 95)

func _fallen_bemerkt(perks: Dictionary) -> Array:
	var bemerkt := 0
	var fallen := 0
	for seed in 3000:
		var c := _c(perks)
		var r := SchrittRegeln.start(c, 7, seed)
		var leben := c.werte.leben
		EreignisRegeln.beginne("versteck", r, c)
		if c.werte.leben < leben:
			fallen += 1
		elif str(r.offen.get("titel", "")) == "Ein Versteck mit Falle":
			fallen += 1
			bemerkt += 1
	return [bemerkt, fallen]

func test_wachsam_notices_traps() -> void:
	var ohne := _fallen_bemerkt({})
	var eins := _fallen_bemerkt({"wachsam": 1})
	var zwei := _fallen_bemerkt({"wachsam": 2})
	assert_true(int(ohne[1]) > 150)
	assert_between(float(ohne[0]) / int(ohne[1]), 0.40, 0.60)
	assert_between(float(eins[0]) / int(eins[1]), 0.65, 0.85)
	assert_eq(int(zwei[0]), int(zwei[1]), "Stufe 2 bemerkt jede Falle")

func test_wachsam_takes_first_strike_but_not_the_fight() -> void:
	var getroffen_ohne := 0
	for seed in 200:
		var c := _c({"wachsam": 2})
		var r := SchrittRegeln.start(c, 7, seed)
		EreignisRegeln.beginne("ueberfall", r, c)
		assert_false(r.kampf.is_empty(), "der Kampf findet statt")
		assert_almost_eq(c.werte.leben, 50.0, 0.001, "kein Erstschlag")
		var o := _c()
		var ro := SchrittRegeln.start(o, 7, seed)
		EreignisRegeln.beginne("ueberfall", ro, o)
		if o.werte.leben < 50.0:
			getroffen_ohne += 1
	assert_true(getroffen_ohne > 60)

func _orts_funde(perks: Dictionary) -> int:
	var summe := 0
	for seed in 400:
		var c := _c(perks)
		c.inventar.stapel.clear()
		var r := SchrittRegeln.start(c, 7, seed)
		EreignisRegeln.ort(r, c, str(r.daten().orte[seed % (r.daten().orte as Array).size()]))
		EreignisRegeln.waehle(r, c, "durchsuchen")
		if not r.kampf.is_empty():
			summe += (r.kampf.get("danach", []) as Array).size()
		elif not r.offen.is_empty():
			summe += (r.offen.get("beute", []) as Array).size()
	return summe

func test_ortskenntnis_finds_more() -> void:
	var ohne := _orts_funde({})
	var mit := _orts_funde({"ortskenntnis": 2})
	assert_true(mit > ohne + 40, "%d gegen %d" % [mit, ohne])
	assert_true(mit < ohne + 140)

func test_spuernase_more_small_finds() -> void:
	var o := _c()
	var c := _c({"spuernase": 2})
	var funde := {false: 0, true: 0}
	for mit in [false, true]:
		for seed in 4000:
			var x := c if mit else o
			x.inventar.stapel.clear()
			var r := SchrittRegeln.start(x, 7, seed)
			SchrittRegeln._nichts(r, x)
			if not x.inventar.stapel.is_empty():
				funde[mit] += 1
	assert_true(int(funde[false]) > 200)
	assert_between(float(funde[true]) / int(funde[false]), 1.08, 1.34)

func test_resteverwerter_adds_material() -> void:
	var c := _c({"resteverwerter": 2})
	var extra := 0
	for seed in 500:
		var liste := [ItemStack.make("schrott", 2), ItemStack.make("verband", 1)]
		Beute.reste(liste, c, Rng.new(seed))
		assert_eq((liste[1] as ItemStack).n, 1, "nur Material")
		if (liste[0] as ItemStack).n == 3:
			extra += 1
	assert_between(extra, 120, 180)
	var liste2 := [ItemStack.make("schrott", 2)]
	Beute.reste(liste2, _c(), Rng.new(1))
	assert_eq((liste2[0] as ItemStack).n, 2)

func test_jaegerblick_tracks_only_for_animals() -> void:
	var spuren := 0
	var kaempfe := 0
	for seed in 1500:
		var c := _c({"jaegerblick": 2})
		var r := SchrittRegeln.start(c, 7, seed)
		EreignisRegeln.beginne("gegner", r, c)
		if str(r.offen.get("typ", "")) == "spuren":
			spuren += 1
			for id in r.offen.daten.gegner:
				assert_true(bool(db().gegner(str(id)).get("tier", false)))
		else:
			kaempfe += 1
			assert_false(r.kampf.is_empty())
	assert_true(spuren > 20, "Spuren: %d" % spuren)
	assert_true(kaempfe > spuren)
	for seed in 300:
		var o := _c()
		var r := SchrittRegeln.start(o, 7, seed)
		EreignisRegeln.beginne("gegner", r, o)
		assert_false(r.kampf.is_empty(), "ohne Perk immer Kampf")

func test_tracks_options_and_save() -> void:
	var c := _c({"jaegerblick": 2})
	var r := SchrittRegeln.start(c, 7, 1)
	EreignisRegeln.spuren(r, c, ["hund", "hund"])
	var e := Spielstand.entpacke(JSON.parse_string(JSON.stringify(Spielstand.packe(c, r))))
	assert_true(bool(e.ok), str(e.grund))
	var r2: Raid = e.raid
	var c2: Charakter = e.charakter
	var zeit := c2.minuten
	EreignisRegeln.waehle(r2, c2, "ausweichen")
	assert_true(r2.kampf.is_empty() and r2.offen.is_empty())
	assert_eq(c2.minuten, zeit + SchrittRegeln.MINUTEN_PRO_SCHRITT)
	EreignisRegeln.waehle(r, c, "anschleichen")
	assert_eq((r.kampf.gegner as Array).size(), 2)
	var leben := c.werte.leben
	Kampf.tue(r, c, "nahkampf", 0)
	assert_almost_eq(c.werte.leben, leben, 0.001, "die Tiere setzen in der ersten Runde aus")
	Kampf.tue(r, c, "nahkampf", 0)
	assert_eq(int(r.kampf.get("runde", 2)), 2)
