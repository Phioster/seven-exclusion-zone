extends Control
## Neuen Charakter anlegen: Name, Startpaket, Modus.

var main: Node
var paket := "streuner"
var _detail: VBoxContainer
var _figur: TextureRect
var _tasche: Raster
var _name_feld: LineEdit
var _hart: CheckButton
var _paket_knoepfe := {}

static func figur_bild(id: String) -> Texture2D:
	return Bilder.hole("figur", id if Bilder.hat("figur", id) else "standard")

func _ready() -> void:
	var v := UI.grund(self)
	_name_feld = LineEdit.new()
	_name_feld.name = "name_feld"
	_name_feld.placeholder_text = "Name deines neuen Charakters"
	_name_feld.max_length = Charakter.MAX_NAME
	_name_feld.custom_minimum_size.y = 72
	v.add_child(_name_feld)

	# Oben die Figur mit Beschreibung, darunter die Tasche mit allem, was das Paket mitbringt.
	var karte := UI.spalte(10)
	var oben := UI.zeile(12)
	_figur = TextureRect.new()
	_figur.name = "figur"
	_figur.stretch_mode = TextureRect.STRETCH_SCALE
	_figur.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_figur.custom_minimum_size = Vector2(192, 256)
	_figur.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_figur.mouse_filter = Control.MOUSE_FILTER_IGNORE
	oben.add_child(_figur)
	_detail = UI.spalte(8)
	_detail.name = "detail"
	oben.add_child(_detail)
	karte.add_child(oben)
	_tasche = Raster.new(7, 84, "tasche_fach")
	_tasche.name = "tasche"
	karte.add_child(_tasche)
	var roll := UI.rollen(UI.flaeche(karte))
	roll.name = "detail_rollen"
	v.add_child(roll)

	var gitter := GridContainer.new()
	gitter.columns = 4
	gitter.add_theme_constant_override("h_separation", 8)
	gitter.add_theme_constant_override("v_separation", UI.ABSTAND)
	for p in Daten.tabelle("pakete"):
		var b := UI.knopf(str(p.name), "paket_%s" % p.id)
		b.toggle_mode = true
		b.icon = figur_bild(str(p.id))
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 24)
		b.add_theme_constant_override("h_separation", 4)
		b.add_theme_font_size_override("font_size", UI.SCHRIFT_WINZIG)
		b.autowrap_mode = TextServer.AUTOWRAP_OFF
		b.clip_text = true
		b.pressed.connect(_waehle.bind(str(p.id)))
		gitter.add_child(b)
		_paket_knoepfe[p.id] = b
	v.add_child(gitter)

	_hart = CheckButton.new()
	_hart.name = "hart"
	_hart.text = "Harter Modus"
	_hart.custom_minimum_size.y = UI.KNOPF_KLEIN
	_hart.focus_mode = Control.FOCUS_NONE
	v.add_child(_hart)
	v.add_child(UI.label("Hart: Beim Tod ist alles weg bis auf das Lager. Dafür 25 % mehr Erfahrung und bessere Beute. Gilt dauerhaft.",
		20, UI.TEXT_MATT))

	var z := UI.zeile()
	var zurueck := UI.knopf("Zurück", "zurueck")
	zurueck.pressed.connect(func() -> void: main.zeige("auswahl"))
	z.add_child(zurueck)
	var anlegen := UI.faerbe(UI.knopf("Anlegen", "anlegen"), UI.GRUEN)
	anlegen.pressed.connect(_anlegen)
	z.add_child(anlegen)
	v.add_child(z)
	_waehle(paket)

## Alles, was ein Paket mitbringt, als Stapel: Angelegtes, Aufsaetze, Gegenstaende.
static func tasche(id: String) -> Array:
	var p := Charakter.paket_daten(id)
	var out := []
	var aus: Dictionary = p.get("ausruestung", {})
	for platz in ["waffe", "nahkampf", "weste", "helm", "rucksack"]:
		if aus.has(platz):
			out.append(ItemStack.make(str(aus[platz]), 1, true))
	for m in p.get("mods", {}).values():
		out.append(ItemStack.make(str(m), 1, true))
	for e in p.get("items", []):
		out.append(ItemStack.make(str(e[0]), int(e[1]), true))
	return out

func _waehle(id: String) -> void:
	paket = id
	for k in _paket_knoepfe:
		(_paket_knoepfe[k] as Button).button_pressed = (k == id)
	_figur.texture = figur_bild(id)
	UI.leere(_detail)
	for teil in teile(id):
		if str(teil[0]).begins_with("Ausrüstung: "):
			continue   # steht als Bilder in der Tasche
		_detail.add_child(UI.label(str(teil[0]), int(teil[1]), teil[2]))
	var sachen := tasche(id)
	_tasche.zeige(sachen, sachen.size())

func detail_text() -> String:
	var t := []
	for teil in teile(paket):
		t.append(str(teil[0]))
	return "\n".join(t)

## Die Beschreibung eines Pakets als Absaetze: [Text, Schriftgroesse, Farbe].
## Der Name steht nicht dabei, er steht auf dem gewaehlten Knopf direkt darunter.
static func teile(id: String) -> Array:
	var p := Charakter.paket_daten(id)
	var sachen := []
	var aus: Dictionary = p.get("ausruestung", {})
	for platz in ["waffe", "nahkampf", "weste", "helm", "rucksack"]:
		if aus.has(platz):
			sachen.append(str(Daten.item(str(aus[platz])).name))
	for m in p.get("mods", {}).values():
		sachen.append(str(Daten.item(str(m)).name))
	for e in p.get("items", []):
		var n := int(e[1])
		var name := str(Daten.item(str(e[0])).name)
		sachen.append("%d× %s" % [n, name] if n > 1 else name)
	var t := [
		[str(p.geschichte), 20, UI.TEXT],
		["Ausrüstung: " + ", ".join(sachen), 22, UI.TEXT_MATT],
		["+ " + str(p.vorteil_text), 22, UI.GRUEN.lightened(0.25)],
		["− " + str(p.nachteil_text), 22, UI.ROT.lightened(0.25)],
	]
	if not (p.get("spaeter", []) as Array).is_empty():
		t.append(["Ein Teil des Vorteils wirkt erst ab einer späteren Version.", 20, UI.TEXT_MATT])
	return t

func _anlegen() -> void:
	main.neuer_charakter(int(main.daten.get("slot", 0)), _name_feld.text, paket, _hart.button_pressed)
