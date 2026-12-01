extends Control
## Der Raid: oben die Buehne, darunter Werte, in der Mitte das Protokoll, unten der grosse Weiter-Knopf.

const AUTO_TAKT := 0.6
const WETTER_NAMEN := {"klar": "klar", "regen": "Regen", "kaelte": "Kälte", "nebel": "Nebel"}

var main: Node
var _kopf: Label
var _buehne: Buehne
var _werte: WerteAnzeige
var _log: RichTextLabel
var _hinweis: Label
var _weiter: Button
var _schnell: Schnellreihe
var _schnell_hinweis := ""   ## Meldung nach einem Tipp auf ein Schnellfach
var _umkehren: Button
var _rasten: Button
var _timer: Timer
var _fenster := ""          ## welches Ueberlagerungsfenster gerade gebaut ist
var _auto_meldung := ""
var _ziel := -1             ## im Kampf angetippter Gegner (Index im Kampf); -1 = keiner

func c() -> Charakter:
	return main.charakter

func r() -> Raid:
	return main.raid

func einstellungen() -> Node:
	return get_node("/root/Einstellungen")

## Der gerade gewaehlte Gegner; -1, wenn keiner gewaehlt ist.
func ziel() -> int:
	return _ziel

func _waehle_ziel(index: int) -> void:
	_ziel = -1 if _ziel == index else index
	# Nur die Markierung neu setzen: ein voller Neuaufbau wuerde ein offenes Kampf-Inventar schliessen.
	_pruefe_ziel()
	_buehne.markiere(_ziel)

## Oberkante fuer Fenster, die die Buehne frei lassen.
func _unter_buehne() -> float:
	var y := _buehne.get_global_rect().end.y - global_position.y
	return y if y > 1.0 else Buehne.HOEHE + Buehne.SCHILD_UEBERHANG

func _pruefe_ziel() -> void:
	var liste: Array = r().kampf.get("gegner", [])
	if _ziel < 0 or _ziel >= liste.size() or float(liste[_ziel].leben) <= 0.0:
		_ziel = -1

func _stand() -> Dictionary:
	var leben := []
	for g in r().kampf.get("gegner", []):
		leben.append(float(g.leben))
	return {"gegner": leben, "eigen": c().werte.leben}

## Laesst alle aufblitzen, die seit "vorher" Leben verloren haben.
func _zeige_treffer(vorher: Dictionary) -> void:
	if r() == null or not is_inside_tree():
		return
	var liste: Array = r().kampf.get("gegner", [])
	for i in mini(liste.size(), (vorher.gegner as Array).size()):
		if float(liste[i].leben) < float(vorher.gegner[i]):
			_buehne.treffer_kampf(i)
	if c().werte.leben < float(vorher.eigen):
		_buehne.treffer(-1)

