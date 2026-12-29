class_name ScrapShotgun
extends Weapon

const HURTBOX_MASK := 16
const WORLD_MASK := 1
const MUZZLE_OFFSET := 0.45

var _pool: ProjectilePool
var _fire_cooldown: float = 0.0
var _alt_cooldown: float = 0.0
var _rng := RandomNumberGenerator.new()


func _on_setup() -> void:
	_rng.randomize()
	_pool = ProjectilePool.new()
	_pool.name = &"MagnetGrenadePool"
	player.add_child(_pool)
	if weapon_data != null and weapon_data.projectile_scene != null:
		_pool.configure(weapon_data.projectile_scene, weapon_data.pool_size)


func primary_pressed() -> void:
	if weapon_data == null or _fire_cooldown > 0.0:
		return
	_fire_cooldown = weapon_data.fire_interval
	_fire_pellets()


func alt_pressed() -> void:
	if weapon_data == null or _alt_cooldown > 0.0 or _pool == null:
		return
	_alt_cooldown = weapon_data.alt_cooldown
	_fire_magnet_grenade()


func physics_update(delta: float) -> void:
	_fire_cooldown = maxf(_fire_cooldown - delta, 0.0)
	_alt_cooldown = maxf(_alt_cooldown - delta, 0.0)


func _fire_pellets() -> void:
	var data := weapon_data
	var origin := player.get_aim_origin()
	var aim := player.get_aim_direction()
	var space := player.get_world_3d().direct_space_state
	var mask := WORLD_MASK | HURTBOX_MASK
	var hit_any := false
	for _i: int in data.pellet_count:
		var direction := Weapon.apply_spread(aim, data.spread_degrees, _rng)
		var end := origin + direction * data.range_distance
		var query := PhysicsRayQueryParameters3D.create(origin, end, mask)
		query.collide_with_areas = true
		query.collide_with_bodies = true
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			continue
		var hurtbox := hit["collider"] as Hurtbox
		if hurtbox != null and not (hurtbox is PlayerHurtbox):
			var info := DamageInfo.new()
			info.amount = data.damage
			info.power = data.power
			info.source = player
			info.weapon_id = data.id
			info.position = hit["position"]
			info.direction = direction
			hurtbox.receive(info)
			hit_any = true
	_fire_feedback(&"sfx_rivet_alt", data.shake_amount)
	if hit_any:
		_play_sfx(&"sfx_rivet_hit", origin + aim * 2.0)


func _fire_magnet_grenade() -> void:
	var data := weapon_data
	var direction := Weapon.apply_spread(player.get_aim_direction(), data.alt_spread_degrees, _rng)
	var origin := player.get_aim_origin() + direction * MUZZLE_OFFSET
	var projectile := _pool.acquire()
	if projectile == null:
		return
	projectile.team = Projectile.Team.PLAYER
	projectile.speed = data.projectile_speed
	projectile.damage = data.alt_damage_max
	projectile.power = data.alt_power
	projectile.splash_radius = data.alt_splash_radius
	projectile.splash_fraction = data.alt_splash_fraction
	projectile.lifetime = data.projectile_lifetime
	projectile.weapon_id = &"magnet_grenade"
	projectile.parryable = false
	projectile.shooter = player
	projectile.impact_sfx = &"sfx_explosion"
	projectile.impact_shake = data.alt_shake_amount
	if projectile is MagnetGrenade:
		var grenade := projectile as MagnetGrenade
		grenade.pull_radius = data.pull_radius
		grenade.pull_force = data.pull_force
	projectile.activate(origin, direction)
	_fire_feedback(&"sfx_rivet_fire", data.alt_shake_amount)


func _fire_feedback(sfx_id: StringName, shake_amount: float) -> void:
	var fx := CombatFx.active(get_tree())
	if fx == null:
		return
	fx.play_sfx(sfx_id, player.get_aim_origin())
	fx.shake(shake_amount)


func _play_sfx(sfx_id: StringName, position: Vector3) -> void:
	var fx := CombatFx.active(get_tree())
	if fx != null:
		fx.play_sfx(sfx_id, position)


func get_pool() -> ProjectilePool:
	return _pool


func get_fire_cooldown() -> float:
	return _fire_cooldown
