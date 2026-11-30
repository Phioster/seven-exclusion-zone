extends Control
## Neuen Charakter anlegen: Name, Startpaket, Modus.

var main: Node
var paket := "streuner"
var _detail: VBoxContainer
var _name_feld: LineEdit
var _hart: CheckButton
var _paket_knoepfe := {}

func _ready() -> void:
	var v := UI.grund(self)
	v.add_child(UI.label("Neuer Charakter", UI.SCHRIFT_TITEL))
	_name_feld = LineEdit.new()
	_name_feld.name = "name_feld"
	_name_feld.placeholder_text = "Name"
	_name_feld.max_length = Charakter.MAX_NAME
	_name_feld.custom_minimum_size.y = 80
	v.add_child(_name_feld)

	_detail = UI.spalte(10)
	_detail.name = "detail"
	var roll := UI.rollen(UI.flaeche(_detail))
	roll.name = "detail_rollen"
	v.add_child(roll)

	v.add_child(UI.label("Wer warst du vorher?", UI.SCHRIFT_KLEIN, UI.TEXT_MATT))
	var gitter := GridContainer.new()
	gitter.columns = 3
	gitter.add_theme_constant_override("h_separation", UI.ABSTAND)
	gitter.add_theme_constant_override("v_separation", UI.ABSTAND)
	for p in Daten.tabelle("pakete"):
		var b := UI.knopf(str(p.name), "paket_%s" % p.id)
		b.toggle_mode = true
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

func _waehle(id: String) -> void:
	paket = id
	for k in _paket_knoepfe:
		(_paket_knoepfe[k] as Button).button_pressed = (k == id)
	UI.leere(_detail)
	for teil in teile(id):
		_detail.add_child(UI.label(str(teil[0]), int(teil[1]), teil[2]))

func detail_text() -> String:
	var t := []
	for l in _detail.get_children():
		t.append((l as Label).text)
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
		[str(p.geschichte), UI.SCHRIFT_KLEIN, UI.TEXT],
		["Ausrüstung: " + ", ".join(sachen), 22, UI.TEXT_MATT],
		["+ " + str(p.vorteil_text), UI.SCHRIFT_KLEIN, UI.GRUEN.lightened(0.25)],
		["− " + str(p.nachteil_text), UI.SCHRIFT_KLEIN, UI.ROT.lightened(0.25)],
	]
	if not (p.get("spaeter", []) as Array).is_empty():
		t.append(["Ein Teil des Vorteils wirkt erst ab einer späteren Version.", 20, UI.TEXT_MATT])
	return t

func _anlegen() -> void:
	main.neuer_charakter(int(main.daten.get("slot", 0)), _name_feld.text, paket, _hart.button_pressed)