func _ready() -> void:
	_buehne = Buehne.new()
	_buehne.gegner_getippt.connect(_waehle_ziel)
	var v := UI.grund_mit_kopf(self, _buehne)
	_kopf = _buehne.kopf
	_kopf.name = "kopf"

	_werte = WerteAnzeige.new()
	v.add_child(UI.flaeche(_werte, UI.FLAECHE, 12))

	# Rollt von selbst zur neuesten Zeile; aeltere Zeilen erreicht man durch Wischen.
	_log = RichTextLabel.new()
	_log.name = "log"
	_log.bbcode_enabled = false
	_log.scroll_following = true
	_log.add_theme_font_size_override("normal_font_size", UI.SCHRIFT_KLEIN)
	_log.add_theme_color_override("default_color", UI.TEXT)
	_log.add_theme_font_override("normal_font", UI.schrift())
	_log.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_log.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var lp := UI.mulde(_log)
	lp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lp.clip_contents = true
	v.add_child(lp)

	_schnell = Schnellreihe.new("schnell", 100)
	_schnell.getippt.connect(_tippe_schnell.bind(false))
	v.add_child(_schnell)

	_hinweis = UI.label("", UI.SCHRIFT_KLEIN, UI.ROT)
	_hinweis.name = "hinweis"
	_hinweis.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_hinweis)

	var z := UI.zeile(10)
	_umkehren = UI.knopf("Umkehren", "umkehren")
	_umkehren.pressed.connect(func() -> void: _tue(func() -> void: SchrittRegeln.umkehren(r(), c())))
	z.add_child(_umkehren)
	_rasten = UI.knopf("Rasten", "rasten")
	_rasten.pressed.connect(_raste)
	z.add_child(_rasten)
	var ruck := UI.knopf("Rucksack", "rucksack")
	ruck.pressed.connect(func() -> void: _oeffne_inventar("raid"))
	z.add_child(ruck)
	var zahn := UI.knopf("Menü", "einstellungen")
	zahn.size_flags_horizontal = Control.SIZE_SHRINK_END
	zahn.custom_minimum_size.x = 116
	zahn.pressed.connect(_zeige_einstellungen)
	z.add_child(zahn)
	v.add_child(z)

	_weiter = UI.haupt(UI.knopf("Weiter", "weiter"))
	_weiter.custom_minimum_size.y = 140
	_weiter.pressed.connect(func() -> void: _tue(func() -> void: SchrittRegeln.weiter(r(), c())))
	v.add_child(_weiter)

	_timer = Timer.new()
	_timer.wait_time = AUTO_TAKT
	_timer.timeout.connect(auto_tick)
	add_child(_timer)
	# Nach einem Neustart liegt die Kontrolle beim Spieler: Auto ist aus.
	if r() != null and not r().kampf.is_empty():
		r().kampf.auto = false
	aktualisiere()

## Fuehrt eine Regel-Aktion aus, speichert und zeigt den neuen Stand.
func _tue(aktion: Callable) -> void:
	if r() == null:
		return
	_schnell_hinweis = ""
	aktion.call()
	nach_aktion()

func nach_aktion() -> void:
	main.speichern()
	if r() != null and r().beendet != "":
		_timer.stop()
		main.raid_beenden()
		return
	aktualisiere()

func _raste() -> void:
	var e := SchrittRegeln.erlaubt(r(), c())
	if str(e.rast_warnung) != "":
		UI.frage(self, str(e.rast_warnung) + " Trotzdem rasten?", "Trotzdem rasten", "Abbrechen",
			func() -> void: _tue(func() -> void: SchrittRegeln.rasten(r(), c())))
	else:
		_tue(func() -> void: SchrittRegeln.rasten(r(), c()))

func aktualisiere() -> void:
	if r() == null:
		return
	var d := r().daten()
	_kopf.text = "%02d %s · Tiefe %d%s · Tag %d, %s · %s" % [int(d.get("nr", 0)), d.get("name", ""), r().tiefe,
		" (Rückweg)" if r().rueckweg else "", c().tag(), c().uhrzeit(), WETTER_NAMEN.get(r().wetter, r().wetter)]
	_pruefe_ziel()
	_buehne.zeige(BuehneZustand.aus(r(), c()), not r().kampf.is_empty() and bool(r().kampf.get("auto", false)))
	_buehne.markiere(_ziel)
	_werte.zeige(c().werte)
	var zeilen: Array = r().log.slice(maxi(r().log.size() - 20, 0))
	_log.text = "\n".join(zeilen)
	_log.scroll_to_line(maxi(_log.get_line_count() - 1, 0))
	var e := SchrittRegeln.erlaubt(r(), c())
	_weiter.disabled = not bool(e.weiter)
	_weiter.text = "Zurück" if r().rueckweg else "Weiter"
	_umkehren.disabled = not bool(e.umkehren)
	_umkehren.text = "Tiefer gehen" if r().rueckweg else "Umkehren"
	_rasten.disabled = not bool(e.rasten)
	_hinweis.text = str(e.warnung) if str(e.warnung) != "" else str(e.grund)
	# Die Meldung zum Schnellfach kommt dazu; Warnung und Grund bleiben immer stehen.
	if _schnell_hinweis != "":
		_hinweis.text = _schnell_hinweis if _hinweis.text == "" else "%s\n%s" % [_hinweis.text, _schnell_hinweis]
	# Ohne Meldung gibt die Zeile ihren Platz dem Protokoll.
	_hinweis.visible = _hinweis.text != ""
	_schnell.zeige(c())
	# Bei einer Warnung wird der Hauptknopf rot lackiert, sonst ist er Blech mit Warnstreifen.
	if str(e.warnung) != "":
		UI.faerbe(_weiter, UI.ROT)
	else:
		UI.haupt(_weiter)
	_zeige_fenster()

