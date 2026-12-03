class_name InventarPanel
extends Control
## Rucksack, Beute und Lager in einem Fenster. modus: "raid" | "beute" | "lager" | "kampf".

signal geaendert
signal geschlossen
signal kampf_item(index: int)

const PLATZ_NAMEN := {"waffe": "Waffe", "nahkampf": "Nahkampf", "helm": "Kopf", "weste": "Körper", "rucksack": "Rucksack"}

const FACH := 124   ## fuenf Faecher plus Rollbalken passen in die Inhaltsbreite

var main: Node
var modus := "raid"
var oben := 0.0             ## ab hier beginnt das Fenster (laesst z. B. die Buehne frei)
var _liste: VBoxContainer
var _kopf: Label
var _meldung: Label
var _titel: Label
var _roll: ScrollContainer
var _alles: Button
var _schnell: Schnellreihe
var _zieh: Fach             ## das Fach, dessen Inhalt gerade am Finger haengt
var _geist: TextureRect     ## Bild am Finger
var _roll_fest := 0
var _zustand: WerteAnzeige
var _teile := {}            ## Name -> Knoten in der Liste

const WERT_NAMEN := {"leben": "Leben", "hunger": "Hunger", "durst": "Durst", "energie": "Energie", "waerme": "Wärme", "strahlung": "Strahlung"}

func _init(m: Node = null, modus_name := "raid", ab := 0.0) -> void:
	main = m
	modus = modus_name
	oben = ab
	name = "Inventar"

func _ready() -> void:
	UI.fuelle(self)
	offset_top = oben
	var bg := ColorRect.new()
	bg.color = UI.HINTERGRUND
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(UI.fuelle(bg))
	# Blech hinter dem ganzen Inhalt: die Faecher sitzen als Mulden darin.
	var blech := Panel.new()
	blech.name = "blech"
	blech.add_theme_stylebox_override("panel", UI.stil("blech", 16, 0))
	blech.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(UI.fuelle(blech))
	blech.offset_left = 8
	blech.offset_right = -8
	blech.offset_top = 8
	blech.offset_bottom = -8
	var m := UI.rand_behaelter(self)
	if oben > 0.0:
		m.add_theme_constant_override("margin_top", UI.ABSTAND)
	add_child(UI.fuelle(m))
	var v := UI.spalte(10)
	m.add_child(v)
	_titel = UI.label("", UI.SCHRIFT_TITEL if oben <= 0.0 else UI.SCHRIFT)
	v.add_child(_titel)
	_kopf = UI.label("", UI.SCHRIFT_KLEIN, UI.TEXT_MATT)
	_kopf.name = "kopf"
	v.add_child(_kopf)
	_liste = UI.spalte(8)
	_roll = UI.rollen(_liste)
	_roll.name = "liste_rollen"
	v.add_child(_roll)
	_baue_liste()
	_meldung = UI.label("", UI.SCHRIFT_KLEIN, UI.GELB)
	_meldung.name = "meldung"
	v.add_child(_meldung)
	var z := UI.zeile()
	if modus == "beute":
		_alles = UI.faerbe(UI.knopf("Alles nehmen", "alles_nehmen"), UI.GRUEN)
		_alles.pressed.connect(_alles_nehmen)
		z.add_child(_alles)
	var zu := UI.knopf("Fertig" if modus != "kampf" else "Zurück", "schliessen")
	zu.pressed.connect(func() -> void: geschlossen.emit())
	z.add_child(zu)
	v.add_child(z)
	zeige()

func _teil(name: String, knoten: Control) -> Control:
	knoten.name = name
	knoten.mouse_filter = Control.MOUSE_FILTER_PASS
	_teile[name] = knoten
	_liste.add_child(knoten)
	return knoten

func _raster_teil(name: String, praefix: String, bei: Callable) -> void:
	var g := Raster.new(5, FACH, praefix)
	g.gewaehlt.connect(bei)
	if modus != "kampf":
		g.gehalten.connect(_hebe_auf)
	_teil(name, g)

