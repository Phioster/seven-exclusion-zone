extends Control
## Startbildschirm: drei Speicherplaetze.

var main: Node

func _ready() -> void:
	baue()

func baue() -> void:
	UI.leere(self)
	var buehne := Buehne.new()
	var v := UI.grund_mit_kopf(self, buehne)
	buehne.zeige(BuehneZustand.titel(), true)
	var titel := UI.label("SEVEN", 114, UI.TEXT)
	titel.name = "logo"
	titel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(titel)
	var unter := UI.label("EXCLUSION ZONE", UI.SCHRIFT, UI.ROT)
	unter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(unter)
	var luft := Control.new()
	luft.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(luft)
	v.add_child(UI.label("Wähle einen Charakter", UI.SCHRIFT_KLEIN, UI.TEXT_MATT))
	var liste: Array = main.sm().slots()
	for i in liste.size():
		var s: Dictionary = liste[i]
		var z := UI.zeile()
		var b := UI.knopf(_text(i, s), "slot_%d" % i)
		b.custom_minimum_size.y = 130
		if s.status == "ok":
			var fig := str(s.get("paket", ""))
			b.icon = Bilder.hole("figur", fig if Bilder.hat("figur", fig) else "standard")
			b.expand_icon = true
			b.add_theme_constant_override("icon_max_width", 72)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(_waehle.bind(i, str(s.status)))
		z.add_child(b)
		if s.status == "ok":
			var l := UI.knopf("Löschen", "loeschen_%d" % i)
			l.custom_minimum_size = Vector2(170, 130)
			l.size_flags_horizontal = Control.SIZE_SHRINK_END
			l.pressed.connect(_loesche.bind(i, str(s.name)))
			z.add_child(l)
		v.add_child(z)

func _text(i: int, s: Dictionary) -> String:
	match str(s.status):
		"ok":
			var zeile2 := "Level %d · %s" % [int(s.level), "Harter Modus" if s.hart else "Normal"]
			if s.im_raid:
				zeile2 += " · im Raid"
			return "%s\n%s" % [s.name, zeile2]
		"beschaedigt":
			return "Platz %d\nSpielstand beschädigt" % (i + 1)
		"neuer":
			return "Platz %d\nAus einer neueren Version" % (i + 1)
	return "Platz %d\nNeuer Charakter" % (i + 1)

func _waehle(i: int, status: String) -> void:
	match status:
		"ok":
			main.lade_slot(i)
		"neuer":
			UI.hinweis(self, "Dieser Spielstand stammt aus einer neueren Version des Spiels. Bitte aktualisiere die App, dann kannst du weiterspielen. Der Spielstand bleibt unangetastet.")
		"beschaedigt":
			UI.frage(self, "Dieser Spielstand lässt sich nicht lesen. Die Datei wird aufgehoben, aber der Platz wird frei. Fortfahren?",
				"Platz freigeben", "Abbrechen", func() -> void:
					main.sm().bestaetige_beschaedigt(i)
					baue())
		_:
			main.zeige("erstellen", {"slot": i})

func _loesche(i: int, name: String) -> void:
	UI.frage(self, "„%s“ wirklich löschen? Das lässt sich nicht rückgängig machen." % name, "Löschen", "Abbrechen", func() -> void:
		main.sm().loesche(i)
		baue())