# ---------- Fenster je nach Zustand ----------

func _zeige_fenster() -> void:
	var soll := ""
	if not r().kampf.is_empty():
		soll = "kampf"
	elif not r().offen.is_empty():
		soll = "beute" if str(r().offen.typ) == "beute" else "ereignis"
	if soll != "kampf":
		_timer.stop()
	if soll == "beute":
		if _fenster != "beute" or get_node_or_null("Inventar") == null:
			_schliesse_fenster()
			_oeffne_inventar("beute")
		else:
			(get_node("Inventar") as InventarPanel).zeige()
		_fenster = "beute"
		return
	if _fenster == "beute" or _fenster == "kampf" or _fenster == "ereignis":
		_schliesse_fenster()
	_fenster = soll
	if soll == "ereignis":
		_baue_ereignis()
	elif soll == "kampf":
		_baue_kampf()

func _schliesse_fenster() -> void:
	for n in ["Ereignis", "Kampf", "Inventar"]:
		UI.schliesse(self, n)
	_fenster = ""

func _baue_ereignis() -> void:
	EreignisRegeln.erneuere(r(), c())
	var o: Dictionary = r().offen
	var v := UI.unterfenster(self, "Ereignis", _unter_buehne())
	v.add_child(UI.label(str(o.get("titel", "")), UI.SCHRIFT_TITEL))
	var text_feld := UI.label(str(o.get("text", "")), UI.SCHRIFT, UI.TEXT, false)
	text_feld.name = "ereignis_text"
	v.add_child(UI.mulde(text_feld))
	for opt in o.get("optionen", []):
		var text := str(opt.text)
		if str(opt.get("risiko", "")) != "":
			text += "\n! " + str(opt.risiko)
		var b := UI.knopf(text, "opt_%s" % opt.id)
		b.disabled = not bool(opt.aktiv)
		if str(opt.get("risiko", "")) != "" and bool(opt.aktiv):
			UI.faerbe(b, UI.ORANGE)
		var id := str(opt.id)
		b.pressed.connect(func() -> void: _tue(func() -> void: EreignisRegeln.waehle(r(), c(), id)))
		v.add_child(b)
	var ruck := UI.knopf("Rucksack", "ereignis_rucksack", false)
	ruck.pressed.connect(func() -> void: _oeffne_inventar("raid"))
	v.add_child(ruck)

func _oeffne_inventar(modus: String) -> void:
	UI.schliesse(self, "Inventar")
	if modus == "kampf" and not r().kampf.is_empty():
		r().kampf.auto = false   # waehrend man ein Item sucht, laeuft kein Auto-Kampf
		_timer.stop()
	var p := InventarPanel.new(main, modus, _unter_buehne() if modus == "beute" or modus == "kampf" else 0.0)
	add_child(p)
	p.geaendert.connect(func() -> void:
		main.speichern()
		_werte.zeige(c().werte)
		_schnell.zeige(c()))
	p.geschlossen.connect(func() -> void:
		_schnell_hinweis = ""
		if modus == "beute":
			EreignisRegeln.beute_schliessen(r())
		UI.schliesse(self, "Inventar")
		# Kampf- und Ereignis-Fenster neu aufbauen (Werte und Risiken koennen sich geaendert haben).
		_schliesse_fenster()
		nach_aktion())
	if modus == "kampf":
		p.kampf_item.connect(func(i: int) -> void:
			UI.schliesse(self, "Inventar")
			_kampf_aktion("item", i))

# ---------- Schnellfaecher ----------