## Baut die Abschnitte einmal auf; zeige() fuellt sie nur neu. So bleibt die Rollposition erhalten.
func _baue_liste() -> void:
	var meins := func() -> void:
		_teil("kopf_meins", UI.label("", UI.SCHRIFT_KLEIN, UI.TEXT_MATT))
		var balken := GridContainer.new()
		balken.columns = 2
		balken.add_theme_constant_override("h_separation", 20)
		balken.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for e in [["plaetze", "Plätze", UI.BLAU], ["gewicht", "Gewicht", UI.GRUEN]]:
			var b := Balken.new(str(e[1]), e[2])
			b.name = str(e[0])
			b.schmal()
			balken.add_child(b)
		_teil("balken", balken)
		_raster_teil("raster_meins", "inv", _tippe_meins)
	var schnell := func() -> void:
		_teil("kopf_schnell", UI.label("Schnellfächer – Gegenstand halten und hierher ziehen", UI.SCHRIFT_KLEIN, UI.TEXT_MATT))
		_schnell = Schnellreihe.new("invschnell", 100)
		_schnell.getippt.connect(_tippe_schnell)
		_schnell.gehalten.connect(_hebe_auf)
		_teil("schnell", _schnell)
		_teil("kopf_zustand", UI.label("Zustand", UI.SCHRIFT_KLEIN, UI.TEXT_MATT))
		_zustand = WerteAnzeige.new()
		_teil("inv_zustand", _zustand)
	var angelegt := func() -> void:
		_teil("kopf_angelegt", UI.label("Angelegt", UI.SCHRIFT_KLEIN, UI.TEXT_MATT))
		_teil("ausruestung", _baue_ausruestung())
	if modus == "beute":
		_teil("kopf_gefunden", UI.label("Gefunden – antippen zum mitnehmen", UI.SCHRIFT_KLEIN, UI.GRUEN.lightened(0.3)))
		_raster_teil("raster_fund", "beute", _nimm)
		_teil("fund_leer", UI.label("Hier liegt nichts mehr.", UI.SCHRIFT_KLEIN, UI.TEXT_MATT))
		_teil("trenner", HSeparator.new())
		meins.call()
		angelegt.call()
	elif modus == "kampf":
		meins.call()
	else:
		if modus == "lager":
			_teil("kopf_lager", UI.label("", UI.SCHRIFT_KLEIN, UI.BLAU.lightened(0.3)))
			_raster_teil("raster_lager", "lager", _aktionen_lager)
			_teil("lager_leer", UI.label("Das Lager ist leer.", UI.SCHRIFT_KLEIN, UI.TEXT_MATT))
			_teil("trenner", HSeparator.new())
			meins.call()
			schnell.call()
			angelegt.call()
		else:
			angelegt.call()
			meins.call()
			schnell.call()

## Die Figur in der Mitte, links Waffen, rechts Kleidung und Rucksack.
func _baue_ausruestung() -> Control:
	var z := UI.zeile(12)
	z.alignment = BoxContainer.ALIGNMENT_CENTER
	var links := UI.spalte(8)
	links.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var rechts := UI.spalte(8)
	rechts.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for platz in Inventar.AUSRUESTUNG:
		var gross: bool = platz == "waffe" or platz == "nahkampf"
		var f := Fach.new(124 if gross else 80)
		f.name = "aus_%s" % platz
		f.leer_text = str(PLATZ_NAMEN[platz])
		f.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		f.pressed.connect(_aktionen_ausruestung.bind(platz))
		f.zone = "aus"
		f.platz = platz
		f.gehalten.connect(_hebe_auf)
		(links if gross else rechts).add_child(f)
	var figur := TextureRect.new()
	figur.name = "figur"
	figur.stretch_mode = TextureRect.STRETCH_SCALE
	figur.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	figur.custom_minimum_size = Vector2(192, 256)
	figur.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var id := str(c().paket) if c() != null else ""
	figur.texture = Bilder.hole("figur", id if Bilder.hat("figur", id) else "standard")
	z.add_child(links)
	z.add_child(figur)
	z.add_child(rechts)
	return z

func c() -> Charakter:
	return main.charakter

func r() -> Raid:
	return main.raid

