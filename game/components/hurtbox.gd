class_name Hurtbox
extends Area3D

signal damaged(info: DamageInfo, dealt: float)

@export var armour: int = 1

var health: HealthComponent
var entity: Node
var invulnerable: bool = false


func setup(p_health: HealthComponent, p_armour: int, p_entity: Node = null) -> void:
	health = p_health
	armour = p_armour
	entity = p_entity


func get_center() -> Vector3:
	return global_position


func receive(info: DamageInfo) -> float:
	if info == null or info.amount <= 0.0:
		return 0.0
	if health == null or health.is_dead or invulnerable:
		return 0.0
	if entity != null and entity.has_method(&"is_invulnerable_now"):
		if bool(entity.call(&"is_invulnerable_now")):
			return 0.0
	var multiplier := DamageInfo.power_multiplier(info.power, armour)
	var dealt := health.take_damage(info.amount * multiplier)
	damaged.emit(info, dealt)
	return dealt
