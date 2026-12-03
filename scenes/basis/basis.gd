extends Control
## Der Kellerunterschlupf: Lager, Schlafen, Aufbruch.

const SEKTIONEN := [[7, "Kaiserfeld"], [6, "Kaltwasser"], [5, "Stellwerk"], [4, "Dornwald"], [3, "Graustadt"], [2, "Der Gürtel"], [1, "Der Kern"]]

var main: Node
var _kopf: Label
var _werte: WerteAnzeige
var _meldung: Label
var _perks: Button
var _buehne: Buehne

func c() -> Charakter:
	return main.charakter

func _ready() -> void:
	_buehne = Buehne.new()
	var v := UI.grund_mit_kopf(self, _buehne)
	_kopf = UI.label("")
	_kopf.name = "kopf"
	_werte = WerteAnzeige.new()
	# Kopf und Werte teilen sich ein Blech: zwei Bleche waeren fuer 1280 Pixel Hoehe zu hoch.
	var oben := UI.spalte(10)
	oben.add_child(_kopf)
	oben.add_child(_werte)
	v.add_child(UI.flaeche(oben))
	var luft := Control.new()
	luft.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(luft)
	_meldung = UI.label("", UI.SCHRIFT_KLEIN, UI.GELB)
	_meldung.name = "meldung"
	v.add_child(_meldung)
	var z := UI.zeile()
	var lager := UI.knopf("Lager & Rucksack", "lager")
	lager.pressed.connect(_oeffne_lager)
	z.add_child(lager)
	var schlaf := UI.knopf("Schlafen", "schlafen")
	schlaf.pressed.connect(_zeige_schlafen)
	z.add_child(schlaf)
	v.add_child(z)
	var z2 := UI.zeile()
	z2.name = "zeile_fortschritt"
	_perks = UI.knopf("Perks", "perks")
	_perks.pressed.connect(func() -> void: main.zeige("perks"))
	z2.add_child(_perks)
	var handel := UI.knopf("Händler", "handel")
	handel.pressed.connect(_zeige_haendler)
	z2.add_child(handel)
	v.add_child(z2)
	var auf := UI.haupt(UI.knopf("Aufbruch", "aufbruch"))
	auf.custom_minimum_size.y = 130
	auf.pressed.connect(_zeige_sektionen)
	v.add_child(auf)
	var zur := UI.knopf("Charakter wechseln", "auswahl", false)
	zur.pressed.connect(func() -> void: main.zur_auswahl())
	v.add_child(zur)
	aktualisiere()

func aktualisiere() -> void:
	var p := Charakter.paket_daten(c().paket)
	var naechstes := Erfahrung.fuer_level(c().level() + 1)
	_kopf.text = "%s · %s%s\nLevel %d · Erfahrung %d/%d\nTag %d, %s Uhr" % [c().name, p.get("name", ""), " · Harter Modus" if c().hart else "",
		c().level(), c().xp, naechstes, c().tag(), c().uhrzeit()]
	_werte.zeige(c().werte)
	_buehne.zeige(BuehneZustand.basis(c().paket), true)
	var frei := c().perk_punkte()
	_perks.text = "Perks (%d frei)" % frei if frei > 0 else "Perks"
	if frei > 0:
		UI.faerbe(_perks, UI.BLAU)

func _zeige_haendler() -> void:
	var v := UI.ueberlagerung(self, "Haendler")
	v.add_child(UI.label("Händler", UI.SCHRIFT_TITEL))
	v.add_child(UI.label("Vor dem Haus treffen sich die, die etwas zu tauschen haben. Bargeld: %d" % Handel.geld(c()), UI.SCHRIFT_KLEIN, UI.TEXT_MATT))
	for h in Handel.alle():
		var id := str(h.id)
		var b := UI.knopf(str(h.name), "haendler_%s" % id)
		b.pressed.connect(func() -> void: main.zeige("handel", {"haendler": id}))
		v.add_child(b)
	var zu := UI.knopf("Zurück", "haendler_zu")
	zu.pressed.connect(func() -> void: UI.schliesse(self, "Haendler"))
	v.add_child(zu)

func _oeffne_lager() -> void:
	UI.schliesse(self, "Inventar")
	var p := InventarPanel.new(main, "lager")
	add_child(p)
	p.geaendert.connect(func() -> void:
		main.speichern()
		aktualisiere())
	p.geschlossen.connect(func() -> void:
		UI.schliesse(self, "Inventar")
		main.speichern()
		aktualisiere())

func _zeige_schlafen() -> void:
	UI.schliesse(self, "Schlafen")
	var v := UI.ueberlagerung(self, "Schlafen")
	v.add_child(UI.label("Schlafen heilt dich, füllt die Energie und lässt Blutungen abklingen. Hunger und Durst sinken dabei langsam."))
	for e in [["morgen", "Bis zum Morgen (06:00)"], ["abend", "Bis zum Abend (20:00)"]]:
		var b := UI.knopf(e[1], "bis_%s" % e[0])
		var bis: String = e[0]
		b.pressed.connect(func() -> void:
			LagerAktionen.schlafen(c(), bis)
			main.speichern()
			UI.schliesse(self, "Schlafen")
			_meldung.text = "Du hast geschlafen. Es ist %s Uhr." % c().uhrzeit()
			aktualisiere())
		v.add_child(b)
	var zu := UI.knopf("Zurück", "schlafen_zu")
	zu.pressed.connect(func() -> void: UI.schliesse(self, "Schlafen"))
	v.add_child(zu)

func _zeige_sektionen() -> void:
	UI.schliesse(self, "Sektionen")
	var v := UI.ueberlagerung(self, "Sektionen")
	v.add_child(UI.label("Wohin?", UI.SCHRIFT_TITEL))
	var liste := UI.spalte(8)
	for e in SEKTIONEN:
		var nr: int = e[0]
		var grund := LagerAktionen.aufbruch_grund(c(), nr)
		var gesperrt := LagerAktionen.sektion_grund(c(), nr)
		var frei := gesperrt == ""
		var text := "Sektion %02d · %s" % [nr, e[1]]
		if not frei:
			text += "  –  gesperrt: %s" % gesperrt
		elif grund != "":
			text += "\n" + grund
		else:
			text += "\nGefahr %d/7" % int(Daten.sektion(nr).get("gefahr", 0))
		var b := UI.knopf(text, "sektion_%d" % nr, frei)
		if Bilder.hat("ort", "weg_%02d" % nr):
			b.icon = Bilder.weg(nr)
			b.expand_icon = true
			b.add_theme_constant_override("icon_max_width", 144)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.disabled = grund != ""
		b.pressed.connect(func() -> void: main.starte_raid(nr))
		liste.add_child(b)
	var roll := UI.rollen(liste)
	roll.custom_minimum_size.y = 560
	v.add_child(roll)
	var zu := UI.knopf("Zurück", "sektionen_zu")
	zu.pressed.connect(func() -> void: UI.schliesse(self, "Sektionen"))
	v.add_child(zu)
