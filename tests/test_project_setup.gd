extends GutTest

const EXPECTED_ACTIONS: Array[StringName] = [
	&"move_forward",
	&"move_back",
	&"move_left",
	&"move_right",
	&"jump",
	&"run",
	&"dash",
	&"slide",
	&"fire",
	&"alt_fire",
	&"melee",
	&"weapon_1",
	&"weapon_2",
	&"weapon_3",
	&"weapon_4",
	&"weapon_next",
	&"weapon_prev",
	&"restart_checkpoint",
]

const EXPECTED_LAYERS: Array[String] = [
	"world",
	"player_body",
	"enemy_body",
	"player_hurtbox",
	"enemy_hurtbox",
	"pickup",
	"trigger",
]


func test_display_settings_match_art_style() -> void:
	assert_eq(ProjectSettings.get_setting("display/window/size/viewport_width"), 1366)
	assert_eq(ProjectSettings.get_setting("display/window/size/viewport_height"), 768)
	assert_eq(ProjectSettings.get_setting("display/window/size/window_width_override"), 1366)
	assert_eq(ProjectSettings.get_setting("display/window/size/window_height_override"), 768)
	assert_eq(ProjectSettings.get_setting("display/window/stretch/mode"), "viewport")
	assert_eq(ProjectSettings.get_setting("display/window/stretch/aspect"), "keep")
	assert_eq(ProjectSettings.get_setting("display/window/stretch/scale_mode"), "integer")


func test_rendering_settings_match_art_style() -> void:
	var filter_path := "rendering/textures/canvas_textures/default_texture_filter"
	assert_eq(ProjectSettings.get_setting(filter_path), 0)
	assert_eq(ProjectSettings.get_setting("rendering/anti_aliasing/quality/msaa_2d"), 0)
	assert_eq(ProjectSettings.get_setting("rendering/anti_aliasing/quality/msaa_3d"), 0)
	assert_eq(ProjectSettings.get_setting("rendering/anti_aliasing/quality/screen_space_aa"), 0)
	assert_false(ProjectSettings.get_setting("rendering/anti_aliasing/quality/use_taa"))


func test_physics_settings_match_architecture() -> void:
	assert_eq(ProjectSettings.get_setting("physics/common/physics_ticks_per_second"), 60)
	assert_true(ProjectSettings.get_setting("physics/common/physics_interpolation"))


func test_input_actions_exist() -> void:
	for action: StringName in EXPECTED_ACTIONS:
		assert_true(InputMap.has_action(action), "Missing input action: %s" % action)


func test_movement_keys_match_controls() -> void:
	var expected_keys: Dictionary[StringName, Array] = {
		&"move_forward": [KEY_W, KEY_UP],
		&"move_back": [KEY_S, KEY_DOWN],
		&"move_left": [KEY_A, KEY_LEFT],
		&"move_right": [KEY_D, KEY_RIGHT],
		&"jump": [KEY_SPACE],
		&"run": [KEY_SHIFT],
		&"dash": [KEY_Q],
		&"slide": [KEY_CTRL],
	}
	for action: StringName in expected_keys:
		var codes: Array[int] = []
		for event: InputEvent in InputMap.action_get_events(action):
			var key := event as InputEventKey
			if key != null:
				codes.append(key.physical_keycode)
		for keycode: int in expected_keys[action]:
			assert_has(codes, keycode, "Action %s missing key %d" % [action, keycode])
	var shift_event := InputEventKey.new()
	shift_event.physical_keycode = KEY_SHIFT
	shift_event.pressed = true
	assert_true(InputMap.event_is_action(shift_event, &"run", false))
	assert_false(InputMap.event_is_action(shift_event, &"dash", false))
	var forward_event := InputEventKey.new()
	forward_event.physical_keycode = KEY_W
	forward_event.shift_pressed = true
	forward_event.pressed = true
	assert_true(InputMap.event_is_action(forward_event, &"move_forward", false))


func test_collision_layers_are_named() -> void:
	for i in EXPECTED_LAYERS.size():
		var path := "layer_names/3d_physics/layer_%d" % (i + 1)
		assert_eq(ProjectSettings.get_setting(path), EXPECTED_LAYERS[i], path)


func test_test_arena_loads_as_main_scene() -> void:
	assert_eq(
		ProjectSettings.get_setting("application/run/main_scene"),
		"res://game/levels/test_arena.tscn"
	)
	var scene: PackedScene = load("res://game/levels/test_arena.tscn")
	assert_not_null(scene)
	var arena: Node = scene.instantiate()
	add_child_autofree(arena)
	assert_not_null(arena.get_node_or_null("World"))
	assert_not_null(arena.get_node_or_null("PlayerSpawn"))
