class_name SlideState
extends PlayerState


func enter() -> void:
	var movement := player.movement_data
	var direction := player.get_slide_direction()
	var speed := maxf(player.get_horizontal_speed(), movement.slide_min_speed)
	player.velocity = Vector3(direction.x, 0.0, direction.z) * speed


func physics_update(_delta: float) -> void:
	if try_start_dash():
		return
	if player.has_buffered_jump():
		player.consume_jump_buffer()
		player.consume_coyote()
		player.velocity.y = player.get_jump_velocity()
		machine.transition_to(&"air")
		player.move_and_slide()
		return
	player.velocity.y = 0.0
	player.move_and_slide()
	if not player.is_on_floor():
		machine.transition_to(&"air")
		return
	if not Input.is_action_pressed(&"slide"):
		machine.transition_to(&"ground")
