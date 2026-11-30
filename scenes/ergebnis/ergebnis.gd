extends Control
## Nach dem Raid: was du mitgebracht oder verloren hast.

var main: Node

func _ready() -> void:
	var v := UI.grund(self)
	var e: Dictionary = main.ergebnis
	var heim := str(e.get("art", "")) == "heim"
	var titel := UI.label("Zurück im Unterschlupf" if heim else "Du bist gestorben", UI.SCHRIFT_TITEL, UI.GRUEN if heim else UI.ROT)
	titel.name = "titel"
	v.add_child(titel)
	var zeilen := []
	if heim:
		zeilen.append("Du hast es zurück geschafft. Alles, was du gefunden hast, gehört dir.")
	elif main.charakter.hart:
		zeilen.append("Harter Modus: Dein ganzes Inventar ist verloren. Nur das Lager ist geblieben.")
	else:
		zeilen.append("Du wachst im Keller auf. Jemand hat dich hergebracht. Was du gefunden hattest, ist weg – ebenso Essen und Trinken.")
	zeilen.append("Größte Tiefe: %d" % int(e.get("tiefe", 0)))
	zeilen.append("Erfahrung: +%d%s" % [int(e.get("xp", 0)), "" if heim else " (die Hälfte)"])
	if heim and int(e.get("level_nachher", 1)) > int(e.get("level_vorher", 1)):
		zeilen.append("LEVEL %d erreicht! +1 kg Tragkraft." % int(e.level_nachher))
	var info := UI.label("\n".join(zeilen))
	info.name = "info"
	v.add_child(UI.flaeche(info))
	var liste: Array = e.get("gefunden", []) if heim else e.get("verloren", [])
	v.add_child(UI.label("Mitgebracht:" if heim else "Verloren:", UI.SCHRIFT_KLEIN, UI.TEXT_MATT))
	var namen := []
	for s in liste:
		namen.append(Texte.stapel_name(s))
	var l := UI.label("\n".join(namen) if not namen.is_empty() else "nichts", UI.SCHRIFT_KLEIN)
	l.name = "liste"
	v.add_child(UI.rollen(UI.flaeche(l)))
	var weiter := UI.faerbe(UI.knopf("Weiter", "weiter"), UI.GRUEN)
	weiter.custom_minimum_size.y = 130
	weiter.pressed.connect(func() -> void: main.zeige("basis"))
	v.add_child(weiter)
