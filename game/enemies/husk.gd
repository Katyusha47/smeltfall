class_name Husk
extends Enemy

const ATTACK_REACH_SLACK := 0.4


func _ready() -> void:
	super._ready()


func _enter_state(new_state: StringName) -> void:
	match new_state:
		&"telegraph":
			_set_body_color(enemy_data.tell_color)
			_play_sfx(&"sfx_husk_tell", _center())
		&"attack", &"recover", &"chase", &"idle", &"stagger":
			_reset_body_color()


func _perform_attack() -> void:
	_play_sfx(&"sfx_husk_attack", _center())
	if not _target_alive():
		return
	if _flat_distance_to_target() > enemy_data.attack_range + ATTACK_REACH_SLACK:
		return
	var flat := _flat_to_target()
	var info := DamageInfo.new()
	info.amount = enemy_data.attack_damage
	info.power = enemy_data.attack_power
	info.source = self
	info.weapon_id = &"husk_melee"
	info.position = target.hurtbox.get_center()
	info.direction = flat.normalized() if flat.length_squared() > 0.001 else Vector3.FORWARD
	info.is_parryable = true
	target.hurtbox.receive(info)
