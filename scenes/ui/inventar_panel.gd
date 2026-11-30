class_name InventarPanel
extends Control
## Rucksack, Beute und Lager in einem Fenster. modus: "raid" | "beute" | "lager" | "kampf".

signal geaendert
signal geschlossen
signal kampf_item(index: int)

const PLATZ_NAMEN := {"waffe": "Waffe", "nahkampf": "Nahkampf", "helm": "Kopf", "weste": "Körper", "rucksack": "Rucksack"}

var main: Node
var modus := "raid"
var _liste: VBoxContainer
var _kopf: Label
var _meldung: Label
var _titel: Label
var _roll: ScrollContainer
var _alles: Button

const WERT_NAMEN := {"leben": "Leben", "hunger": "Hunger", "durst": "Durst", "energie": "Energie", "waerme": "Wärme", "strahlung": "Strahlung"}

func _init(m: Node = null, modus_name := "raid") -> void:
	main = m
	modus = modus_name
	name = "Inventar"

func _ready() -> void:
	UI.fuelle(self)
	var bg := ColorRect.new()
	bg.color = UI.HINTERGRUND
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(UI.fuelle(bg))
	var m := UI.rand_behaelter(self)
	add_child(UI.fuelle(m))
	var v := UI.spalte(10)
	m.add_child(v)
	_titel = UI.label("", UI.SCHRIFT_TITEL)
	v.add_child(_titel)
	_kopf = UI.label("", UI.SCHRIFT_KLEIN, UI.TEXT_MATT)
	_kopf.name = "kopf"
	v.add_child(_kopf)
	_liste = UI.spalte(8)
	_roll = UI.rollen(_liste)
	_roll.name = "liste_rollen"
	v.add_child(_roll)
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

func _abschnitt(text: String, name := "", farbe := UI.TEXT_MATT) -> void:
	var l := UI.label(text, UI.SCHRIFT_KLEIN, farbe)
	if name != "":
		l.name = name
	_liste.add_child(l)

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
	if float(w.get("risiko_krank", 0.0)) > 0.0:
		teile.append("⚠ %d %% Krankheitsrisiko" % int(float(w.risiko_krank) * 100))
	return " · ".join(teile)

func _reihe(text: String, name: String, bei: Callable, aktiv := true, farbe := Color(0, 0, 0, 0)) -> void:
	var b := UI.knopf(text, name, false)
	if farbe.a > 0.0:
		UI.faerbe(b, farbe)
	b.mouse_filter = Control.MOUSE_FILTER_PASS   # Wischen rollt die Liste
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size.y = 84
	b.disabled = not aktiv
	b.pressed.connect(bei)
	_liste.add_child(b)

func melde(text: String) -> void:
	_meldung.text = text

func zeige() -> void:
	var pos := _roll.scroll_vertical
	UI.leere(_liste)
	_roll.set_deferred("scroll_vertical", pos)
	var inv := c().inventar
	_titel.text = {"raid": "Rucksack", "beute": "Beute", "lager": "Lager", "kampf": "Was benutzen?"}[modus]
	_kopf.text = ""
	_kopf.visible = modus == "beute"
	var ist_beute := modus == "beute" and r() != null and str(r().offen.get("typ", "")) == "beute"
	if ist_beute:
		_titel.text = str(r().offen.get("titel", "Beute"))
		_kopf.text = str(r().offen.get("text", ""))
		var beute: Array = r().offen.beute
		_abschnitt("Gefunden – antippen zum mitnehmen", "kopf_gefunden", UI.GRUEN.lightened(0.3))
		for i in beute.size():
			_reihe("＋ " + zeile_text(ItemStack.from_dict(beute[i])), "beute_%d" % i, _nimm.bind(i), true, UI.GRUEN)
		if beute.is_empty():
			_abschnitt("Hier liegt nichts mehr.")
		if _alles != null:
			_alles.disabled = beute.is_empty()
		_liste.add_child(HSeparator.new())
	if modus == "lager":
		_abschnitt("Im Lager %d/%d – antippen holt es in den Rucksack" % [c().lager.size(), Charakter.LAGER_PLAETZE], "kopf_lager", UI.BLAU.lightened(0.3))
		for i in c().lager.size():
			_reihe("＋ " + zeile_text(c().lager[i]), "lager_%d" % i, _aus_lager.bind(i), true, UI.BLAU)
		if c().lager.is_empty():
			_abschnitt("Das Lager ist leer.")
		_liste.add_child(HSeparator.new())
	# Im Beute-Fenster steht der Rucksack direkt unter dem Gefundenen, das Angelegte ganz unten.
	if modus != "kampf" and not ist_beute:
		_zeige_angelegt()
	var platz := "Plätze %d/%d · %.1f/%.1f kg%s" % [inv.stapel.size(), inv.plaetze(), inv.gewicht(), inv.tragkraft(),
		" · überladen" if inv.ist_langsam() else ""]
	if modus == "kampf":
		_abschnitt("Dein Rucksack", "kopf_meins")
	else:
		_abschnitt("Dein Rucksack (%s) – antippen für Aktionen" % platz, "kopf_meins")
	for i in inv.stapel.size():
		var s := inv.stapel[i]
		if modus == "kampf":
			if ["essen", "trinken", "med"].has(s.data().get("kat", "")):
				_reihe(zeile_text(s), "inv_%d" % i, func() -> void: kampf_item.emit(i))
		else:
			_reihe(zeile_text(s), "inv_%d" % i, _aktionen_stapel.bind(i))
	if inv.stapel.is_empty():
		_abschnitt("(leer)")
	if ist_beute:
		_zeige_angelegt()

func _zeige_angelegt() -> void:
	var inv := c().inventar
	_abschnitt("Angelegt", "kopf_angelegt")
	for platz in Inventar.AUSRUESTUNG:
		var s: ItemStack = inv.get(platz)
		var text := "%s: %s" % [PLATZ_NAMEN[platz], zeile_text(s) if s != null else "–"]
		_reihe(text, "aus_%s" % platz, _aktionen_ausruestung.bind(platz), s != null)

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
	v.add_child(UI.label(zeile_text(s)))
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
	v.add_child(UI.label(zeile_text(s)))
	if platz == "waffe":
		_knopf(v, "Nachladen", "akt_nachladen", func() -> void:
			_fertig("" if Kampf.lade(c()) else "Nichts zum Nachladen."))
	_knopf(v, "Abnehmen", "akt_abnehmen", func() -> void:
		_fertig("" if c().inventar.ablegen(platz) else "Kein Platz im Rucksack."))
	if modus == "lager":
		_knopf(v, "Ins Lager", "akt_lager", func() -> void:
			_fertig("" if LagerAktionen.ausruestung_ins_lager(c(), platz) else "Das geht gerade nicht."))
	_knopf(v, "Zurück", "akt_zurueck", func() -> void: UI.schliesse(self, "Aktionen"))