static func zeile_text(s: ItemStack) -> String:
	var d := s.data()
	var t := str(d.get("name", s.id))
	if s.n > 1:
		t += " ×%d" % s.n
	var extra := ["%.1f kg" % s.gewicht()]
	var kat := str(d.get("kat", ""))
	if kat == "waffe" or kat == "ruestung":
		extra.append("Zustand %d %%" % int(s.zustand))
	if kat == "waffe" and int(d.get("magazin", 0)) > 0:
		extra.append("%d/%d" % [s.geladen, int(d.magazin)])
	if s.herkunft == "fund":
		extra.append("Raidfund")
	for m in s.mods.values():
		extra.append(str(Daten.item(str(m)).get("name", m)))
	return "%s\n%s" % [t, " · ".join(extra)]

## Kampf- und Tragewerte von Waffen, Kleidung und Taschen. Leer bei allem anderen.
static func daten_text(s: ItemStack) -> String:
	var d := s.data()
	var teile := []
	match str(d.get("kat", "")):
		"waffe":
			var schaden := "Schaden %d" % int(round(Kampf.schaden_basis(s, false)))
			if int(d.get("schuesse", 1)) > 1:
				schaden += " ×%d Schuss" % int(d.schuesse)
			teile.append(schaden)
			teile.append("Treffer %d %%" % int(d.get("treffer", 0)))
			var kaliber := str(d.get("kaliber", ""))
			if kaliber != "":
				teile.append(str(Daten.item(kaliber).get("name", kaliber)))
			teile.append("laut" if Kampf.ist_laut(s) else "leise")
		"ruestung":
			teile.append("Schutz %d %%" % int(d.get("schutz", 0)))
			if float(d.get("waerme", 0.0)) > 0.0:
				teile.append("Wärme +%d" % int(d.waerme))
		"rucksack":
			teile.append("%d Plätze" % int(d.get("plaetze", 0)))
			teile.append("+%d kg Tragkraft" % int(d.get("tragkraft", 0)))
	return " · ".join(teile)

## Kurzfassung fuer enge Karten beim Haendler.
static func daten_kurz(id: String) -> String:
	var d := Daten.item(id)
	match str(d.get("kat", "")):
		"waffe":
			var mal := " ×%d" % int(d.schuesse) if int(d.get("schuesse", 1)) > 1 else ""
			return "Schaden %d%s · %d %%" % [int(d.get("schaden", 0)), mal, int(d.get("treffer", 0))]
		"ruestung":
			return "Schutz %d %% · Wärme +%d" % [int(d.get("schutz", 0)), int(d.get("waerme", 0))]
		"rucksack":
			return "%d Plätze · +%d kg" % [int(d.get("plaetze", 0)), int(d.get("tragkraft", 0))]
	return ""

func _daten_zeile(v: VBoxContainer, s: ItemStack) -> void:
	var t := daten_text(s)
	if t == "":
		return
	var l := UI.label(t, UI.SCHRIFT_KLEIN, UI.GELB)
	l.name = "daten"
	v.add_child(l)

## Was ein Gegenstand bewirkt, inklusive Risiko. Leer, wenn er nichts bewirkt.
static func wirkung_text(d: Dictionary) -> String:
	var w: Dictionary = d.get("wirkung", {})
	var teile := []
	for k in ["leben", "hunger", "durst", "energie", "waerme", "strahlung"]:
		var v := float(w.get(k, 0.0))
		if v != 0.0:
			teile.append("%s %s%d" % [WERT_NAMEN[k], "+" if v > 0.0 else "−", int(absf(v))])
	var heilt := []
	for z in w.get("heilt", []):
		heilt.append(str(WerteAnzeige.ZUSTAND_NAMEN.get(z, z)))
	if not heilt.is_empty():
		teile.append("heilt: " + ", ".join(heilt))
	if heilt.size() == 1 and (w.get("heilt", []) as Array).has("blutung_leicht"):
		teile.append("bremst: Starke Blutung")
	if float(w.get("risiko_krank", 0.0)) > 0.0:
		teile.append("! %d %% Krankheitsrisiko" % int(float(w.risiko_krank) * 100))
	return " · ".join(teile)

func melde(text: String) -> void:
	_meldung.text = text

static func _verbrauchbar(s: ItemStack) -> bool:
	return ["essen", "trinken", "med"].has(s.data().get("kat", ""))

