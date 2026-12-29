class_name PlayerMovementData
extends Resource

@export var walk_speed: float = 6.0
@export var run_speed: float = 12.0
@export var ground_accel: float = 90.0
@export var air_accel: float = 30.0
@export var gravity: float = 30.0
@export var jump_height: float = 1.6
@export var coyote_time: float = 0.1
@export var jump_buffer_time: float = 0.1
@export var dash_speed: float = 30.0
@export var dash_duration: float = 0.15
@export var dash_stamina_cost: float = 1.0
@export var max_stamina: float = 3.0
@export var stamina_regen: float = 0.7
@export var slide_min_speed: float = 16.0
@export var slam_speed: float = 45.0
@export var max_wall_jumps: int = 3
# Not fixed by GDD: enough push to clear the wall, then a short lockout before air control.
@export var wall_jump_push: float = 10.0
@export var wall_jump_lockout: float = 0.1
