class_name CameraRig
extends Node3D

const SHAKE_DECAY := 1.8
const SHAKE_MAX_OFFSET := 0.12
const SHAKE_MAX_ANGLE_DEGREES := 3.0

@export var eye_height: float = 1.6
@export var pitch_min_degrees: float = -89.0
@export var pitch_max_degrees: float = 89.0

var target: Node3D
var yaw: float = 0.0
var pitch: float = 0.0
var shake_trauma: float = 0.0

var _shake_offset: Vector3 = Vector3.ZERO
var _shake_angle: Vector3 = Vector3.ZERO

@onready var camera: Camera3D = $Camera3D


func _enter_tree() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _ready() -> void:
	GameSettings.ensure_loaded()
	GameSettings.apply_to_camera(camera)
	_apply_rotation()
	snap_to_target()


func _process(delta: float) -> void:
	GameSettings.apply_to_camera(camera)
	_follow_target()
	_update_shake(delta)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var motion := event as InputEventMouseMotion
		apply_look(motion.screen_relative)


func set_target(node: Node3D) -> void:
	target = node


func snap_to_target() -> void:
	if target != null:
		global_position = target.global_position + Vector3.UP * eye_height


func apply_look(relative: Vector2) -> void:
	if relative == Vector2.ZERO:
		return
	var sensitivity := GameSettings.mouse_sensitivity
	yaw -= relative.x * sensitivity
	pitch = clampf(
		pitch - relative.y * sensitivity,
		deg_to_rad(pitch_min_degrees),
		deg_to_rad(pitch_max_degrees)
	)
	_apply_rotation()


func add_shake(amount: float) -> void:
	if amount <= 0.0:
		return
	shake_trauma = clampf(shake_trauma + amount, 0.0, 1.0)


func reset_look(new_yaw: float, new_pitch: float) -> void:
	yaw = new_yaw
	pitch = clampf(new_pitch, deg_to_rad(pitch_min_degrees), deg_to_rad(pitch_max_degrees))
	shake_trauma = 0.0
	_shake_offset = Vector3.ZERO
	_shake_angle = Vector3.ZERO
	_apply_rotation()


func _update_shake(delta: float) -> void:
	if shake_trauma > 0.0:
		shake_trauma = maxf(shake_trauma - SHAKE_DECAY * delta, 0.0)
	var strength := shake_trauma * shake_trauma * GameSettings.screen_shake
	if strength <= 0.0001:
		_shake_offset = Vector3.ZERO
		_shake_angle = Vector3.ZERO
	else:
		_shake_offset = (
			Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), 0.0)
			* SHAKE_MAX_OFFSET
			* strength
		)
		_shake_angle = (
			Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-1.0, 1.0))
			* deg_to_rad(SHAKE_MAX_ANGLE_DEGREES)
			* strength
		)
	_apply_camera()


func _follow_target() -> void:
	if target == null:
		return
	global_position = (target.get_global_transform_interpolated().origin + Vector3.UP * eye_height)


func _apply_rotation() -> void:
	rotation = Vector3(0.0, yaw, 0.0)
	_apply_camera()


func _apply_camera() -> void:
	if camera == null:
		return
	camera.rotation = Vector3(pitch, 0.0, 0.0) + _shake_angle
	camera.position = _shake_offset
