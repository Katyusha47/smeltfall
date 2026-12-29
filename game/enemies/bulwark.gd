class_name Bulwark
extends Enemy

const CHARGE_HIT_RANGE := 2.0

var _charge_direction: Vector3 = Vector3.FORWARD
var _charge_hit: bool = false


func _ready() -> void:
	super._ready()
	if hurtbox is ShieldedHurtbox:
		var shielded := hurtbox as ShieldedHurtbox
		shielded.shield_angle_degrees = enemy_data.front_shield_angle_degrees
		shielded.shield_multiplier = enemy_data.front_shield_multiplier
		shielded.shield_pierce_power = enemy_data.front_shield_pierce_power


func _enter_state(new_state: StringName) -> void:
	match new_state:
		&"telegraph":
			_face_target()
			_charge_direction = -global_transform.basis.z
			_charge_direction.y = 0.0
			if _charge_direction.length_squared() > 0.0001:
				_charge_direction = _charge_direction.normalized()
			else:
				_charge_direction = Vector3.FORWARD
			_charge_hit = false
			_set_body_color(enemy_data.tell_color)
			_play_sfx(&"sfx_husk_tell", _center())
		&"attack":
			state_timer = enemy_data.charge_duration
			_reset_body_color()
			_play_sfx(&"sfx_husk_attack", _center())
		&"recover", &"chase", &"idle", &"stagger":
			_reset_body_color()


func _tick_chase(delta: float) -> void:
	_face_target()
	super._tick_chase(delta)


func _tick_attack() -> void:
	velocity.x = _charge_direction.x * enemy_data.charge_speed
	velocity.z = _charge_direction.z * enemy_data.charge_speed
	if not _charge_hit and _target_alive():
		if _flat_distance_to_target() <= CHARGE_HIT_RANGE:
			_charge_hit = true
			_deliver_charge_hit()
	state_timer -= get_physics_process_delta_time()
	if state_timer <= 0.0 or _charge_hit:
		cooldown_timer = enemy_data.attack_cooldown
		state_timer = enemy_data.recover_duration
		_set_state(&"recover")


func _deliver_charge_hit() -> void:
	var info := DamageInfo.new()
	info.amount = enemy_data.attack_damage
	info.power = enemy_data.attack_power
	info.source = self
	info.weapon_id = &"bulwark_charge"
	info.position = target.hurtbox.get_center()
	info.direction = _charge_direction
	info.is_parryable = true
	target.hurtbox.receive(info)


func _face_target() -> void:
	if not _target_alive():
		return
	var flat := _flat_to_target()
	if flat.length_squared() > 0.0001:
		look_at(global_position + flat, Vector3.UP)
