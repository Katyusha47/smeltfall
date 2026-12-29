extends GutTest

const PLAYER_SCENE := preload("res://game/player/player.tscn")
const DASH_TICKS: int = 10

var _player: Player


func before_each() -> void:
	GameSettings.reset_to_defaults()
	_release_movement_actions()
	_player = null


func after_each() -> void:
	_release_movement_actions()
	GameSettings.reset_to_defaults()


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


func _wait_until_airborne(player: Player) -> void:
	for i: int in 60:
		await wait_physics_frames(1)
		if not player.is_on_floor():
			return
	fail_test("Player did not leave the ledge")


func test_player_scene_matches_architecture() -> void:
	var player := _spawn_player()
	await wait_physics_frames(1)
	assert_not_null(player.get_node_or_null("CollisionShape3D"))
	assert_not_null(player.get_node_or_null("Head"))
	var camera := player.get_node_or_null("Head/Camera3D") as Camera3D
	assert_not_null(camera)
	assert_true(camera.current)
	assert_not_null(player.get_node_or_null("Head/Camera3D/WeaponHolder"))
	assert_not_null(player.get_node_or_null("Head/Camera3D/MeleeRay"))
	var machine := player.get_node_or_null("StateMachine") as StateMachine
	assert_not_null(machine)
	for state_name: StringName in [&"ground", &"air", &"slide", &"dash", &"slam"]:
		assert_true(machine.states.has(state_name), "Missing state: %s" % state_name)
	assert_not_null(player.get_node_or_null("StaminaComponent"))
	assert_not_null(player.movement_data)


func test_movement_data_matches_gdd_start_values() -> void:
	var data := load("res://data/player_movement.tres") as PlayerMovementData
	assert_not_null(data)
	assert_eq(data.walk_speed, 6.0)
	assert_eq(data.run_speed, 12.0)
	assert_eq(data.ground_accel, 90.0)
	assert_eq(data.air_accel, 30.0)
	assert_eq(data.gravity, 30.0)
	assert_eq(data.jump_height, 1.6)
	assert_eq(data.coyote_time, 0.1)
	assert_eq(data.jump_buffer_time, 0.1)
	assert_eq(data.dash_speed, 30.0)
	assert_eq(data.dash_duration, 0.15)
	assert_eq(data.dash_stamina_cost, 1.0)
	assert_eq(data.max_stamina, 3.0)
	assert_eq(data.stamina_regen, 0.7)
	assert_eq(data.slide_min_speed, 16.0)
	assert_eq(data.slam_speed, 45.0)
	assert_eq(data.max_wall_jumps, 3)


func test_test_arena_contains_player_with_current_camera() -> void:
	var arena_scene: PackedScene = load("res://game/levels/test_arena.tscn")
	var arena := arena_scene.instantiate()
	add_child_autofree(arena)
	await wait_physics_frames(1)
	var player := arena.get_node_or_null("Player") as Player
	assert_not_null(player)
	var camera := player.get_node_or_null("Head/Camera3D") as Camera3D
	assert_not_null(camera)
	assert_true(camera.current)
	var spawn := arena.get_node_or_null("PlayerSpawn") as Marker3D
	assert_not_null(spawn)
	assert_almost_eq(player.global_position.x, spawn.global_position.x, 0.01)
	assert_almost_eq(player.global_position.z, spawn.global_position.z, 0.01)


func test_stamina_spends_and_refills_in_bars() -> void:
	var stamina := StaminaComponent.new()
	stamina.max_stamina = 3.0
	stamina.regen_rate = 0.7
	add_child_autofree(stamina)
	assert_almost_eq(stamina.current, 3.0, 0.001)
	assert_true(stamina.spend(1.0))
	assert_true(stamina.spend(1.0))
	assert_true(stamina.spend(1.0))
	assert_almost_eq(stamina.current, 0.0, 0.001)
	assert_false(stamina.spend(1.0))
	stamina.refill(1.0)
	assert_almost_eq(stamina.current, 0.7, 0.001)
	stamina.refill(10.0)
	assert_almost_eq(stamina.current, 3.0, 0.001)


func test_ground_movement_accelerates_and_stops() -> void:
	var player := await _spawn_on_floor()
	Input.action_press(&"move_forward")
	await wait_physics_frames(2)
	assert_lt(player.velocity.z, 0.0)
	assert_lt(player.get_horizontal_speed(), 6.0)
	await wait_physics_frames(12)
	assert_almost_eq(player.get_horizontal_speed(), 6.0, 0.1)
	assert_almost_eq(player.velocity.z, -6.0, 0.1)
	Input.action_release(&"move_forward")
	await wait_physics_frames(12)
	assert_almost_eq(player.get_horizontal_speed(), 0.0, 0.1)


func test_air_movement_uses_air_acceleration() -> void:
	_make_floor()
	var player := _spawn_player(Vector3(0.0, 12.0, 0.0))
	await wait_physics_frames(1)
	Input.action_press(&"move_forward")
	await wait_physics_frames(10)
	Input.action_release(&"move_forward")
	assert_eq(player.state_machine.current_state_name(), &"air")
	assert_gt(player.get_horizontal_speed(), 4.0)
	assert_lt(player.get_horizontal_speed(), 7.0)


