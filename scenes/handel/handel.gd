extends Control
## Ein Haendler in der Basis: oben sein Angebot, unten der eigene Rucksack zum Verkaufen.

var main: Node
var haendler_id := "kraemer"
var _geld: Label
var _meldung: Label
var _liste: VBoxContainer
var _roll: ScrollContainer
var _gitter: GridContainer   ## Karten-Raster, in das _reihe gerade einfuegt

const BILD_PIXEL := 3     ## Vergroesserung der Haendlerfigur im Kopf
const KARTE_BILD := 80    ## Breite des Gegenstandsbilds auf einer Karte
## Platz fuer den Text einer Karte: halbe Breite ohne Rahmen, Bild und Abstaende.
const KARTE_TEXT := (720.0 - 2.0 * UI.RAND - 8.0) / 2.0 - 28.0 - KARTE_BILD - 12.0

func c() -> Charakter:
	return main.charakter

func _ready() -> void:
	haendler_id = str(main.daten.get("haendler", "kraemer"))
	var h := Handel.haendler(haendler_id)
	var v := UI.grund(self)
	var kopf := HBoxContainer.new()
	kopf.name = "haendler_kopf"
	v.add_child(kopf)
	if Bilder.hat("haendler", haendler_id):
		var bild := TextureRect.new()
		bild.name = "haendler_bild"
		bild.texture = Bilder.hole("haendler", haendler_id)
		bild.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		bild.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		bild.custom_minimum_size = Vector2(bild.texture.get_size()) * BILD_PIXEL
		bild.mouse_filter = Control.MOUSE_FILTER_IGNORE
		kopf.add_child(bild)
	var worte := UI.spalte(8)
	worte.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	worte.alignment = BoxContainer.ALIGNMENT_END
	kopf.add_child(worte)
	worte.add_child(UI.label(str(h.get("name", "Händler")), UI.SCHRIFT_TITEL))
	worte.add_child(UI.label(str(h.get("text", "")), UI.SCHRIFT_KLEIN, UI.TEXT_MATT))
	_geld = UI.label("", UI.SCHRIFT, UI.GELB)
	_geld.name = "geld"
	worte.add_child(_geld)
	_liste = UI.spalte(8)
	_roll = UI.rollen(_liste)
	_roll.name = "handel_rollen"
	v.add_child(_roll)
	_meldung = UI.label("", UI.SCHRIFT_KLEIN, UI.GELB)
	_meldung.name = "meldung"
	v.add_child(_meldung)
	var zu := UI.knopf("Zurück", "zurueck")
	zu.pressed.connect(func() -> void: main.zeige("basis"))
	v.add_child(zu)
	zeige()

## Beginnt ein zweispaltiges Raster aus Karten (Bild links, Text rechts).
func _raster(name: String) -> void:
	_gitter = GridContainer.new()
	_gitter.name = name
	_gitter.columns = 2
	_gitter.add_theme_constant_override("h_separation", 8)
	_gitter.add_theme_constant_override("v_separation", 8)
	_gitter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_gitter.mouse_filter = Control.MOUSE_FILTER_PASS
	_liste.add_child(_gitter)

func _reihe(text: String, name: String, bei: Callable, aktiv := true, farbe := Color(0, 0, 0, 0), item_id := "") -> void:
	var b := UI.knopf(text, name, false)
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size.y = 112
	b.add_theme_font_size_override("font_size", UI.schrift_fuer(text, KARTE_TEXT, UI.SCHRIFT_KLEIN, UI.SCHRIFT_WINZIG))
	if Bilder.hat("item", item_id):
		b.icon = Bilder.hole("item", item_id)
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", KARTE_BILD)
	b.disabled = not aktiv
	if farbe.a > 0.0 and aktiv:
		UI.faerbe(b, farbe)
	b.pressed.connect(bei)
	_gitter.add_child(b)

func _kopf(text: String, name: String, farbe := UI.TEXT_MATT) -> void:
	var l := UI.label(text, UI.SCHRIFT_KLEIN, farbe)
	l.name = name
	_liste.add_child(l)

func _fertig(text: String) -> void:
	UI.schliesse(self, "Aktionen")
	_meldung.text = text
	main.speichern()
	zeige()

