extends Node
## Drei Speicherplaetze, jeder eine Datei. Schreibt atomar und ueberschreibt nie einen kaputten Stand.

const SLOTS := 3

var ordner := "user://chars"

func _pfad(slot: int) -> String:
	return "%s/slot_%d.json" % [ordner, slot]

func _gueltig(slot: int) -> bool:
	return slot >= 0 and slot < SLOTS

func _lies(pfad: String) -> Variant:
	if not FileAccess.file_exists(pfad):
		return null
	var j := JSON.new()   # ohne Fehlermeldung in der Konsole bei kaputtem Inhalt
	if j.parse(FileAccess.get_file_as_string(pfad)) != OK:
		return null
	return j.data

## status: "frei" | "ok" | "beschaedigt". Bei "ok" sind charakter und raid gesetzt.
func lade(slot: int) -> Dictionary:
	var leer := {"status": "frei", "charakter": null, "raid": null}
	if not _gueltig(slot):
		return leer
	var pfad := _pfad(slot)
	if FileAccess.file_exists(pfad + ".bak"):
		return {"status": "beschaedigt", "charakter": null, "raid": null}
	# Wurde das Schreiben unterbrochen, liegt der gute Stand noch in der Hilfsdatei.
	if not FileAccess.file_exists(pfad) and FileAccess.file_exists(pfad + ".tmp"):
		DirAccess.rename_absolute(pfad + ".tmp", pfad)
	if not FileAccess.file_exists(pfad):
		return leer
	var roh: Variant = _lies(pfad)
	var e := Spielstand.entpacke(roh) if roh is Dictionary else {"ok": false}
	if not bool(e.ok):
		DirAccess.rename_absolute(pfad, pfad + ".bak")
		return {"status": "beschaedigt", "charakter": null, "raid": null}
	return {"status": "ok", "charakter": e.charakter, "raid": e.raid}

func slots() -> Array:
	var out := []
	for i in SLOTS:
		var e := lade(i)
		var info := {"status": e.status, "name": "", "level": 1, "hart": false, "im_raid": false, "paket": ""}
		if e.status == "ok":
			var c: Charakter = e.charakter
			info.name = c.name
			info.level = c.level()
			info.hart = c.hart
			info.paket = c.paket
			info.im_raid = e.raid != null
		out.append(info)
	return out

func speichere(slot: int, c: Charakter, r: Raid) -> bool:
	if not _gueltig(slot) or c == null:
		return false
	var pfad := _pfad(slot)
	if FileAccess.file_exists(pfad + ".bak"):
		return false
	DirAccess.make_dir_recursive_absolute(ordner)
	var f := FileAccess.open(pfad + ".tmp", FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(Spielstand.packe(c, r)))
	f.close()
	if FileAccess.file_exists(pfad):
		DirAccess.remove_absolute(pfad)
	return DirAccess.rename_absolute(pfad + ".tmp", pfad) == OK

func loesche(slot: int) -> void:
	if not _gueltig(slot):
		return
	for endung in ["", ".tmp"]:
		if FileAccess.file_exists(_pfad(slot) + endung):
			DirAccess.remove_absolute(_pfad(slot) + endung)

## Der Spieler hat den Hinweis gesehen: kaputte Datei aufheben und den Slot freigeben.
func bestaetige_beschaedigt(slot: int) -> void:
	if not _gueltig(slot):
		return
	var bak := _pfad(slot) + ".bak"
	if FileAccess.file_exists(bak):
		DirAccess.rename_absolute(bak, "%s/kaputt_%d_%d.json" % [ordner, slot, int(Time.get_unix_time_from_system())])