func test_jump_reaches_gdd_height_and_lands() -> void:
	var player := await _spawn_on_floor()
	var floor_y := player.global_position.y
	player.buffer_jump()
	await wait_physics_frames(1)
	assert_eq(player.state_machine.current_state_name(), &"air")
	assert_gt(player.velocity.y, 0.0)
	var max_y := player.global_position.y
	for i: int in 60:
		await wait_physics_frames(1)
		max_y = maxf(max_y, player.global_position.y)
		if player.state_machine.current_state_name() == &"ground":
			break
	assert_almost_eq(max_y - floor_y, 1.6, 0.12)
	assert_eq(player.state_machine.current_state_name(), &"ground")


func test_coyote_jump_works_inside_window() -> void:
	_make_floor()
	_make_box(Vector3(0.0, 2.0, 0.0), Vector3(2.0, 4.0, 2.0))
	var player := _spawn_player(Vector3(0.0, 4.05, 0.0))
	await _settle_on_floor(player)
	Input.action_press(&"move_right")
	await _wait_until_airborne(player)
	Input.action_release(&"move_right")
	assert_eq(player.state_machine.current_state_name(), &"air")
	player.buffer_jump()
	await wait_physics_frames(2)
	assert_eq(player.state_machine.current_state_name(), &"air")
	assert_gt(player.velocity.y, 0.0)


func test_coyote_jump_fails_after_window() -> void:
	_make_floor()
	_make_box(Vector3(0.0, 2.0, 0.0), Vector3(2.0, 4.0, 2.0))
	var player := _spawn_player(Vector3(0.0, 4.05, 0.0))
	await _settle_on_floor(player)
	Input.action_press(&"move_right")
	await _wait_until_airborne(player)
	Input.action_release(&"move_right")
	await wait_physics_frames(7)
	player.buffer_jump()
	await wait_physics_frames(2)
	assert_eq(player.state_machine.current_state_name(), &"air")
	assert_lt(player.velocity.y, 0.0)


func test_buffered_jump_triggers_on_landing() -> void:
	var player := await _spawn_on_floor()
	player.teleport_to(Vector3(0.0, 1.2, 0.0))
	var buffered := false
	for i: int in 90:
		await wait_physics_frames(1)
		if not buffered and player.global_position.y <= 0.4 and player.velocity.y < 0.0:
			player.buffer_jump()
			buffered = true
		elif buffered and player.velocity.y > 0.0:
			break
	assert_true(buffered)
	assert_eq(player.state_machine.current_state_name(), &"air")
	assert_gt(player.velocity.y, 0.0)


func test_jump_buffer_expires_in_air() -> void:
	var player := await _spawn_on_floor()
	player.teleport_to(Vector3(0.0, 4.0, 0.0))
	player.buffer_jump()
	await wait_physics_frames(8)
	assert_false(player.has_buffered_jump())
	for i: int in 90:
		await wait_physics_frames(1)
		if player.state_machine.current_state_name() == &"ground":
			break
	assert_eq(player.state_machine.current_state_name(), &"ground")
	assert_almost_eq(player.velocity.y, 0.0, 0.01)


func test_dash_costs_stamina_and_grants_invulnerability() -> void:
	var player := await _spawn_on_floor()
	assert_almost_eq(player.stamina.current, 3.0, 0.001)
	player.request_dash()
	await wait_physics_frames(1)
	assert_eq(player.state_machine.current_state_name(), &"dash")
	assert_true(player.is_dashing)
	assert_true(player.is_invulnerable)
	assert_almost_eq(player.stamina.current, 2.0, 0.05)
	assert_almost_eq(player.get_horizontal_speed(), 30.0, 0.5)
	await wait_physics_frames(4)
	assert_eq(player.state_machine.current_state_name(), &"dash")
	assert_true(player.is_invulnerable)
	assert_almost_eq(player.get_horizontal_speed(), 30.0, 0.5)
	await wait_physics_frames(DASH_TICKS - 4)
	assert_ne(player.state_machine.current_state_name(), &"dash")
	assert_false(player.is_dashing)
	assert_false(player.is_invulnerable)


func test_dash_fails_without_stamina() -> void:
	var player := await _spawn_on_floor()
	player.stamina.current = 0.5
	player.request_dash()
	await wait_physics_frames(1)
	assert_ne(player.state_machine.current_state_name(), &"dash")
	assert_false(player.is_invulnerable)
	assert_true(player.stamina.current >= 0.5)


func test_slide_keeps_entry_speed_with_minimum() -> void:
	var player := await _spawn_on_floor()
	Input.action_press(&"slide")
	player.velocity = Vector3(0.0, 0.0, -20.0)
	player.state_machine.transition_to(&"slide")
	await wait_physics_frames(1)
	assert_eq(player.state_machine.current_state_name(), &"slide")
	assert_almost_eq(player.get_horizontal_speed(), 20.0, 0.1)
	await wait_physics_frames(15)
	assert_eq(player.state_machine.current_state_name(), &"slide")
	assert_almost_eq(player.get_horizontal_speed(), 20.0, 0.2)
	Input.action_release(&"slide")
	await wait_physics_frames(2)
	assert_eq(player.state_machine.current_state_name(), &"ground")


