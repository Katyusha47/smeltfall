class_name RailSpike
extends Weapon

const HURTBOX_MASK := 16
const WORLD_MASK := 1
const MAX_PIERCE := 8

var _recharge_remaining: float = 0.0


func primary_pressed() -> void:
	if not is_ready_to_fire():
		return
	_recharge_remaining = weapon_data.recharge_time
	_fire_piercing(weapon_data.damage, weapon_data.power, weapon_data.id, 0.0)


func alt_pressed() -> void:
	if not is_ready_to_fire():
		return
	_recharge_remaining = weapon_data.recharge_time
	_fire_piercing(
		weapon_data.alt_damage_max,
		weapon_data.alt_power,
		&"rail_spike_pin",
		weapon_data.alt_knockback
	)


func physics_update(delta: float) -> void:
	# Recharges continuously even while holstered.
	_recharge_remaining = maxf(_recharge_remaining - delta, 0.0)


func is_ready_to_fire() -> bool:
	return weapon_data != null and _recharge_remaining <= 0.0


func get_recharge_remaining() -> float:
	return _recharge_remaining


func get_recharge_fraction() -> float:
	if weapon_data == null or weapon_data.recharge_time <= 0.0:
		return 1.0
	return clampf(1.0 - _recharge_remaining / weapon_data.recharge_time, 0.0, 1.0)


func _fire_piercing(damage: float, power: int, weapon_id: StringName, knockback: float) -> void:
	var origin := player.get_aim_origin()
	var direction := player.get_aim_direction()
	var end := origin + direction * weapon_data.range_distance
	var space := player.get_world_3d().direct_space_state
	var exclude: Array[RID] = []
	var hits_dealt := 0
	for _i: int in MAX_PIERCE:
		var query := PhysicsRayQueryParameters3D.create(origin, end, WORLD_MASK | HURTBOX_MASK)
		query.collide_with_areas = true
		query.collide_with_bodies = true
		query.exclude = exclude
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			break
		var collider := hit["collider"] as Object
		var hurtbox := collider as Hurtbox
		if hurtbox == null:
			# Hit solid world geometry; stop piercing.
			break
		exclude.append(hurtbox.get_rid())
		if hurtbox is PlayerHurtbox:
			continue
		var info := DamageInfo.new()
		info.amount = damage
		info.power = power
		info.source = player
		info.weapon_id = weapon_id
		info.position = hit["position"]
		info.direction = direction
		hurtbox.receive(info)
		if knockback > 0.0 and hurtbox.entity is Enemy:
			var enemy := hurtbox.entity as Enemy
			var push := Vector3(direction.x, 0.0, direction.z)
			if push.length_squared() > 0.0001:
				enemy.apply_impulse(push.normalized() * knockback)
			enemy.on_parried(player)
		hits_dealt += 1
	var fx := CombatFx.active(get_tree())
	if fx != null:
		fx.play_sfx(&"sfx_explosion", origin)
		fx.shake(weapon_data.shake_amount)
		if hits_dealt > 0:
			fx.hitstop()
