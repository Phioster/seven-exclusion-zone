extends TestCase

func test_portrait() -> void:
	assert_eq(ProjectSettings.get_setting("display/window/size/viewport_width"), 720)
	assert_eq(ProjectSettings.get_setting("display/window/size/viewport_height"), 1280)
	assert_eq(ProjectSettings.get_setting("display/window/handheld/orientation"), 1)

func test_name() -> void:
	assert_eq(ProjectSettings.get_setting("application/config/name"), "SEVEN")

func test_export_includes_data() -> void:
	var t := FileAccess.get_file_as_string("res://export_presets.cfg")
	assert_true(t.contains('include_filter="data/*.json,data/**/*.json"'))
	assert_true(t.contains('package/unique_name="org.phioster.sevenzone"'))

func test_main_scene_loads() -> void:
	var s: PackedScene = load(ProjectSettings.get_setting("application/run/main_scene"))
	assert_true(s != null)
	var n := spawn(s.instantiate())
	await frames(1)
	assert_true(n.is_inside_tree())

func test_pixel_art_is_not_blurred() -> void:
	assert_eq(ProjectSettings.get_setting("rendering/textures/canvas_textures/default_texture_filter"), 0)