## Tipp auf ein Schnellfach: leer -> Rucksack, aufgebraucht -> Hinweis, sonst ein Stueck benutzen.
## Im Kampf ist das die Aktion "item" und kostet wie aus dem Rucksack die Runde.
func _tippe_schnell(platz: int, im_kampf: bool) -> void:
	if r() == null:
		return
	if c().schnell_id(platz) == "":
		_oeffne_inventar("kampf" if im_kampf else "raid")
		return
	var index := c().schnell_index(platz)
	if im_kampf:
		if index < 0:
			# Auch ein Tipp auf ein aufgebrauchtes Fach haelt den Auto-Kampf an.
			if not r().kampf.is_empty():
				r().kampf.auto = false
			_timer.stop()
			_auto_meldung = "Davon hast du nichts mehr."
			_schliesse_fenster()
			aktualisiere()
		else:
			_kampf_aktion("item", index)
		return
	if index < 0:
		_schnell_hinweis = "Davon hast du nichts mehr."
	else:
		var name := c().benutze(index, r().rng)
		if name == "":
			_schnell_hinweis = "Das würde gerade nichts bringen."
		else:
			_schnell_hinweis = ""
			r().schreibe("Du benutzt: %s." % name)
	nach_aktion()

# ---------- Kampf ----------

func _baue_kampf() -> void:
	var v := UI.unterfenster(self, "Kampf", _unter_buehne())
	var eigen := Balken.new("Du", UI.GRUEN)
	eigen.name = "eigenes_leben"
	eigen.setze(c().werte.leben, c().werte.max_leben())
	v.add_child(eigen)
	var w := c().inventar.waffe
	var waffe_text := "Keine Schusswaffe"
	if w != null:
		waffe_text = "%s · Magazin %d/%d · Reserve %d · Zustand %d %%" % [w.data().name, w.geladen, int(w.data().get("magazin", 0)),
			c().inventar.count_of(str(w.data().get("kaliber", ""))), int(w.zustand)]
	v.add_child(UI.label(waffe_text, UI.SCHRIFT_KLEIN, UI.TEXT_MATT))
	var zustand := UI.label(_werte.zustaende.text, UI.SCHRIFT_KLEIN, UI.ROT)
	zustand.visible = _werte.zustaende.text != ""
	v.add_child(zustand)
	var klog: Array = r().kampf.log
	var l := UI.label("\n".join(klog.slice(maxi(klog.size() - 4, 0))), UI.SCHRIFT_KLEIN)
	l.name = "kampf_log"
	v.add_child(l)
	var meld := UI.label(_auto_meldung, UI.SCHRIFT, UI.GELB)
	meld.name = "auto_meldung"
	meld.visible = _auto_meldung != ""
	v.add_child(meld)

	var reihe := Schnellreihe.new("k_schnell", 96)
	reihe.zeige(c())
	reihe.getippt.connect(_tippe_schnell.bind(true))
	v.add_child(reihe)

	var ak := Kampf.aktionen(r(), c())
	var gitter := GridContainer.new()
	gitter.columns = 2
	gitter.add_theme_constant_override("h_separation", 10)
	gitter.add_theme_constant_override("v_separation", 10)
	var texte := {
		"schuss_koerper": "Körper\n%d %%" % int(ak.schuss_koerper.chance),
		"schuss_kopf": "Kopf\n%d %% · 2× Schaden" % int(ak.schuss_kopf.chance),
		"nahkampf": "%s\n%d %%" % [ak.nahkampf.text, int(ak.nahkampf.chance)],
		"nachladen": "Nachladen",
		"item": "Item benutzen",
		"fliehen": "Fliehen\n%d %%" % int(ak.fliehen.chance),
	}
	for id in ["schuss_koerper", "schuss_kopf", "nahkampf", "nachladen", "item", "fliehen"]:
		var b := UI.knopf(texte[id], "k_%s" % id)
		b.disabled = not bool(ak[id].aktiv)
		if id == "item":
			b.pressed.connect(func() -> void: _oeffne_inventar("kampf"))
		else:
			b.pressed.connect(_kampf_aktion.bind(id, -1))
		gitter.add_child(b)
	v.add_child(gitter)
	var an := bool(r().kampf.get("auto", false))
	var auto := UI.faerbe(UI.knopf("Auto: AN – tippen zum Anhalten" if an else "Auto-Kampf starten", "k_auto"), UI.GELB if an else UI.BLAU)
	auto.pressed.connect(_auto_umschalten)
	v.add_child(auto)

