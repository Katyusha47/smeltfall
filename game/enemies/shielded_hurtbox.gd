class_name ShieldedHurtbox
extends Hurtbox

var shield_angle_degrees: float = 100.0
var shield_multiplier: float = 0.2
var shield_pierce_power: int = 5


func receive(info: DamageInfo) -> float:
	if info == null or info.amount <= 0.0:
		return 0.0
	if entity != null and info.power < shield_pierce_power and shield_angle_degrees > 0.0:
		if _hits_front_shield(info):
			var blocked := DamageInfo.new()
			blocked.amount = info.amount * shield_multiplier
			blocked.power = info.power
			blocked.source = info.source
			blocked.weapon_id = info.weapon_id
			blocked.position = info.position
			blocked.direction = info.direction
			blocked.is_parry = info.is_parry
			blocked.is_parryable = info.is_parryable
			return super.receive(blocked)
	return super.receive(info)


func _hits_front_shield(info: DamageInfo) -> bool:
	var owner_node := entity as Node3D
	if owner_node == null:
		return false
	var forward := -owner_node.global_transform.basis.z
	forward.y = 0.0
	if forward.length_squared() <= 0.0001:
		return false
	forward = forward.normalized()
	var incoming := info.direction
	incoming.y = 0.0
	if incoming.length_squared() <= 0.0001:
		return false
	var from_attacker := -incoming.normalized()
	var min_dot := cos(deg_to_rad(shield_angle_degrees * 0.5))
	return forward.dot(from_attacker) >= min_dot
