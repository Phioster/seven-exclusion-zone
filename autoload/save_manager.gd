extends Node
## Drei Speicherplaetze, jeder eine Datei. Schreibt atomar, haelt den vorigen Stand als Ersatz
## und ueberschreibt nie einen kaputten oder neueren Stand.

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

func _ist_neuer(roh: Variant) -> bool:
	return roh is Dictionary and int(roh.get("version", 0)) > Spielstand.VERSION

func _status(s: String) -> Dictionary:
	return {"status": s, "charakter": null, "raid": null}

## status: "frei" | "ok" | "beschaedigt" | "neuer". Bei "ok" sind charakter und raid gesetzt.
func lade(slot: int) -> Dictionary:
	if not _gueltig(slot):
		return _status("frei")
	var pfad := _pfad(slot)
	if FileAccess.file_exists(pfad + ".bak"):
		return _status("beschaedigt")
	# Wurde das Schreiben unterbrochen, liegt der gute Stand noch in einer der Hilfsdateien.
	if not FileAccess.file_exists(pfad):
		for endung in [".tmp", ".alt"]:
			if FileAccess.file_exists(pfad + endung):
				DirAccess.rename_absolute(pfad + endung, pfad)
				break
	if not FileAccess.file_exists(pfad):
		return _status("frei")
	var roh: Variant = _lies(pfad)
	if _ist_neuer(roh):
		return _status("neuer")   # Datei bleibt unangetastet
	var e := Spielstand.entpacke(roh) if roh is Dictionary else {"ok": false}
	if bool(e.ok):
		return {"status": "ok", "charakter": e.charakter, "raid": e.raid}
	# Hauptdatei kaputt: den vorigen Stand nehmen, wenn er lesbar ist.
	var alt: Variant = _lies(pfad + ".alt")
	var e2 := Spielstand.entpacke(alt) if alt is Dictionary and not _ist_neuer(alt) else {"ok": false}
	if bool(e2.ok):
		DirAccess.rename_absolute(pfad, "%s/kaputt_%d_%d.json" % [ordner, slot, int(Time.get_unix_time_from_system())])
		DirAccess.rename_absolute(pfad + ".alt", pfad)
		return {"status": "ok", "charakter": e2.charakter, "raid": e2.raid}
	DirAccess.rename_absolute(pfad, pfad + ".bak")
	return _status("beschaedigt")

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
	if FileAccess.file_exists(pfad + ".bak") or _ist_neuer(_lies(pfad)):
		return false
	if DirAccess.make_dir_recursive_absolute(ordner) != OK and not DirAccess.dir_exists_absolute(ordner):
		return false
	var f := FileAccess.open(pfad + ".tmp", FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(Spielstand.packe(c, r)))
	f.close()
	if FileAccess.file_exists(pfad):
		if FileAccess.file_exists(pfad + ".alt"):
			DirAccess.remove_absolute(pfad + ".alt")
		DirAccess.rename_absolute(pfad, pfad + ".alt")
	return DirAccess.rename_absolute(pfad + ".tmp", pfad) == OK

func loesche(slot: int) -> void:
	if not _gueltig(slot):
		return
	for endung in ["", ".tmp", ".alt"]:
		if FileAccess.file_exists(_pfad(slot) + endung):
			DirAccess.remove_absolute(_pfad(slot) + endung)

## Der Spieler hat den Hinweis gesehen: kaputte Datei aufheben und den Slot freigeben.
func bestaetige_beschaedigt(slot: int) -> void:
	if not _gueltig(slot):
		return
	var bak := _pfad(slot) + ".bak"
	if FileAccess.file_exists(bak):
		DirAccess.rename_absolute(bak, "%s/kaputt_%d_%d.json" % [ordner, slot, int(Time.get_unix_time_from_system())])
