extends Control
## Der Raid: oben Szene und Werte, in der Mitte das Protokoll, unten der grosse Weiter-Knopf.

const AUTO_TAKT := 0.6
const WETTER_NAMEN := {"klar": "klar", "regen": "Regen", "kaelte": "Kälte", "nebel": "Nebel"}

var main: Node
var _kopf: Label
var _szene: ColorRect
var _szene_text: Label
var _werte: WerteAnzeige
var _log: RichTextLabel
var _hinweis: Label
var _weiter: Button
var _umkehren: Button
var _rasten: Button
var _timer: Timer
var _fenster := ""          ## welches Ueberlagerungsfenster gerade gebaut ist
var _auto_meldung := ""

func c() -> Charakter:
	return main.charakter

func r() -> Raid:
	return main.raid

func einstellungen() -> Node:
	return get_node("/root/Einstellungen")

func _ready() -> void:
	var v := UI.grund(self)
	_kopf = UI.label("", UI.SCHRIFT_KLEIN, UI.TEXT_MATT)
	_kopf.name = "kopf"
	v.add_child(_kopf)

	_szene = ColorRect.new()
	_szene.name = "szene"
	_szene.custom_minimum_size.y = 150
	_szene.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_szene.size_flags_stretch_ratio = 0.6
	_szene_text = UI.label("", UI.SCHRIFT_KLEIN, UI.TEXT_MATT)
	_szene_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_szene_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_szene.add_child(UI.fuelle(_szene_text))
	v.add_child(_szene)

	_werte = WerteAnzeige.new()
	v.add_child(_werte)

	# Rollt von selbst zur neuesten Zeile; aeltere Zeilen erreicht man durch Wischen.
	_log = RichTextLabel.new()
	_log.name = "log"
	_log.bbcode_enabled = false
	_log.scroll_following = true
	_log.add_theme_font_size_override("normal_font_size", UI.SCHRIFT_KLEIN)
	_log.add_theme_color_override("default_color", UI.TEXT)
	_log.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_log.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var lp := UI.flaeche(_log)
	lp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lp.clip_contents = true
	v.add_child(lp)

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

	_weiter = UI.faerbe(UI.knopf("Weiter", "weiter"), UI.GRUEN)
	_weiter.custom_minimum_size.y = 150
	_weiter.add_theme_font_size_override("font_size", 40)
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
	_kopf.text = "Sektion %02d · %s   |   Tiefe %d%s   |   Tag %d, %s · %s" % [int(d.get("nr", 0)), d.get("name", ""), r().tiefe,
		" (Rückweg)" if r().rueckweg else "", c().tag(), c().uhrzeit(), WETTER_NAMEN.get(r().wetter, r().wetter)]
	var nacht := SchrittRegeln.ist_nacht(c().minuten)
	_szene.color = Color("0d1118") if nacht else (Color("2a3138") if r().wetter != "klar" else Color("3b4a3a"))
	_szene_text.text = "Nacht" if nacht else ("Tag" if r().wetter == "klar" else str(WETTER_NAMEN.get(r().wetter, "Tag")))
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
	if str(e.warnung) != "":
		UI.faerbe(_weiter, UI.ROT)
	else:
		UI.faerbe(_weiter, UI.GRUEN)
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
	var v := UI.ueberlagerung(self, "Ereignis")
	v.add_child(UI.label(str(o.get("titel", "")), UI.SCHRIFT_TITEL))
	v.add_child(UI.label(str(o.get("text", ""))))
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
	var p := InventarPanel.new(main, modus)
	add_child(p)
	p.geaendert.connect(func() -> void:
		main.speichern()
		_werte.zeige(c().werte))
	p.geschlossen.connect(func() -> void:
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

# ---------- Kampf ----------

func _baue_kampf() -> void:
	var v := UI.ueberlagerung(self, "Kampf")
	v.add_child(UI.label("Kampf", UI.SCHRIFT_TITEL, UI.ROT))
	for g in r().kampf.gegner:
		var b := Balken.new(str(g.name), UI.ROT)
		b.setze(float(g.leben), float(g.max))
		b.modulate.a = 1.0 if float(g.leben) > 0.0 else 0.35
		v.add_child(b)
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
	Kampf.tue(r(), c(), aktion, arg)
	if aktion == "item" and not r().kampf.is_empty() and int(r().kampf.runde) == runde:
		_auto_meldung = "Das würde gerade nichts bringen."
	nach_aktion()

func _auto_umschalten() -> void:
	if r() == null or r().kampf.is_empty():
		return
	var an := not bool(r().kampf.get("auto", false))
	r().kampf.auto = an
	_auto_meldung = ""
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
	var res := AutoKampf.runde(r(), c(), schwelle)
	if str(res.stopp) != "":
		_timer.stop()
		_auto_meldung = AutoKampf.grund_text(str(res.stopp), schwelle)
		if einstellungen().vibration:
			Input.vibrate_handheld(150)
	nach_aktion()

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
	var zu := UI.knopf("Fertig", "einst_zu")
	zu.pressed.connect(func() -> void: UI.schliesse(self, "Einstellungen"))
	v.add_child(zu)
