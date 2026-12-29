class_name SlamState
extends PlayerState


func enter() -> void:
	player.velocity = Vector3(0.0, -player.movement_data.slam_speed, 0.0)


func physics_update(_delta: float) -> void:
	if try_start_dash():
		return
	player.velocity.x = 0.0
	player.velocity.z = 0.0
	player.velocity.y = -player.movement_data.slam_speed
	player.move_and_slide()
	if player.is_on_floor():
		machine.transition_to(&"ground")