func _tippe_meins(i: int) -> void:
	if modus == "kampf":
		kampf_item.emit(i)
	else:
		_aktionen_stapel(i)

func zeige() -> void:
	var inv := c().inventar
	_titel.text = {"raid": "Rucksack", "beute": "Beute", "lager": "Lager", "kampf": "Was benutzen?"}[modus]
	_kopf.text = ""
	_kopf.visible = false
	var ist_beute := modus == "beute" and r() != null and str(r().offen.get("typ", "")) == "beute"
	if modus == "beute":
		var beute: Array[ItemStack] = []
		if ist_beute:
			_titel.text = str(r().offen.get("titel", "Beute"))
			_kopf.text = str(r().offen.get("text", ""))
			_kopf.visible = _kopf.text != ""
			for sd in r().offen.beute:
				beute.append(ItemStack.from_dict(sd))
		(_teile.raster_fund as Raster).zeige(beute, 5, UI.GRUEN)
		(_teile.fund_leer as Control).visible = beute.is_empty()
		if _alles != null:
			_alles.disabled = beute.is_empty()
	if modus == "lager":
		(_teile.kopf_lager as Label).text = "Im Lager %d/%d – antippen für Aktionen, halten zum Ziehen" % [c().lager.size(), Charakter.LAGER_PLAETZE]
		# Nur so viele Reihen wie noetig plus eine freie, damit der Rucksack darunter in Sicht bleibt.
		var reihen := int(ceil((c().lager.size() + 1) / 5.0)) + 1
		(_teile.raster_lager as Raster).zeige(c().lager, mini(reihen * 5, Charakter.LAGER_PLAETZE), UI.BLAU)
		(_teile.lager_leer as Control).visible = c().lager.is_empty()
	var platz := "Plätze %d/%d · %.1f/%.1f kg%s" % [inv.stapel.size(), inv.plaetze(), inv.gewicht(), inv.tragkraft(),
		" · überladen" if inv.ist_langsam() else ""]
	(_teile.kopf_meins as Label).text = "Dein Rucksack" if modus == "kampf" else "Dein Rucksack (%s) – antippen für Aktionen" % platz
	((_teile.balken as Control).get_node("plaetze") as Balken).setze(inv.stapel.size(), maxf(inv.plaetze(), 1.0))
	((_teile.balken as Control).get_node("gewicht") as Balken).setze(inv.gewicht(), maxf(inv.tragkraft(), 0.1))
	var meins := _teile.raster_meins as Raster
	meins.zeige(inv.stapel, inv.plaetze())
	if modus == "kampf":
		meins.sperre_ausser(_verbrauchbar)
	if _schnell != null:
		_schnell.zeige(c())
		_zustand.zeige(c().werte)
	if _teile.has("kopf_angelegt"):
		(_teile.kopf_angelegt as Label).text = angelegt_text(c())
	if _teile.has("ausruestung"):
		for platz_name in Inventar.AUSRUESTUNG:
			var f := (_teile.ausruestung as Control).find_child("aus_%s" % platz_name, true, false) as Fach
			var s: ItemStack = inv.get(platz_name)
			f.zeige(s)
			f.disabled = s == null

## Ueberschrift der Ausruestung mit dem, was sie im Kampf bringt.
static func angelegt_text(ch: Charakter) -> String:
	var inv := ch.inventar
	var teile := ["Angelegt"]
	for s in [inv.waffe, inv.nahkampf]:
		if s != null:
			var mal := " ×%d" % int(s.data().schuesse) if int(s.data().get("schuesse", 1)) > 1 else ""
			teile.append("%s %d%s" % ["Schuss" if s == inv.waffe else "Nahkampf", int(round(Kampf.schaden_basis(s, false))), mal])
	teile.append("Schutz %d %%" % int(round(Kampf.ruestung_abzug(ch) * 100.0)))
	return " · ".join(teile)

## Ein Schnellfach im Rucksack oeffnet die Aktionen des Gegenstands; so laesst es sich benutzen oder freigeben.
func _tippe_schnell(platz: int) -> void:
	if c().schnell_id(platz) == "":
		melde("Tippe einen Gegenstand an und wähle „Auf Schnellfach legen“.")
		return
	var index := c().schnell_index(platz)
	if index < 0:
		melde("Davon hast du nichts mehr im Rucksack.")
	else:
		_aktionen_stapel(index)

