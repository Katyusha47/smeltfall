class_name Weapon
extends Node3D

@export var weapon_data: WeaponData
@export var slot: int = 1

var holder: Node3D
var player: Player
var is_equipped: bool = false


func _ready() -> void:
	set_physics_process(true)


func setup(p_holder: Node3D, p_player: Player) -> void:
	holder = p_holder
	player = p_player
	_on_setup()


func equip() -> void:
	is_equipped = true
	visible = true
	_on_equip()


func holster() -> void:
	cancel_input()
	is_equipped = false
	visible = false
	_on_holster()


func cancel_input() -> void:
	pass


func primary_pressed() -> void:
	pass


func primary_released() -> void:
	pass


func alt_pressed() -> void:
	pass


func alt_released() -> void:
	pass


func try_parry(_info: DamageInfo) -> bool:
	return false


func _physics_process(delta: float) -> void:
	if player == null:
		return
	physics_update(delta)


func _on_setup() -> void:
	pass


func _on_equip() -> void:
	pass


func _on_holster() -> void:
	pass


func physics_update(_delta: float) -> void:
	pass


static func apply_spread(
	direction: Vector3, spread_degrees: float, rng: RandomNumberGenerator
) -> Vector3:
	var flat := direction.normalized()
	if spread_degrees <= 0.0:
		return flat
	var up := Vector3.UP
	if absf(flat.dot(up)) > 0.99:
		up = Vector3.RIGHT
	var basis := Basis.looking_at(flat, up)
	var angle := deg_to_rad(spread_degrees) * sqrt(rng.randf())
	var rotation := rng.randf() * TAU
	var local := Vector3(sin(angle) * cos(rotation), sin(angle) * sin(rotation), -cos(angle))
	return (basis * local).normalized()
