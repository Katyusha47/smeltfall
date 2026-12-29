class_name DashState
extends PlayerState

var _time_left: float = 0.0


func enter() -> void:
	_time_left = player.movement_data.dash_duration
	player.is_dashing = true
	player.is_invulnerable = true
	var direction := player.get_dash_direction()
	player.velocity = direction * player.movement_data.dash_speed


func exit() -> void:
	player.is_dashing = false
	player.is_invulnerable = false


func physics_update(delta: float) -> void:
	_time_left -= delta
	player.move_and_slide()
	if _time_left <= 0.0:
		if player.is_on_floor():
			machine.transition_to(&"ground")
		else:
			machine.transition_to(&"air")
