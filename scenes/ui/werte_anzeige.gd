class_name WerteAnzeige
extends VBoxContainer
## Alle Ueberlebenswerte und Zustaende einer Figur auf einen Blick.

const ZUSTAND_NAMEN := {
	"blutung_leicht": "Blutung", "blutung_schwer": "Starke Blutung", "krank": "Krank",
	"vergiftet": "Vergiftet", "strahlenkrank": "Strahlenkrank", "erschoepft": "Erschöpft",
}

var leben := Balken.new("Leben", UI.ROT)
var energie := Balken.new("Energie", UI.GELB)
var hunger := Balken.new("Hunger", UI.ORANGE)
var durst := Balken.new("Durst", UI.BLAU)
var waerme := Balken.new("Wärme", UI.GRUEN)
var strahlung := Balken.new("Strahlung", UI.TUERKIS)
var zustaende := UI.label("", UI.SCHRIFT_KLEIN, UI.ROT)

func _init() -> void:
	add_theme_constant_override("separation", 6)
	for b in [leben, energie, hunger, durst, waerme, strahlung]:
		add_child(b)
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