func _fertig(text := "") -> void:
	UI.schliesse(self, "Aktionen")
	melde(text)
	zeige()
	geaendert.emit()

func _nimm(i: int) -> void:
	var s := ItemStack.from_dict(r().offen.beute[i])
	var n := EreignisRegeln.nimm(r(), c(), i)
	if n == 0:
		_fertig("Kein Platz im Rucksack.")
	elif n < s.n:
		_fertig("Nur %d von %d aufgenommen – kein Platz mehr." % [n, s.n])
	elif (r().offen.beute as Array).is_empty():
		# Alles mitgenommen: das Fenster hat nichts mehr zu zeigen.
		geaendert.emit()
		geschlossen.emit()
	else:
		_fertig("")

func _alles_nehmen() -> void:
	var rest := EreignisRegeln.nimm_alles(r(), c())
	if rest == 0:
		geaendert.emit()
		geschlossen.emit()
	else:
		_fertig("Nicht alles passt in den Rucksack.")

# ---------- Ziehen ----------

func _hebe_auf(f: Fach) -> void:
	if _zieh != null or f.stapel == null or get_node_or_null("Aktionen") != null:
		return
	_zieh = f
	f.set_block_signals(true)   # das Loslassen soll kein Tipp sein
	f.modulate.a = 0.35
	_roll_fest = _roll.scroll_vertical
	_geist = TextureRect.new()
	_geist.name = "geist"
	_geist.texture = Bilder.hole("item", f.stapel.id)
	_geist.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_geist.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_geist.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_geist.size = Vector2(FACH, FACH) * 1.15
	_geist.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_geist.z_index = 50
	add_child(_geist)
	_geist_nach(get_global_mouse_position())

func _geist_nach(ort: Vector2) -> void:
	if _geist != null:
		# Etwas ueber dem Finger, damit man das Bild sieht.
		_geist.global_position = ort - _geist.size * Vector2(0.5, 0.85)

func _process(_delta: float) -> void:
	if _zieh != null:
		_roll.scroll_vertical = _roll_fest   # beim Ziehen rollt die Liste nicht mit

func _input(e: InputEvent) -> void:
	if _zieh == null:
		return
	if e is InputEventMouseMotion:
		_geist_nach((e as InputEventMouseMotion).global_position)
	elif e is InputEventScreenDrag:
		_geist_nach((e as InputEventScreenDrag).position)
		get_viewport().set_input_as_handled()
	elif e is InputEventMouseButton and not (e as InputEventMouseButton).pressed:
		_lasse_los((e as InputEventMouseButton).global_position)
	elif e is InputEventScreenTouch and not (e as InputEventScreenTouch).pressed:
		_lasse_los((e as InputEventScreenTouch).position)

## Das sichtbare Fach unter dem Finger; null, wenn dort keines liegt.
func fach_bei(ort: Vector2) -> Fach:
	for k in find_children("*", "Fach", true, false):
		var f := k as Fach
		if f.zone != "" and f.is_visible_in_tree() and f.get_global_rect().has_point(ort) and _roll.get_global_rect().has_point(ort):
			return f
	return null

func _lasse_los(ort: Vector2) -> void:
	var f := _zieh
	_zieh = null
	if _geist != null:
		_geist.queue_free()
		_geist = null
	var ziel := fach_bei(ort)
	var von_zone := f.zone
	var von_platz: Variant = f.platz
	# Erst nach dem Loslassen wieder Tipps melden, sonst zaehlt das Loslassen als Tipp.
	get_tree().create_timer(0.05).timeout.connect(func() -> void:
		if is_instance_valid(f):
			f.set_block_signals(false))
	f.modulate.a = 1.0
	lasse_fallen(von_zone, von_platz, ziel.zone if ziel != null else "", ziel.platz if ziel != null else -1)

