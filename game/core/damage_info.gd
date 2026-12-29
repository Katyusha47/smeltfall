class_name DamageInfo
extends RefCounted

var amount: float = 0.0
var power: int = 1
var source: Node
var weapon_id: StringName = &""
var position: Vector3 = Vector3.ZERO
var direction: Vector3 = Vector3.ZERO
var is_parry: bool = false
var is_parryable: bool = false


static func power_multiplier(power: int, armour: int) -> float:
	var difference := power - armour
	if difference >= 0:
		return 1.0
	if difference == -1:
		return 0.6
	return 0.25
