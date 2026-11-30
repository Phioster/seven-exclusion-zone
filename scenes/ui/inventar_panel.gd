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
	var m := MarginContainer.new()
	for seite in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + seite, UI.RAND)
	add_child(UI.fuelle(m))
	var v := UI.spalte(10)
	m.add_child(v)
	_titel = UI.label("", UI.SCHRIFT_TITEL)
	v.add_child(_titel)
	_kopf = UI.label("", UI.SCHRIFT_KLEIN, UI.TEXT_MATT)
	_kopf.name = "kopf"
	v.add_child(_kopf)
	_liste = UI.spalte(8)
	v.add_child(UI.rollen(_liste))
	_meldung = UI.label("", UI.SCHRIFT_KLEIN, UI.GELB)
	_meldung.name = "meldung"
	v.add_child(_meldung)
	var z := UI.zeile()
	if modus == "beute":
		var alles := UI.faerbe(UI.knopf("Alles nehmen", "alles_nehmen"), UI.GRUEN)
		alles.pressed.connect(_alles_nehmen)
		z.add_child(alles)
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
	for m in s.mods.values():
		extra.append(str(Daten.item(str(m)).get("name", m)))
	return "%s\n%s" % [t, " · ".join(extra)]

func _abschnitt(text: String) -> void:
	_liste.add_child(UI.label(text, UI.SCHRIFT_KLEIN, UI.TEXT_MATT))

func _reihe(text: String, name: String, bei: Callable, aktiv := true) -> void:
	var b := UI.knopf(text, name, false)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size.y = 84
	b.disabled = not aktiv
	b.pressed.connect(bei)
	_liste.add_child(b)

func melde(text: String) -> void:
	_meldung.text = text

func zeige() -> void:
	UI.leere(_liste)
	var inv := c().inventar
	_titel.text = {"raid": "Rucksack", "beute": "Beute", "lager": "Lager", "kampf": "Was benutzen?"}[modus]
	_kopf.text = "Plätze %d/%d · Gewicht %.1f/%.1f kg%s" % [inv.stapel.size(), inv.plaetze(), inv.gewicht(), inv.tragkraft(),
		" · überladen" if inv.ist_langsam() else ""]
	if modus == "beute" and r() != null and str(r().offen.get("typ", "")) == "beute":
		_titel.text = str(r().offen.get("titel", "Beute"))
		_abschnitt(str(r().offen.get("text", "")))
		var beute: Array = r().offen.beute
		for i in beute.size():
			_reihe(zeile_text(ItemStack.from_dict(beute[i])), "beute_%d" % i, _nimm.bind(i))
		if beute.is_empty():
			_abschnitt("(leer)")
	if modus == "lager":
		_abschnitt("Lager %d/%d – antippen holt es in den Rucksack" % [c().lager.size(), Charakter.LAGER_PLAETZE])
		for i in c().lager.size():
			_reihe(zeile_text(c().lager[i]), "lager_%d" % i, _aus_lager.bind(i))
	if modus != "kampf":
		_abschnitt("Angelegt")
		for platz in Inventar.AUSRUESTUNG:
			var s: ItemStack = inv.get(platz)
			var text := "%s: %s" % [PLATZ_NAMEN[platz], zeile_text(s) if s != null else "–"]
			_reihe(text, "aus_%s" % platz, _aktionen_ausruestung.bind(platz), s != null)
	_abschnitt("Im Rucksack")
	for i in inv.stapel.size():
		var s := inv.stapel[i]
		if modus == "kampf":
			if ["essen", "trinken", "med"].has(s.data().get("kat", "")):
				_reihe(zeile_text(s), "inv_%d" % i, func() -> void: kampf_item.emit(i))
		else:
			_reihe(zeile_text(s), "inv_%d" % i, _aktionen_stapel.bind(i))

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
	if ["essen", "trinken", "med"].has(kat):
		_knopf(v, "Benutzen", "akt_benutzen", func() -> void:
			var rng: Rng = r().rng if r() != null else Rng.new(c().minuten)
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
	elif r() != null:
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
