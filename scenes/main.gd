extends Control
## Wurzel des Spiels: haelt den geladenen Charakter und wechselt zwischen den Bildschirmen.

const BILDSCHIRME := {
	"auswahl": "res://scenes/auswahl/auswahl.gd",
	"erstellen": "res://scenes/erstellen/erstellen.gd",
	"basis": "res://scenes/basis/basis.gd",
	"raid": "res://scenes/raid/raid_bildschirm.gd",
	"ergebnis": "res://scenes/ergebnis/ergebnis.gd",
}

var slot := -1
var charakter: Charakter
var raid: Raid
var ergebnis := {}
var aktuell: Control
var aktuell_name := ""
var daten := {}

func _ready() -> void:
	theme = UI.thema()
	zeige("auswahl")

func sm() -> Node:
	return get_node("/root/SaveManager")

func zeige(name: String, mitgabe := {}) -> void:
	if aktuell != null:
		remove_child(aktuell)
		aktuell.queue_free()
	daten = mitgabe
	aktuell_name = name
	aktuell = Control.new()
	aktuell.set_script(load(BILDSCHIRME[name]))
	aktuell.name = name.capitalize()
	aktuell.set("main", self)
	add_child(aktuell)

func speichern() -> void:
	if slot >= 0 and charakter != null:
		sm().speichere(slot, charakter, raid)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST \
			or what == NOTIFICATION_WM_GO_BACK_REQUEST or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		speichern()

## Laedt einen Speicherplatz und springt dorthin, wo der Spieler aufgehoert hat.
func lade_slot(i: int) -> bool:
	var e: Dictionary = sm().lade(i)
	if e.status != "ok":
		return false
	slot = i
	charakter = e.charakter
	raid = e.raid
	if raid != null and raid.beendet != "":
		raid_beenden()
	elif raid != null:
		zeige("raid")
	else:
		zeige("basis")
	return true

func neuer_charakter(i: int, name: String, paket: String, hart: bool) -> void:
	slot = i
	charakter = Charakter.neu(name, paket, hart)
	raid = null
	speichern()
	zeige("basis")

func zur_auswahl() -> void:
	speichern()
	slot = -1
	charakter = null
	raid = null
	zeige("auswahl")

func starte_raid(sektion: int) -> void:
	if LagerAktionen.aufbruch_grund(charakter, sektion) != "":
		return
	raid = SchrittRegeln.start(charakter, sektion, randi())
	speichern()
	zeige("raid")

## Wertet einen beendeten Raid genau einmal aus und speichert das Ergebnis zusammen mit "kein Raid mehr".
func raid_beenden() -> void:
	if raid == null or raid.beendet == "":
		return
	if raid.beendet == "heim":
		ergebnis = Ausgang.heimkehr(charakter, raid)
		ergebnis["art"] = "heim"
	else:
		ergebnis = Ausgang.tod(charakter, raid)
		ergebnis["art"] = "tot"
	ergebnis["tiefe"] = raid.max_tiefe
	raid = null
	speichern()
	zeige("ergebnis")
