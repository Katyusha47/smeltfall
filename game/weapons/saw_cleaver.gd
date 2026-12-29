class_name SawCleaver
extends Weapon

const HURTBOX_MASK := 16
const WORLD_MASK := 1
const SWING_CENTER_HEIGHT := 1.0
const LUNGE_CENTER_HEIGHT := 0.9

var _parry_timer: float = 0.0
var _swing_cooldown: float = 0.0
var _primary_held: bool = false
var _hold_timer: float = 0.0
var _lunging: bool = false
var _lunge_hit: bool = false
var _lunge_remaining: float = 0.0
var _lunge_direction: Vector3 = Vector3.FORWARD


func _on_setup() -> void:
	pass


func cancel_input() -> void:
	_primary_held = false
	_hold_timer = 0.0


func primary_pressed() -> void:
	if not _can_act():
		return
	if player.combat_data.parry_window > 0.0:
		_parry_timer = player.combat_data.parry_window
	_primary_held = true
	_hold_timer = 0.0
	if _swing_cooldown <= 0.0:
		_swing_cooldown = player.combat_data.cleaver_cooldown
		_swing()


func primary_released() -> void:
	if _primary_held and _hold_timer >= player.combat_data.lunge_hold_time:
		_try_lunge()
	_primary_held = false
	_hold_timer = 0.0


func physics_update(delta: float) -> void:
	_parry_timer = maxf(_parry_timer - delta, 0.0)
	_swing_cooldown = maxf(_swing_cooldown - delta, 0.0)
	if _primary_held:
		_hold_timer += delta
	if _lunging:
		_update_lunge(delta)


func try_parry(info: DamageInfo) -> bool:
	if player == null or info == null or not info.is_parryable:
		return false
	if _parry_timer <= 0.0:
		return false
	_parry_timer = 0.0
	var source := info.source
	if source != null and source.has_method(&"on_parried"):
		source.call(&"on_parried", player)
	return true


func _can_act() -> bool:
	return player != null and player.combat_data != null and not player.is_dead


func _data() -> PlayerCombatData:
	return player.combat_data


func _swing() -> void:
	var data := _data()
	var origin := player.global_position + Vector3.UP * SWING_CENTER_HEIGHT
	var aim := _flat_aim()
	var half_angle := deg_to_rad(data.cleaver_arc_degrees * 0.5)
	var min_dot := cos(half_angle)
	var space := player.get_world_3d().direct_space_state
	var shape := SphereShape3D.new()
	shape.radius = data.cleaver_range
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, origin)
	query.collision_mask = HURTBOX_MASK
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var hits := space.intersect_shape(query, 32)
	var connected := false
	for hit: Dictionary in hits:
		var hurtbox := hit["collider"] as Hurtbox
		if not _is_valid_target(hurtbox):
			continue
		var to_target := hurtbox.get_center() - origin
		var flat := Vector3(to_target.x, 0.0, to_target.z)
		if flat.length_squared() <= 0.0001:
			continue
		if flat.normalized().dot(aim) < min_dot:
			continue
		if not _has_line_of_sight(origin, hurtbox.get_center()):
			continue
		var info := DamageInfo.new()
		info.amount = data.cleaver_damage
		info.power = data.cleaver_power
		info.source = player
		info.weapon_id = &"saw_cleaver"
		info.position = hurtbox.get_center()
		info.direction = flat.normalized()
		hurtbox.receive(info)
		connected = true
	_play_sfx(&"sfx_saw_swing", origin)
	if connected:
		_play_sfx(&"sfx_saw_hit", origin)


func _flat_aim() -> Vector3:
	var aim := player.get_aim_direction()
	var flat := Vector3(aim.x, 0.0, aim.z)
	if flat.length_squared() <= 0.0001:
		return player.get_forward_direction()
	return flat.normalized()