## Die Regeln des Ziehens: was passiert, wenn etwas aus einem Fach auf ein anderes faellt.
func lasse_fallen(von: String, von_platz: Variant, nach: String, nach_platz: Variant) -> void:
	var inv := c().inventar
	var text := ""
	match von:
		"inv":
			var i := int(von_platz)
			if i < 0 or i >= inv.stapel.size():
				return
			var s := inv.stapel[i]
			match nach:
				"inv":
					LagerAktionen.verschiebe(inv.stapel, i, int(nach_platz))
				"lager":
					text = "" if LagerAktionen.ins_lager(c(), i) else "Das Lager ist voll."
				"beute":
					if r() != null:
						EreignisRegeln.lege_ab(r(), c(), i)
				"schnell":
					text = "" if c().schnell_setze(int(nach_platz), s.id) else "Das passt nicht in ein Schnellfach."
				"aus":
					if Inventar.platz_fuer(s.data()) == "":
						text = "Das lässt sich nicht anlegen."
					elif not inv.anlegen(i):
						text = "Das geht gerade nicht – zu wenig Platz."
				_:
					return
		"lager":
			var i := int(von_platz)
			if i < 0 or i >= c().lager.size():
				return
			match nach:
				"lager":
					LagerAktionen.verschiebe(c().lager, i, int(nach_platz))
				"inv", "aus":
					_aus_lager(i)
					return
				"schnell":
					text = "Lege es erst in den Rucksack."
				_:
					return
		"beute":
			if nach != "inv" and nach != "aus":
				return
			_nimm(int(von_platz))
			return
		"aus":
			if nach == "inv":
				text = "" if inv.ablegen(str(von_platz)) else "Kein Platz im Rucksack."
			elif nach == "lager":
				text = "" if LagerAktionen.ausruestung_ins_lager(c(), str(von_platz)) else "Das geht gerade nicht."
			else:
				return
		"schnell":
			if nach == "schnell":
				c().schnell_tausche(int(von_platz), int(nach_platz))
			else:
				c().schnell[int(von_platz)] = ""   # aus der Leiste gezogen: Fach wird frei
		_:
			return
	_fertig(text)

func _aktionen_lager(i: int) -> void:
	var s := c().lager[i]
	var d := s.data()
	UI.schliesse(self, "Aktionen")
	var v := UI.ueberlagerung(self, "Aktionen")
	var kopf := UI.label(zeile_text(s))
	kopf.name = "detail"
	v.add_child(kopf)
	_daten_zeile(v, s)
	var wirk := wirkung_text(d)
	if wirk != "":
		var wl := UI.label(wirk, UI.SCHRIFT_KLEIN, UI.GELB)
		wl.name = "wirkung"
		v.add_child(wl)
	if _verbrauchbar(s):
		_knopf(v, "Benutzen", "akt_benutzen", func() -> void:
			var name := LagerAktionen.benutze(c(), i, Rng.new(randi()))
			_fertig("Benutzt: %s." % name if name != "" else "Das würde gerade nichts bringen."))
	_knopf(v, "In den Rucksack", "akt_holen", func() -> void:
		UI.schliesse(self, "Aktionen")
		_aus_lager(i))
	_knopf(v, "Wegwerfen", "akt_wegwerfen", func() -> void:
		UI.schliesse(self, "Aktionen")
		UI.frage(self, "%s wirklich wegwerfen? Das ist endgültig." % Texte.stapel_name(s), "Wegwerfen", "Behalten", func() -> void:
			c().lager.erase(s)
			_fertig("")))
	_knopf(v, "Zurück", "akt_zurueck", func() -> void: UI.schliesse(self, "Aktionen"))

func _aus_lager(i: int) -> void:
	var s := c().lager[i]
	var menge := s.n
	var n := LagerAktionen.ins_inventar(c(), i)
	if n == 0:
		_fertig("Kein Platz im Rucksack.")
	elif n < menge:
		_fertig("Nur %d von %d aufgenommen." % [n, menge])
	else:
		_fertig("")

func _knopf(v: VBoxContainer, text: String, name: String, bei: Callable) -> void:
	var b := UI.knopf(text, name)
	b.pressed.connect(bei)
	v.add_child(b)

