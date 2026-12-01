extends Control
## Perks ansehen und mit Perkpunkten freischalten. Nur in der Basis erreichbar.

## Kantenlaenge der Medaille in der Liste (32 Bildpixel mal 2); im Detailfenster doppelt so gross.
const MEDAILLE := 64

var main: Node
var _punkte: Label
var _liste: VBoxContainer
var _roll: ScrollContainer

func c() -> Charakter:
	return main.charakter

func _ready() -> void:
	var v := UI.grund(self)
	v.add_child(UI.label("Perks", UI.SCHRIFT_TITEL))
	_punkte = UI.label("", UI.SCHRIFT, UI.GELB)
	_punkte.name = "punkte"
	v.add_child(_punkte)
	_liste = UI.spalte(8)
	_roll = UI.rollen(_liste)
	_roll.name = "perk_rollen"
	v.add_child(_roll)
	var zu := UI.knopf("Zurück", "zurueck")
	zu.pressed.connect(func() -> void: main.zeige("basis"))
	v.add_child(zu)
	zeige()

## Zeile unter dem Namen: was die naechste Stufe bringt oder warum es nicht weitergeht.
static func zeilen_text(ch: Charakter, p: Dictionary) -> String:
	var stufe := ch.perk_stufe(str(p.id))
	var ab := str(p.get("ab", ""))
	if ab != "":
		return "%s\n%s" % [p.name, Boni.AB_TEXT.get(ab, "kommt später")]
	if stufe >= 2:
		return "%s  ·  2/2\n%s" % [p.name, p.text[1]]
	return "%s  ·  %d/2\nNächste Stufe: %s" % [p.name, stufe, p.text[stufe]]

func zeige() -> void:
	var pos := _roll.scroll_vertical
	UI.leere(_liste)
	_roll.set_deferred("scroll_vertical", pos)
	var frei := c().perk_punkte()
	_punkte.text = "Freie Perkpunkte: %d" % frei
	for kat in Boni.KATEGORIEN:
		_liste.add_child(UI.label(str(Boni.KATEGORIE_NAMEN[kat]), UI.SCHRIFT_KLEIN, UI.TEXT_MATT))
		for p in Boni.alle_perks():
			if str(p.kat) != kat:
				continue
			var id := str(p.id)
			var b := UI.knopf(zeilen_text(c(), p), "perk_%s" % id, false)
			b.mouse_filter = Control.MOUSE_FILTER_PASS
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.custom_minimum_size.y = 92
			b.icon = Bilder.hole("perk", id)
			b.expand_icon = true
			b.add_theme_constant_override("icon_max_width", MEDAILLE)
			b.add_theme_constant_override("h_separation", 14)
			var grund := c().kann_kaufen(id)
			if grund == "Kommt später":
				b.disabled = true
			elif c().perk_stufe(id) >= 2:
				UI.faerbe(b, UI.GRUEN)
			elif grund == "":
				UI.faerbe(b, UI.BLAU)
			b.pressed.connect(_detail.bind(id))
			_liste.add_child(b)

func _detail(id: String) -> void:
	var p := Boni.perk(id)
	var stufe := c().perk_stufe(id)
	var v := UI.ueberlagerung(self, "PerkDetail")
	var bild := TextureRect.new()
	bild.name = "medaille"
	bild.texture = Bilder.hole("perk", id)
	bild.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bild.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bild.custom_minimum_size = Vector2(MEDAILLE * 2, MEDAILLE * 2)
	bild.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(bild)
	var kopf := UI.label(str(p.name), UI.SCHRIFT_TITEL)
	kopf.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(kopf)
	for i in 2:
		var zustand := "freigeschaltet" if stufe > i else ("1 Perkpunkt" if stufe == i else "1 Perkpunkt, braucht Stufe 1")
		var l := UI.label("Stufe %d (%s)\n%s" % [i + 1, zustand, p.text[i]], UI.SCHRIFT_KLEIN, UI.GRUEN.lightened(0.3) if stufe > i else UI.TEXT)
		l.name = "stufe_%d" % (i + 1)
		v.add_child(l)
	var grund := c().kann_kaufen(id)
	if grund == "":
		var kauf := UI.faerbe(UI.knopf("Stufe %d freischalten (1 Perkpunkt)" % (stufe + 1), "freischalten"), UI.GRUEN)
		kauf.pressed.connect(func() -> void:
			c().kaufe_perk(id)
			main.speichern()
			UI.schliesse(self, "PerkDetail")
			zeige())
		v.add_child(kauf)
	else:
		var g := UI.label(grund + ".", UI.SCHRIFT_KLEIN, UI.GELB)
		g.name = "grund"
		v.add_child(g)
	var zu := UI.knopf("Zurück", "perk_zu")
	zu.pressed.connect(func() -> void: UI.schliesse(self, "PerkDetail"))
	v.add_child(zu)
