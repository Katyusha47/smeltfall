extends GutTest

const PLAYER_SCENE := preload("res://game/player/player.tscn")


func before_each() -> void:
	_release_movement_actions()


func after_each() -> void:
	_release_movement_actions()


func _release_movement_actions() -> void:
	for action: StringName in [
		&"move_forward",
		&"move_back",
		&"move_left",
		&"move_right",
		&"jump",
		&"run",
		&"dash",
		&"slide",
	]:
		Input.action_release(action)


func _make_floor() -> StaticBody3D:
	var body := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(40.0, 1.0, 40.0)
	collision.shape = shape
	body.add_child(collision)
	body.position = Vector3(0.0, -0.5, 0.0)
	add_child_autofree(body)
	return body


func _spawn_on_floor() -> Player:
	_make_floor()
	var player: Player = PLAYER_SCENE.instantiate()
	player.capture_mouse = false
	player.position = Vector3(0.0, 0.2, 0.0)
	add_child_autofree(player)
	for i: int in 90:
		await wait_physics_frames(1)
		if player.is_on_floor() and player.state_machine.current_state_name() == &"ground":
			return player
	fail_test("Player did not settle on the floor")
	return player


func test_walk_is_default_and_run_reaches_run_speed() -> void:
	var player := await _spawn_on_floor()
	Input.action_press(&"move_forward")
	await wait_physics_frames(12)
	assert_false(player.is_running())
	assert_almost_eq(player.get_horizontal_speed(), 6.0, 0.1)
	Input.action_press(&"run")
	await wait_physics_frames(12)
	assert_true(player.is_running())
	assert_almost_eq(player.get_horizontal_speed(), 12.0, 0.1)
	Input.action_release(&"run")
	await wait_physics_frames(12)
	assert_almost_eq(player.get_horizontal_speed(), 6.0, 0.1)
	Input.action_release(&"move_forward")
	await wait_physics_frames(12)
	assert_almost_eq(player.get_horizontal_speed(), 0.0, 0.1)


func test_shift_does_not_dash() -> void:
	var player := await _spawn_on_floor()
	Input.action_press(&"run")
	Input.action_press(&"move_forward")
	await wait_physics_frames(6)
	assert_ne(player.state_machine.current_state_name(), &"dash")
	assert_almost_eq(player.stamina.current, 3.0, 0.001)
	assert_true(player.is_running())


func test_ctrl_without_running_does_not_slide() -> void:
	var player := await _spawn_on_floor()
	Input.action_press(&"move_forward")
	await wait_physics_frames(12)
	Input.action_press(&"slide")
	await wait_physics_frames(3)
	assert_eq(player.state_machine.current_state_name(), &"ground")
	Input.action_release(&"slide")
	Input.action_release(&"move_forward")


func test_ctrl_while_running_starts_slide() -> void:
	var player := await _spawn_on_floor()
	Input.action_press(&"move_forward")
	Input.action_press(&"run")
	await wait_physics_frames(12)
	Input.action_press(&"slide")
	await wait_physics_frames(2)
	assert_eq(player.state_machine.current_state_name(), &"slide")
	assert_gte(player.get_horizontal_speed(), 16.0 - 0.1)
	Input.action_release(&"slide")
	Input.action_release(&"run")
	Input.action_release(&"move_forward")
	await wait_physics_frames(2)
	assert_eq(player.state_machine.current_state_name(), &"ground")


func test_ctrl_in_air_still_ground_slams_without_running() -> void:
	var player := await _spawn_on_floor()
	player.teleport_to(Vector3(0.0, 5.0, 0.0))
	await wait_physics_frames(1)
	assert_eq(player.state_machine.current_state_name(), &"air")
	Input.action_press(&"slide")
	await wait_physics_frames(2)
	assert_eq(player.state_machine.current_state_name(), &"slam")
	Input.action_release(&"slide")