func _aktionen_stapel(i: int) -> void:
	var s := c().inventar.stapel[i]
	var d := s.data()
	var kat := str(d.get("kat", ""))
	UI.schliesse(self, "Aktionen")
	var v := UI.ueberlagerung(self, "Aktionen")
	var kopf := UI.label(zeile_text(s))
	kopf.name = "detail"
	v.add_child(kopf)
	_daten_zeile(v, s)
	var beschr := str(d.get("beschreibung", ""))
	if beschr != "":
		v.add_child(UI.label(beschr, UI.SCHRIFT_KLEIN, UI.TEXT_MATT))
	var wirk := wirkung_text(d)
	if wirk != "":
		var wl := UI.label(wirk, UI.SCHRIFT_KLEIN, UI.GELB)
		wl.name = "wirkung"
		v.add_child(wl)
	var im_ereignis := r() != null and not r().offen.is_empty() and str(r().offen.get("typ", "")) != "beute"
	if ["essen", "trinken", "med"].has(kat):
		_knopf(v, "Benutzen", "akt_benutzen", func() -> void:
			var rng: Rng = r().rng if r() != null else Rng.new(randi())
			var name := c().benutze(i, rng)
			if name != "" and r() != null:
				r().schreibe("Du benutzt: %s." % name)
			_fertig("" if name != "" else "Das würde gerade nichts bringen."))
	if Charakter.schnell_tauglich(s.id) and modus != "kampf":
		if c().schnell_hat(s.id):
			_knopf(v, "Vom Schnellfach nehmen", "akt_schnell", func() -> void:
				c().schnell_nimm(s.id)
				_fertig(""))
		else:
			_knopf(v, "Auf Schnellfach legen", "akt_schnell", func() -> void:
				_fertig("" if c().schnell_lege(s.id) else "Alle Schnellfächer sind belegt."))
	if Inventar.platz_fuer(d) != "":
		_knopf(v, "Anlegen", "akt_anlegen", func() -> void:
			_fertig("" if c().inventar.anlegen(i) else "Das geht gerade nicht – zu wenig Platz."))
	if kat == "dokument":
		_knopf(v, "Lesen", "akt_lesen", func() -> void:
			UI.schliesse(self, "Aktionen")
			UI.hinweis(self, str(d.get("text", ""))))
	if modus == "lager":
		_knopf(v, "Ins Lager", "akt_lager", func() -> void:
			_fertig("" if LagerAktionen.ins_lager(c(), i) else "Das Lager ist voll."))
		_knopf(v, "Wegwerfen", "akt_wegwerfen", func() -> void:
			UI.schliesse(self, "Aktionen")
			UI.frage(self, "%s wirklich wegwerfen? Das ist endgültig." % Texte.stapel_name(s), "Wegwerfen", "Behalten", func() -> void:
				c().inventar.stapel.erase(s)
				_fertig("")))
	elif r() != null and not im_ereignis:
		_knopf(v, "In die Beute legen" if modus == "beute" else "Ablegen", "akt_ablegen", func() -> void:
			EreignisRegeln.lege_ab(r(), c(), i)
			_fertig(""))
	_knopf(v, "Zurück", "akt_zurueck", func() -> void: UI.schliesse(self, "Aktionen"))

func _aktionen_ausruestung(platz: String) -> void:
	var s: ItemStack = c().inventar.get(platz)
	if s == null:
		return
	UI.schliesse(self, "Aktionen")
	var v := UI.ueberlagerung(self, "Aktionen")
	var kopf := UI.label(zeile_text(s))
	kopf.name = "detail"
	v.add_child(kopf)
	_daten_zeile(v, s)
	if platz == "waffe":
		_knopf(v, "Nachladen", "akt_nachladen", func() -> void:
			_fertig("" if Kampf.lade(c()) else "Nichts zum Nachladen."))
	_knopf(v, "Abnehmen", "akt_abnehmen", func() -> void:
		_fertig("" if c().inventar.ablegen(platz) else "Kein Platz im Rucksack."))
	if modus == "lager":
		_knopf(v, "Ins Lager", "akt_lager", func() -> void:
			_fertig("" if LagerAktionen.ausruestung_ins_lager(c(), platz) else "Das geht gerade nicht."))
	_knopf(v, "Zurück", "akt_zurueck", func() -> void: UI.schliesse(self, "Aktionen"))
