extends Control
## Neuen Charakter anlegen: Name, Startpaket, Modus.

var main: Node
var paket := "streuner"
var _detail: Label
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

	_detail = UI.label("", UI.SCHRIFT_KLEIN)
	_detail.name = "detail"
	var roll := UI.rollen(UI.flaeche(_detail))
	v.add_child(roll)

	v.add_child(UI.label("Wer warst du vorher?", UI.SCHRIFT_KLEIN, UI.TEXT_MATT))
	var gitter := GridContainer.new()
	gitter.columns = 2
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
	v.add_child(UI.label("Hart: Beim Tod ist das ganze Inventar weg, nur das Lager bleibt. Dafür 25 % mehr Erfahrung und bessere Beute. Gilt für diesen Charakter dauerhaft.",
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
	_detail.text = beschreibung(id)

static func beschreibung(id: String) -> String:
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
	var t := "%s\n\n%s\n\nAusrüstung: %s\n\n+ %s\n− %s" % [p.name, p.geschichte, ", ".join(sachen), p.vorteil_text, p.nachteil_text]
	if not (p.get("spaeter", []) as Array).is_empty():
		t += "\n\nHinweis: Ein Teil des Vorteils wirkt erst ab einer späteren Version (Händler, Basteln, Artefakte)."
	return t

func _anlegen() -> void:
	main.neuer_charakter(int(main.daten.get("slot", 0)), _name_feld.text, paket, _hart.button_pressed)
