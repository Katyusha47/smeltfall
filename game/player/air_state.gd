class_name AirState
extends PlayerState


func physics_update(delta: float) -> void:
	if try_start_dash():
		return
	var movement := player.movement_data
	if player.has_buffered_jump():
		if player.can_coyote_jump():
			player.consume_jump_buffer()
			player.consume_coyote()
			player.velocity.y = player.get_jump_velocity()
		elif player.can_wall_jump():
			_perform_wall_jump()
	if player.wall_jump_lockout_timer <= 0.0:
		var horizontal := PlayerMotor.air_accelerate(
			player.get_horizontal_velocity(),
			player.wish_direction,
			player.get_move_speed(),
			movement.air_accel,
			delta
		)
		player.velocity.x = horizontal.x
		player.velocity.z = horizontal.z
	player.velocity.y = PlayerMotor.apply_gravity(player.velocity.y, movement.gravity, delta)
	if player.slide_requested:
		machine.transition_to(&"slam")
		player.move_and_slide()
		return
	player.move_and_slide()
	if player.is_on_floor():
		machine.transition_to(&"ground")


func _perform_wall_jump() -> void:
	var movement := player.movement_data
	var normal := player.get_wall_normal()
	var flat_normal := Vector3(normal.x, 0.0, normal.z)
	if flat_normal.length_squared() <= 0.0:
		return
	flat_normal = flat_normal.normalized()
	player.consume_jump_buffer()
	player.wall_jumps_used += 1
	player.wall_jump_lockout_timer = movement.wall_jump_lockout
	player.velocity.y = player.get_jump_velocity()
	player.velocity.x = flat_normal.x * movement.wall_jump_push
	player.velocity.z = flat_normal.z * movement.wall_jump_push
