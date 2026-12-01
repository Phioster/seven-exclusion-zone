extends Node
## Einstellungen des Spielers, fuer alle Charaktere gemeinsam.

const PFAD := "user://einstellungen.json"
const SCHWELLE_MIN := 20
const SCHWELLE_MAX := 80

var auto_schwelle := 40
var vibration := true
var effekte := true   ## bewegter Nebel, Regen und Ueberblenden

func _ready() -> void:
	if not FileAccess.file_exists(PFAD):
		return
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(PFAD))
	if d is Dictionary:
		auto_schwelle = clampi(int(d.get("auto_schwelle", 40)), SCHWELLE_MIN, SCHWELLE_MAX)
		vibration = bool(d.get("vibration", true))
		effekte = bool(d.get("effekte", true))

func setze_schwelle(v: int) -> void:
	auto_schwelle = clampi(v, SCHWELLE_MIN, SCHWELLE_MAX)
	speichere()

func setze_vibration(an: bool) -> void:
	vibration = an
	speichere()

func setze_effekte(an: bool) -> void:
	effekte = an
	speichere()

func speichere() -> void:
	var f := FileAccess.open(PFAD, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"auto_schwelle": auto_schwelle, "vibration": vibration, "effekte": effekte}))
		f.close()
