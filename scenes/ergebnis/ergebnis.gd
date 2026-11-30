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
	if heim and int(e.get("bonus", 0)) > 0:
		zeilen.append("Davon %d für die Heimkehr aus Tiefe %d." % [int(e.bonus), int(e.get("tiefe", 0))])
	var stufen := int(e.get("level_nachher", 1)) - int(e.get("level_vorher", 1))
	if stufen > 0:
		zeilen.append("LEVEL %d erreicht!" % int(e.level_nachher))
	var info := UI.label("\n".join(zeilen))
	info.name = "info"
	v.add_child(UI.flaeche(info))
	if stufen > 0:
		v.add_child(_aufstieg(e, stufen))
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

## Was der Aufstieg gebracht hat, deutlich und einzeln.
static func aufstieg_zeilen(e: Dictionary, stufen: int, ch: Charakter) -> Array:
	var z := ["+%d kg Tragkraft" % stufen, "+%d maximales Leben" % int(stufen * Charakter.LEBEN_PRO_LEVEL),
		"+%d %s (jetzt %d frei)" % [stufen, "Perkpunkt" if stufen == 1 else "Perkpunkte", ch.perk_punkte()]]
	for extra in e.get("neu", []):
		z.append(str(extra))
	return z

func _aufstieg(e: Dictionary, stufen: int) -> Control:
	var s := UI.spalte(8)
	s.add_child(UI.label("Level %d" % int(e.level_nachher), UI.SCHRIFT_TITEL, UI.GELB))
	var l := UI.label("\n".join(aufstieg_zeilen(e, stufen, main.charakter)))
	l.name = "aufstieg_text"
	s.add_child(l)
	var b := UI.faerbe(UI.knopf("Perk auswählen", "zu_perks"), UI.BLAU)
	b.pressed.connect(func() -> void: main.zeige("perks"))
	s.add_child(b)
	var p := UI.flaeche(s, UI.FLAECHE_HELL)
	p.name = "aufstieg"
	return p
