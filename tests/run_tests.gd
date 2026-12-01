extends SceneTree
## Kopfloser Testlaeufer: godot --headless --path . -s tests/run_tests.gd

const SUITES := [
	"res://tests/test_smoke.gd",
	"res://tests/test_project_settings.gd",
	"res://tests/test_rng.gd",
	"res://tests/test_database.gd",
	"res://tests/test_inventar.gd",
	"res://tests/test_werte.gd",
	"res://tests/test_charakter.gd",
	"res://tests/test_beute.gd",
	"res://tests/test_schritt.gd",
	"res://tests/test_kampf.gd",
	"res://tests/test_ereignisse.gd",
	"res://tests/test_auto_kampf.gd",
	"res://tests/test_ausgang.gd",
	"res://tests/test_speichern.gd",
	"res://tests/test_basis_regeln.gd",
	"res://tests/test_ui_start.gd",
	"res://tests/test_ui_spiel.gd",
	"res://tests/test_review.gd",
	"res://tests/test_boni.gd",
	"res://tests/test_erfahrung.gd",
	"res://tests/test_perks.gd",
	"res://tests/test_handel.gd",
	"res://tests/test_sektionen.gd",
	"res://tests/test_ui_fortschritt.gd",
	"res://tests/test_bilder.gd",
	"res://tests/test_thema.gd",
	"res://tests/test_buehne.gd",
	"res://tests/test_raster.gd",
	"res://tests/test_layout.gd",
	"res://tests/test_simulation.gd",
]

func _initialize() -> void:
	_run()

func _run() -> void:
	await process_frame
	var total := 0
	var failed := 0
	for path in SUITES:
		var script: GDScript = load(path)
		if script == null or not script.can_instantiate():
			print("SUITE KAPUTT: ", path)
			failed += 1
			continue
		var t: TestCase = script.new()
		t.tree = self
		for m in script.get_script_method_list():
			var name: String = m.name
			if not name.begins_with("test_"):
				continue
			total += 1
			t.current = name
			var before := t.fails.size()
			await t.call(name)
			await t.cleanup()
			if t.fails.size() > before:
				failed += 1
				for i in range(before, t.fails.size()):
					print("FAIL ", path.get_file(), " ", t.fails[i])
	print("%d Tests, %d fehlgeschlagen" % [total, failed])
	quit(0 if failed == 0 else 1)