func _has_line_of_sight(from: Vector3, to: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from, to, WORLD_MASK)
	var space := player.get_world_3d().direct_space_state
	return space.intersect_ray(query).is_empty()


func _is_valid_target(hurtbox: Hurtbox) -> bool:
	if hurtbox == null:
		return false
	if hurtbox.health == null or hurtbox.health.is_dead:
		return false
	return not (hurtbox is PlayerHurtbox)


func _try_lunge() -> void:
	var data := _data()
	var target := _find_lunge_target()
	if target == null:
		return
	var flat := target.global_position - player.global_position
	flat.y = 0.0
	if flat.length_squared() <= 0.0001:
		return
	_lunge_direction = flat.normalized()
	_lunging = true
	_lunge_hit = false
	_lunge_remaining = data.lunge_duration
	player.start_lunge(_lunge_direction, data.lunge_speed, data.lunge_duration)
	_play_sfx(&"sfx_saw_swing", player.global_position + Vector3.UP * SWING_CENTER_HEIGHT)


func _find_lunge_target() -> Enemy:
	var data := _data()
	var origin := player.global_position
	var aim := _flat_aim()
	var max_angle := deg_to_rad(data.lunge_aim_degrees)
	var best_enemy: Enemy = null
	var best_angle := INF
	var best_distance := INF
	for node: Node in player.get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as Enemy
		if enemy == null or not enemy.is_alive():
			continue
		var flat := enemy.global_position - origin
		flat.y = 0.0
		var distance := flat.length()
		if distance <= 0.01 or distance > data.lunge_range:
			continue
		var angle := acos(clampf(flat.normalized().dot(aim), -1.0, 1.0))
		if angle > max_angle:
			continue
		var from := player.global_position + Vector3.UP * SWING_CENTER_HEIGHT
		var to := enemy.get_hurtbox_center()
		if not _has_line_of_sight(from, to):
			continue
		if (
			angle < best_angle - 0.001
			or (absf(angle - best_angle) <= 0.001 and distance < best_distance)
		):
			best_angle = angle
			best_distance = distance
			best_enemy = enemy
	return best_enemy


func _update_lunge(delta: float) -> void:
	var data := _data()
	_lunge_remaining -= delta
	if _lunge_remaining <= 0.0 or not player.is_lunging():
		_end_lunge()
		return
	if _lunge_hit:
		return
	var hurtbox := _find_lunge_contact(data)
	if hurtbox == null:
		return
	_lunge_hit = true
	var info := DamageInfo.new()
	info.amount = data.cleaver_damage * data.lunge_damage_multiplier
	info.power = data.cleaver_power
	info.source = player
	info.weapon_id = &"saw_cleaver_lunge"
	info.position = hurtbox.get_center()
	info.direction = _lunge_direction
	hurtbox.receive(info)
	_play_sfx(&"sfx_saw_hit", hurtbox.get_center())
	_end_lunge()


func _find_lunge_contact(data: PlayerCombatData) -> Hurtbox:
	var space := player.get_world_3d().direct_space_state
	var shape := SphereShape3D.new()
	shape.radius = data.lunge_contact_radius
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(
		Basis.IDENTITY, player.global_position + Vector3.UP * LUNGE_CENTER_HEIGHT
	)
	query.collision_mask = HURTBOX_MASK
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var hits := space.intersect_shape(query, 32)
	for hit: Dictionary in hits:
		var hurtbox := hit["collider"] as Hurtbox
		if _is_valid_target(hurtbox):
			return hurtbox
	return null


func _end_lunge() -> void:
	if _lunging:
		player.stop_lunge()
	_lunging = false
	_lunge_remaining = 0.0


func _play_sfx(id: StringName, position: Vector3) -> void:
	var fx := CombatFx.active(player.get_tree())
	if fx != null:
		fx.play_sfx(id, position)


func get_parry_remaining() -> float:
	return _parry_timer


func is_lunging() -> bool:
	return _lunging