func zeige() -> void:
	var pos := _roll.scroll_vertical
	UI.leere(_liste)
	_roll.set_deferred("scroll_vertical", pos)
	var geld := Handel.geld(c())
	_geld.text = "Bargeld: %d" % geld
	_kopf("Angebot – antippen zum Kaufen", "kopf_angebot", UI.BLAU.lightened(0.3))
	var angebot := Handel.angebot(c(), haendler_id)
	_raster("raster_angebot")
	for i in angebot.size():
		var a: Dictionary = angebot[i]
		var name := str(Daten.item(str(a.id)).get("name", a.id))
		if int(a.pack) > 1:
			name += " ×%d" % int(a.pack)
		var text := "%s\n%d Bargeld · %s" % [name, int(a.preis), "noch %d" % int(a.n) if int(a.n) > 0 else "ausverkauft"]
		var kurz := InventarPanel.daten_kurz(str(a.id))
		if kurz != "":
			text += "\n" + kurz
		_reihe(text, "kauf_%d" % i, _kaufe.bind(str(a.id)), int(a.n) > 0 and geld >= int(a.preis), UI.BLAU, str(a.id))
	_liste.add_child(HSeparator.new())
	var inv := c().inventar
	_kopf("Dein Rucksack (Plätze %d/%d) – antippen zum Verkaufen" % [inv.stapel.size(), inv.plaetze()], "kopf_meins")
	var etwas := false
	_raster("raster_verkauf")
	for i in inv.stapel.size():
		var s := inv.stapel[i]
		var einzel := Handel.verkaufspreis(c(), haendler_id, s, s.n)
		if einzel <= 0:
			continue
		etwas = true
		_reihe("%s\nbringt %d Bargeld%s" % [InventarPanel.zeile_text(s).split("\n")[0], einzel, " · Raidfund" if s.herkunft == "fund" else ""],
			"verkauf_%d" % i, _frage_verkauf.bind(i), true, Color(0, 0, 0, 0), s.id)
	if not etwas:
		_kopf("Du hast nichts dabei, was er nimmt. Sachen aus dem Lager musst du erst in den Rucksack holen.", "kopf_nichts")

func _kaufe(id: String) -> void:
	var grund := Handel.kaufe(c(), haendler_id, id)
	_fertig("Gekauft: %s." % Daten.item(id).get("name", id) if grund == "" else grund + ".")

func _verkaufe(index: int, menge: int) -> void:
	var name := Texte.stapel_name(c().inventar.stapel[index]) if menge > 1 else str(c().inventar.stapel[index].data().get("name", ""))
	var betrag := Handel.verkaufe(c(), haendler_id, index, menge)
	_fertig("Verkauft: %s für %d Bargeld." % [name, betrag] if betrag > 0 else "Das nimmt er nicht.")

## Jeder Verkauf wird bestaetigt: er ist endgueltig, und Raidfunde koennten spaeter gebraucht werden.
func _frage_verkauf(index: int) -> void:
	var s := c().inventar.stapel[index]
	var v := UI.ueberlagerung(self, "Aktionen")
	v.add_child(UI.label(InventarPanel.zeile_text(s)))
	if InventarPanel.daten_text(s) != "":
		v.add_child(UI.label(InventarPanel.daten_text(s), UI.SCHRIFT_KLEIN, UI.GELB))
	if s.herkunft == "fund":
		var w := UI.label("Das ist ein Raidfund. Aufträge können später genau so etwas verlangen.", UI.SCHRIFT_KLEIN, UI.GELB)
		w.name = "warnung"
		v.add_child(w)
	var eins := UI.knopf("1 verkaufen (%d Bargeld)" % Handel.verkaufspreis(c(), haendler_id, s, 1), "verkauf_eins")
	eins.disabled = Handel.verkaufspreis(c(), haendler_id, s, 1) <= 0
	eins.pressed.connect(_verkaufe.bind(index, 1))
	v.add_child(eins)
	if s.n > 1:
		var alle := UI.knopf("Alle %d verkaufen (%d Bargeld)" % [s.n, Handel.verkaufspreis(c(), haendler_id, s, s.n)], "verkauf_alle")
		alle.pressed.connect(_verkaufe.bind(index, s.n))
		v.add_child(alle)
	var zu := UI.knopf("Zurück", "akt_zurueck")
	zu.pressed.connect(func() -> void: UI.schliesse(self, "Aktionen"))
	v.add_child(zu)