func test_slide_uses_minimum_speed_and_keeps_it_on_jump() -> void:
	var player := await _spawn_on_floor()
	Input.action_press(&"slide")
	player.velocity = Vector3(0.0, 0.0, -5.0)
	player.state_machine.transition_to(&"slide")
	await wait_physics_frames(2)
	assert_eq(player.state_machine.current_state_name(), &"slide")
	assert_almost_eq(player.get_horizontal_speed(), 16.0, 0.1)
	player.buffer_jump()
	await wait_physics_frames(2)
	Input.action_release(&"slide")
	assert_eq(player.state_machine.current_state_name(), &"air")
	assert_gt(player.velocity.y, 0.0)
	assert_almost_eq(player.get_horizontal_speed(), 16.0, 0.2)


func test_air_slide_input_starts_ground_slam() -> void:
	var player := await _spawn_on_floor()
	player.teleport_to(Vector3(0.0, 5.0, 0.0))
	await wait_physics_frames(1)
	assert_eq(player.state_machine.current_state_name(), &"air")
	player.request_slide()
	await wait_physics_frames(2)
	assert_eq(player.state_machine.current_state_name(), &"slam")
	assert_almost_eq(player.velocity.y, -45.0, 0.01)
	assert_almost_eq(player.get_horizontal_speed(), 0.0, 0.001)
	await wait_physics_frames(2)
	assert_eq(player.state_machine.current_state_name(), &"slam")
	assert_almost_eq(player.velocity.y, -45.0, 0.01)
	for i: int in 30:
		await wait_physics_frames(1)
		if player.state_machine.current_state_name() == &"ground":
			break
	assert_eq(player.state_machine.current_state_name(), &"ground")


func _place_in_air_near_wall(player: Player) -> void:
	player.global_position = Vector3(1.5, 2.5, 0.0)
	player.reset_physics_interpolation()
	player.velocity = Vector3(6.0, 0.0, 0.0)
	for i: int in 10:
		await wait_physics_frames(1)
		if player.is_on_wall():
			return
	fail_test("Player did not reach the wall")


func test_wall_jump_limit_and_landing_reset() -> void:
	_make_floor()
	_make_box(Vector3(2.25, 3.0, 0.0), Vector3(0.5, 6.0, 8.0))
	var player := await _spawn_on_floor()
	player.teleport_to(Vector3(1.5, 2.5, 0.0))
	for jump_index: int in 3:
		await _place_in_air_near_wall(player)
		player.buffer_jump()
		await wait_physics_frames(1)
		assert_eq(player.wall_jumps_used, jump_index + 1)
		assert_eq(player.state_machine.current_state_name(), &"air")
		assert_gt(player.velocity.y, 0.0)
		assert_lt(player.velocity.x, 0.0)
	await _place_in_air_near_wall(player)
	assert_eq(player.wall_jumps_used, 3)
	player.buffer_jump()
	await wait_physics_frames(2)
	assert_eq(player.wall_jumps_used, 3)
	assert_lt(player.velocity.y, 0.0)
	player.jump_buffer_timer = 0.0
	player.global_position = Vector3(0.0, 0.3, 0.0)
	player.reset_physics_interpolation()
	player.velocity = Vector3(0.0, -3.0, 0.0)
	for i: int in 30:
		await wait_physics_frames(1)
		if player.state_machine.current_state_name() == &"ground":
			break
	assert_eq(player.state_machine.current_state_name(), &"ground")
	assert_eq(player.wall_jumps_used, 0)


func test_input_actions_drive_jump_dash_and_slide() -> void:
	var player := await _spawn_on_floor()
	Input.action_press(&"jump")
	await wait_physics_frames(1)
	Input.action_release(&"jump")
	assert_eq(player.state_machine.current_state_name(), &"air")
	assert_gt(player.velocity.y, 0.0)
	player.teleport_to(Vector3(0.0, 0.2, 0.0))
	await _settle_on_floor(player)
	Input.action_press(&"dash")
	await wait_physics_frames(1)
	Input.action_release(&"dash")
	assert_eq(player.state_machine.current_state_name(), &"dash")
	assert_lt(player.stamina.current, 2.1)
	await wait_physics_frames(DASH_TICKS + 2)
	Input.action_press(&"slide")
	await wait_physics_frames(2)
	assert_eq(player.state_machine.current_state_name(), &"ground")
	Input.action_release(&"slide")
	Input.action_press(&"move_forward")
	Input.action_press(&"run")
	await wait_physics_frames(2)
	Input.action_press(&"slide")
	await wait_physics_frames(2)
	assert_eq(player.state_machine.current_state_name(), &"slide")
	Input.action_release(&"run")
	Input.action_release(&"move_forward")
	Input.action_release(&"slide")
	await wait_physics_frames(2)
	assert_eq(player.state_machine.current_state_name(), &"ground")