func _kampf_aktion(aktion: String, arg: int) -> void:
	if r() == null or r().kampf.is_empty():
		return
	_auto_meldung = ""
	r().kampf.auto = false
	_timer.stop()
	var runde := int(r().kampf.runde)
	var vorher := _stand()
	if arg < 0 and ["schuss_koerper", "schuss_kopf", "nahkampf"].has(aktion):
		_pruefe_ziel()
		arg = _ziel
	Kampf.tue(r(), c(), aktion, arg)
	if aktion == "item" and not r().kampf.is_empty() and int(r().kampf.runde) == runde:
		_auto_meldung = "Das würde gerade nichts bringen."
	nach_aktion()
	_zeige_treffer(vorher)

func _auto_umschalten() -> void:
	if r() == null or r().kampf.is_empty():
		return
	var an := not bool(r().kampf.get("auto", false))
	r().kampf.auto = an
	_auto_meldung = ""
	if an:
		_ziel = -1   # Auto waehlt sein Ziel selbst
	if an:
		_timer.start()
	else:
		_timer.stop()
	nach_aktion()

## Eine Auto-Runde. Wird vom Timer aufgerufen (und von Tests direkt).
func auto_tick() -> void:
	if r() == null or r().kampf.is_empty() or not bool(r().kampf.get("auto", false)):
		_timer.stop()
		return
	var schwelle: int = einstellungen().auto_schwelle
	var vorher := _stand()
	var res := AutoKampf.runde(r(), c(), schwelle)
	if str(res.stopp) != "":
		_timer.stop()
		_auto_meldung = AutoKampf.grund_text(str(res.stopp), schwelle)
		if einstellungen().vibration:
			Input.vibrate_handheld(150)
	nach_aktion()
	_zeige_treffer(vorher)

# ---------- Einstellungen ----------

func _zeige_einstellungen() -> void:
	UI.schliesse(self, "Einstellungen")
	var v := UI.ueberlagerung(self, "Einstellungen")
	v.add_child(UI.label("Einstellungen", UI.SCHRIFT_TITEL))
	var text := UI.label("", UI.SCHRIFT_KLEIN)
	text.name = "schwelle_text"
	v.add_child(text)
	var s := HSlider.new()
	s.name = "schwelle"
	s.min_value = 20
	s.max_value = 80
	s.step = 5
	s.value = einstellungen().auto_schwelle
	s.custom_minimum_size.y = 72
	var zeige_text := func(wert: float) -> void:
		text.text = "Auto-Kampf hält an, wenn dein Leben unter %d %% fällt." % int(wert)
	zeige_text.call(s.value)
	s.value_changed.connect(func(wert: float) -> void:
		einstellungen().setze_schwelle(int(wert))
		zeige_text.call(wert))
	v.add_child(s)
	var vib := CheckButton.new()
	vib.name = "vibration"
	vib.text = "Vibrieren, wenn Auto anhält"
	vib.button_pressed = einstellungen().vibration
	vib.custom_minimum_size.y = UI.KNOPF_KLEIN
	vib.focus_mode = Control.FOCUS_NONE
	vib.toggled.connect(func(an: bool) -> void: einstellungen().setze_vibration(an))
	v.add_child(vib)
	var eff := CheckButton.new()
	eff.name = "effekte"
	eff.text = "Bewegte Effekte (Nebel, Regen)"
	eff.button_pressed = einstellungen().effekte
	eff.custom_minimum_size.y = UI.KNOPF_KLEIN
	eff.focus_mode = Control.FOCUS_NONE
	eff.toggled.connect(func(an: bool) -> void:
		einstellungen().setze_effekte(an)
		aktualisiere())
	v.add_child(eff)
	var zu := UI.knopf("Fertig", "einst_zu")
	zu.pressed.connect(func() -> void: UI.schliesse(self, "Einstellungen"))
	v.add_child(zu)
