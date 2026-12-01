class_name WerteAnzeige
extends VBoxContainer
## Alle Ueberlebenswerte und Zustaende einer Figur auf einen Blick.

const ZUSTAND_NAMEN := {
	"blutung_leicht": "Blutung", "blutung_schwer": "Starke Blutung", "krank": "Krank",
	"vergiftet": "Vergiftet", "strahlenkrank": "Strahlenkrank", "erschoepft": "Erschöpft",
}

var leben := Balken.new("Leben", UI.ROT, "leben")
var energie := Balken.new("Energie", UI.GELB, "energie")
var hunger := Balken.new("Hunger", UI.ORANGE, "hunger")
var durst := Balken.new("Durst", UI.BLAU, "durst")
var waerme := Balken.new("Wärme", UI.GRUEN, "waerme")
var strahlung := Balken.new("Strahlung", UI.TUERKIS, "strahlung")
var zustaende := UI.label("", UI.SCHRIFT_KLEIN, UI.ROT)

func _init() -> void:
	name = "Werte"
	add_theme_constant_override("separation", 6)
	var gitter := GridContainer.new()
	gitter.columns = 2
	gitter.add_theme_constant_override("h_separation", 20)
	gitter.add_theme_constant_override("v_separation", 6)
	gitter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for b in [leben, energie, hunger, durst, waerme, strahlung]:
		b.schmal()
		gitter.add_child(b)
	add_child(gitter)
	zustaende.name = "Zustaende"
	add_child(zustaende)

func zeige(w: Werte) -> void:
	leben.setze(w.leben, w.max_leben())
	energie.setze(w.energie)
	hunger.setze(w.hunger)
	durst.setze(w.durst)
	waerme.setze(w.waerme)
	strahlung.setze(w.strahlung)
	var namen := []
	for z in w.zustaende:
		namen.append(ZUSTAND_NAMEN.get(z, z))
	zustaende.text = " · ".join(namen)
	zustaende.visible = not namen.is_empty()
