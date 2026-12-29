class_name Cantor
extends Enemy

const PREFERRED_DEADBAND := 1.5
const STRAFE_SWITCH_TIME := 1.6
const MUZZLE_HEIGHT := 1.2

var _pool: ProjectilePool
var _strafe_sign: float = 1.0
var _strafe_timer: float = STRAFE_SWITCH_TIME


func _ready() -> void:
	super._ready()
	_pool = ProjectilePool.new()
	_pool.name = &"BoltPool"
	add_child(_pool)
	_pool.configure(enemy_data.projectile_scene, enemy_data.projectile_pool_size)
	_strafe_timer = STRAFE_SWITCH_TIME


func _enter_state(new_state: StringName) -> void:
	match new_state:
		&"telegraph":
			_set_body_color(enemy_data.tell_color)
			_play_sfx(&"sfx_cantor_tell", _center())
		&"attack", &"recover", &"chase", &"idle", &"stagger":
			_reset_body_color()


func _chase_velocity(delta: float) -> Vector3:
	if not _target_alive():
		return Vector3.ZERO
	var flat := _flat_to_target()
	var distance := flat.length()
	if distance <= 0.001:
		return _separation_velocity()
	var dir := flat / distance
	var desired := Vector3.ZERO
	if distance > enemy_data.preferred_range + PREFERRED_DEADBAND:
		desired += dir * enemy_data.move_speed
	elif distance < enemy_data.preferred_range - PREFERRED_DEADBAND:
		desired -= dir * enemy_data.move_speed
	_strafe_timer -= delta
	if _strafe_timer <= 0.0:
		_strafe_timer = STRAFE_SWITCH_TIME
		_strafe_sign = -_strafe_sign
	var tangent := Vector3(-dir.z, 0.0, dir.x) * _strafe_sign
	desired += tangent * enemy_data.strafe_speed
	desired += _separation_velocity()
	var max_speed := enemy_data.move_speed + enemy_data.strafe_speed
	if desired.length() > max_speed:
		desired = desired.normalized() * max_speed
	return desired


func _can_attack() -> bool:
	if not _target_alive() or cooldown_timer > 0.0:
		return false
	if _flat_distance_to_target() > enemy_data.attack_range:
		return false
	var from := global_position + Vector3.UP * MUZZLE_HEIGHT
	return _has_line_of_sight(from, target.hurtbox.get_center())


func _perform_attack() -> void:
	if not _target_alive():
		return
	var origin := global_position + Vector3.UP * MUZZLE_HEIGHT
	var direction := target.hurtbox.get_center() - origin
	if direction.length_squared() <= 0.0001:
		return
	direction = direction.normalized()
	var projectile := _pool.acquire()
	if projectile == null:
		return
	projectile.team = Projectile.Team.ENEMY
	projectile.speed = enemy_data.projectile_speed
	projectile.damage = enemy_data.attack_damage
	projectile.power = enemy_data.attack_power
	projectile.splash_radius = 0.0
	projectile.splash_fraction = 0.0
	projectile.lifetime = enemy_data.projectile_lifetime
	projectile.weapon_id = &"cantor_bolt"
	projectile.parryable = true
	projectile.shooter = self
	projectile.impact_sfx = &""
	projectile.impact_shake = 0.0
	projectile.activate(origin, direction)
	_play_sfx(&"sfx_cantor_fire", origin)


func get_pool() -> ProjectilePool:
	return _pool
