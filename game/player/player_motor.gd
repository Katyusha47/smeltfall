class_name PlayerMotor
extends RefCounted


static func ground_move(
	horizontal: Vector3,
	wish_direction: Vector3,
	max_speed: float,
	acceleration: float,
	delta: float
) -> Vector3:
	var target := wish_direction * max_speed
	return horizontal.move_toward(target, acceleration * delta)


static func air_accelerate(
	horizontal: Vector3,
	wish_direction: Vector3,
	max_speed: float,
	acceleration: float,
	delta: float
) -> Vector3:
	if wish_direction == Vector3.ZERO:
		return horizontal
	var current_speed := horizontal.dot(wish_direction)
	var add_speed := max_speed - current_speed
	if add_speed <= 0.0:
		return horizontal
	var accel_speed := minf(acceleration * delta, add_speed)
	return horizontal + wish_direction * accel_speed


static func apply_gravity(vertical_speed: float, gravity: float, delta: float) -> float:
	return vertical_speed - gravity * delta


static func jump_velocity(gravity: float, jump_height: float) -> float:
	return sqrt(2.0 * gravity * jump_height)
