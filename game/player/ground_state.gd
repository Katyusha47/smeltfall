class_name GroundState
extends PlayerState


func physics_update(delta: float) -> void:
	if try_start_dash():
		return
	var movement := player.movement_data
	var horizontal := PlayerMotor.ground_move(
		player.get_horizontal_velocity(),
		player.wish_direction,
		player.get_move_speed(),
		movement.ground_accel,
		delta
	)
	player.velocity.x = horizontal.x
	player.velocity.z = horizontal.z
	player.velocity.y = 0.0
	if player.has_buffered_jump() and player.can_coyote_jump():
		player.consume_jump_buffer()
		player.consume_coyote()
		player.velocity.y = player.get_jump_velocity()
		machine.transition_to(&"air")
		player.move_and_slide()
		return
	if player.slide_requested and player.is_running():
		machine.transition_to(&"slide")
		player.move_and_slide()
		return
	player.move_and_slide()
	if not player.is_on_floor():
		machine.transition_to(&"air")
