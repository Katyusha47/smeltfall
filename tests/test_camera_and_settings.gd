extends GutTest

const PLAYER_SCENE := preload("res://game/player/player.tscn")


func before_each() -> void:
	GameSettings.reset_to_defaults()


func after_each() -> void:
	GameSettings.reset_to_defaults()


func _make_box(center: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	body.position = center
	add_child_autofree(body)
	return body


func _make_floor() -> StaticBody3D:
	return _make_box(Vector3(0.0, -0.5, 0.0), Vector3(40.0, 1.0, 40.0))


func _spawn_player(position: Vector3 = Vector3(0.0, 0.2, 0.0)) -> Player:
	var player: Player = PLAYER_SCENE.instantiate()
	player.capture_mouse = false
	player.position = position
	add_child_autofree(player)
	return player


func _settle_on_floor(player: Player) -> void:
	for i: int in 90:
		await wait_physics_frames(1)
		if player.is_on_floor() and player.state_machine.current_state_name() == &"ground":
			return
	fail_test("Player did not settle on the floor")


func _spawn_on_floor() -> Player:
	_make_floor()
	var player := _spawn_player()
	await _settle_on_floor(player)
	return player


func test_camera_rig_follows_and_resets_interpolation() -> void:
	var player := await _spawn_on_floor()
	var rig := player.head
	assert_true(rig.top_level)
	assert_eq(rig.physics_interpolation_mode, Node.PHYSICS_INTERPOLATION_MODE_OFF)
	assert_almost_eq(rig.global_position.x, player.global_position.x, 0.05)
	assert_almost_eq(rig.global_position.y, player.global_position.y + rig.eye_height, 0.05)
	assert_almost_eq(rig.global_position.z, player.global_position.z, 0.05)
	player.teleport_to(Vector3(3.0, 0.2, -2.0))
	var expected := Vector3(3.0, 0.2 + rig.eye_height, -2.0)
	assert_almost_eq(rig.global_position.x, expected.x, 0.001)
	assert_almost_eq(rig.global_position.y, expected.y, 0.001)
	assert_almost_eq(rig.global_position.z, expected.z, 0.001)


func test_game_settings_clamp_fov_and_sensitivity() -> void:
	GameSettings.set_fov(60.0)
	assert_eq(GameSettings.fov, 90.0)
	GameSettings.set_fov(150.0)
	assert_eq(GameSettings.fov, 120.0)
	GameSettings.set_fov(110.0)
	assert_eq(GameSettings.fov, 110.0)
	GameSettings.set_mouse_sensitivity(0.0)
	assert_eq(GameSettings.mouse_sensitivity, GameSettings.MIN_MOUSE_SENSITIVITY)
	GameSettings.set_mouse_sensitivity(1.0)
	assert_eq(GameSettings.mouse_sensitivity, GameSettings.MAX_MOUSE_SENSITIVITY)
	GameSettings.set_mouse_sensitivity(0.004)
	assert_eq(GameSettings.mouse_sensitivity, 0.004)
	var player := await _spawn_on_floor()
	var camera := player.head.camera
	GameSettings.set_fov(112.0)
	await wait_process_frames(1)
	assert_almost_eq(camera.fov, 112.0, 0.001)
	assert_eq(camera.keep_aspect, Camera3D.KEEP_WIDTH)


func test_mouse_look_uses_screen_relative_sensitivity() -> void:
	var player := await _spawn_on_floor()
	var rig := player.head
	GameSettings.set_mouse_sensitivity(0.0025)
	rig.apply_look(Vector2(100.0, -50.0))
	assert_almost_eq(rig.yaw, -0.25, 0.0001)
	assert_almost_eq(rig.pitch, 0.125, 0.0001)
	await wait_process_frames(1)
	assert_almost_eq(rig.camera.rotation.x, 0.125, 0.0001)
	rig.apply_look(Vector2(0.0, -1000000.0))
	assert_almost_eq(rig.pitch, deg_to_rad(rig.pitch_max_degrees), 0.0001)
	rig.apply_look(Vector2(0.0, 1000000.0))
	assert_almost_eq(rig.pitch, deg_to_rad(rig.pitch_min_degrees), 0.0001)


func test_settings_save_and_load_round_trip() -> void:
	var path := "user://test_smeltfall_settings.cfg"
	GameSettings.set_fov(116.0)
	GameSettings.set_mouse_sensitivity(0.004)
	assert_eq(GameSettings.save_to_file(path), OK)
	GameSettings.reset_to_defaults()
	assert_eq(GameSettings.fov, GameSettings.DEFAULT_FOV)
	GameSettings.load_from_file(path)
	assert_almost_eq(GameSettings.fov, 116.0, 0.001)
	assert_almost_eq(GameSettings.mouse_sensitivity, 0.004, 0.000001)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func test_motor_math_helpers() -> void:
	assert_almost_eq(PlayerMotor.jump_velocity(30.0, 1.6), sqrt(96.0), 0.0001)
	assert_almost_eq(PlayerMotor.apply_gravity(10.0, 30.0, 0.5), -5.0, 0.0001)
	var capped := PlayerMotor.air_accelerate(
		Vector3(0.0, 0.0, -12.0), Vector3(0.0, 0.0, -1.0), 12.0, 30.0, 0.1
	)
	assert_almost_eq(capped.distance_to(Vector3(0.0, 0.0, -12.0)), 0.0, 0.0001)
	var accelerated := PlayerMotor.air_accelerate(
		Vector3.ZERO, Vector3(0.0, 0.0, -1.0), 12.0, 30.0, 0.1
	)
	assert_almost_eq(accelerated.distance_to(Vector3(0.0, 0.0, -3.0)), 0.0, 0.0001)
