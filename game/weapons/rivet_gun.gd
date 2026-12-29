class_name RivetGun
extends Weapon

const PRIMARY_IMPACT_SHAKE := 0.05
const MUZZLE_OFFSET := 0.4

var _pool: ProjectilePool
var _fire_cooldown: float = 0.0
var _alt_cooldown: float = 0.0
var _trigger_held: bool = false
var _alt_held: bool = false
var _alt_charge: float = 0.0
var _rng := RandomNumberGenerator.new()


func _on_setup() -> void:
	_rng.randomize()
	_pool = ProjectilePool.new()
	_pool.name = &"RivetPool"
	player.add_child(_pool)
	if weapon_data != null:
		_pool.configure(weapon_data.projectile_scene, weapon_data.pool_size)


func cancel_input() -> void:
	_trigger_held = false
	_alt_held = false
	_alt_charge = 0.0


func primary_pressed() -> void:
	if weapon_data == null:
		return
	_trigger_held = true
	_try_primary()


func primary_released() -> void:
	_trigger_held = false


func alt_pressed() -> void:
	if weapon_data == null:
		return
	if _alt_cooldown > 0.0:
		return
	_alt_held = true
	_alt_charge = 0.0


func alt_released() -> void:
	if weapon_data == null or not _alt_held:
		return
	var charge := _alt_charge
	_alt_held = false
	_alt_charge = 0.0
	if _alt_cooldown > 0.0:
		return
	_fire_alt(charge)


func physics_update(delta: float) -> void:
	_fire_cooldown = maxf(_fire_cooldown - delta, 0.0)
	_alt_cooldown = maxf(_alt_cooldown - delta, 0.0)
	if weapon_data == null:
		return
	if _trigger_held and _fire_cooldown <= 0.0:
		_try_primary()
	if _alt_held:
		_alt_charge = minf(_alt_charge + delta / maxf(weapon_data.alt_charge_time, 0.001), 1.0)


func _try_primary() -> void:
	if _fire_cooldown > 0.0:
		return
	_fire_cooldown = weapon_data.fire_interval
	_fire_primary()


func _fire_primary() -> void:
	var data := weapon_data
	var direction := Weapon.apply_spread(player.get_aim_direction(), data.spread_degrees, _rng)
	var origin := player.get_aim_origin() + direction * MUZZLE_OFFSET
	var projectile := _pool.acquire()
	if projectile == null:
		return
	projectile.team = Projectile.Team.PLAYER
	projectile.speed = data.projectile_speed
	projectile.damage = data.damage
	projectile.power = data.power
	projectile.splash_radius = data.splash_radius
	projectile.splash_fraction = data.splash_fraction
	projectile.lifetime = data.projectile_lifetime
	projectile.weapon_id = data.id
	projectile.parryable = false
	projectile.shooter = player
	projectile.impact_sfx = &"sfx_rivet_hit"
	projectile.impact_shake = PRIMARY_IMPACT_SHAKE
	projectile.activate(origin, direction)
	_fire_feedback(&"sfx_rivet_fire", data.shake_amount)


func _fire_alt(charge: float) -> void:
	var data := weapon_data
	_alt_cooldown = data.alt_cooldown
	var direction := Weapon.apply_spread(player.get_aim_direction(), data.alt_spread_degrees, _rng)
	var origin := player.get_aim_origin() + direction * MUZZLE_OFFSET
	var projectile := _pool.acquire()
	if projectile == null:
		return
	projectile.team = Projectile.Team.PLAYER
	projectile.speed = data.projectile_speed
	projectile.damage = lerpf(data.alt_damage_min, data.alt_damage_max, charge)
	projectile.power = data.alt_power
	projectile.splash_radius = data.alt_splash_radius
	projectile.splash_fraction = data.alt_splash_fraction
	projectile.lifetime = data.projectile_lifetime
	projectile.weapon_id = data.id
	projectile.parryable = false
	projectile.shooter = player
	projectile.impact_sfx = &"sfx_explosion"
	projectile.impact_shake = data.alt_shake_amount
	projectile.activate(origin, direction)
	_fire_feedback(&"sfx_rivet_alt", data.alt_shake_amount)


func _fire_feedback(sfx_id: StringName, shake_amount: float) -> void:
	var fx := CombatFx.active(get_tree())
	if fx == null:
		return
	fx.play_sfx(sfx_id, player.get_aim_origin())
	fx.shake(shake_amount)


func get_pool() -> ProjectilePool:
	return _pool


func get_alt_charge() -> float:
	return _alt_charge
