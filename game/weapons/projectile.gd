class_name Projectile
extends Node3D

enum Team { PLAYER, ENEMY }

const HURTBOX_MASK := 16
const WORLD_MASK := 1
const PLAYER_HURTBOX_MASK := 8

var team: Team = Team.PLAYER
var speed: float = 40.0
var damage: float = 10.0
var power: int = 2
var splash_radius: float = 0.0
var splash_fraction: float = 0.0
var lifetime: float = 3.0
var weapon_id: StringName = &""
var parryable: bool = false
var shooter: Node3D
var pool: ProjectilePool
var impact_sfx: StringName = &""
var impact_shake: float = 0.0
var is_active: bool = false

var _direction: Vector3 = Vector3.FORWARD
var _age: float = 0.0
var _glow: Node3D

@onready var visual: MeshInstance3D = $Visual


func _ready() -> void:
	_glow = get_node_or_null("Glow") as Node3D
	deactivate()


func activate(origin: Vector3, direction: Vector3) -> void:
	global_position = origin
	_direction = direction.normalized()
	_age = 0.0
	is_active = true
	visible = true
	set_physics_process(true)
	_update_glow()


func deactivate() -> void:
	is_active = false
	visible = false
	set_physics_process(false)
	_update_glow()


func _update_glow() -> void:
	if _glow != null:
		_glow.visible = parryable and is_active


func _physics_process(delta: float) -> void:
	if not is_active:
		return
	_age += delta
	if _age >= lifetime:
		_finish()
		return
	var from := global_position
	var to := from + _direction * speed * delta
	var hit := _sweep(from, to)
	if hit.is_empty():
		global_position = to
		return
	var collider := hit["collider"] as Object
	var point: Vector3 = hit["position"]
	_handle_hit(collider, point)


func _hit_mask() -> int:
	if team == Team.PLAYER:
		return WORLD_MASK | HURTBOX_MASK
	return WORLD_MASK | PLAYER_HURTBOX_MASK


func _sweep(from: Vector3, to: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, to, _hit_mask())
	query.collide_with_areas = true
	query.collide_with_bodies = true
	if shooter is CollisionObject3D:
		var body := shooter as CollisionObject3D
		query.exclude = [body.get_rid()]
	var space := get_world_3d().direct_space_state
	return space.intersect_ray(query)


func _handle_hit(collider: Object, point: Vector3) -> void:
	var hurtbox := collider as Hurtbox
	var team_before := team
	if hurtbox != null:
		var info := make_damage_info(point)
		hurtbox.receive(info)
		if team != team_before:
			return
	_apply_splash(point, hurtbox)
	_impact_fx(point)
	_finish()


func make_damage_info(point: Vector3) -> DamageInfo:
	var info := DamageInfo.new()
	info.amount = damage
	info.power = power
	info.source = self
	info.weapon_id = weapon_id
	info.position = point
	info.direction = _direction
	info.is_parryable = parryable
	return info


func _apply_splash(point: Vector3, direct_hurtbox: Hurtbox) -> void:
	if splash_radius <= 0.0:
		return
	var shape := SphereShape3D.new()
	shape.radius = splash_radius
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, point)
	query.collision_mask = _hit_mask()
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var space := get_world_3d().direct_space_state
	var hits := space.intersect_shape(query, 32)
	for hit: Dictionary in hits:
		var hurtbox := hit["collider"] as Hurtbox
		if hurtbox == null or hurtbox == direct_hurtbox:
			continue
		var target_point := hurtbox.get_center()
		var distance := point.distance_to(target_point)
		if distance > splash_radius:
			continue
		if not _has_line_of_sight(point, target_point):
			continue
		var falloff := clampf(distance / splash_radius, 0.0, 1.0)
		var info := make_damage_info(point)
		info.amount = damage * lerpf(1.0, splash_fraction, falloff)
		hurtbox.receive(info)


func _has_line_of_sight(from: Vector3, to: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from, to, WORLD_MASK)
	var space := get_world_3d().direct_space_state
	return space.intersect_ray(query).is_empty()


func _impact_fx(point: Vector3) -> void:
	var fx := CombatFx.active(get_tree())
	if fx == null:
		return
	if impact_sfx != &"":
		fx.play_sfx(impact_sfx, point)
	if impact_shake > 0.0:
		fx.shake(impact_shake)


func _finish() -> void:
	if pool != null:
		pool.release(self)
	else:
		deactivate()


func on_parried(parrying_player: Node3D) -> void:
	if not parryable:
		return
	var original_shooter := shooter
	team = Team.PLAYER
	damage *= 3.0
	parryable = false
	shooter = parrying_player
	_age = 0.0
	var target := _find_retarget(original_shooter)
	if target != null:
		var target_point := target.global_position + Vector3.UP * 0.9
		if original_shooter != null and target == original_shooter:
			target_point = target_point
		var to_target := target_point - global_position
		if to_target.length_squared() > 0.0001:
			_direction = to_target.normalized()
	_update_glow()


func _find_retarget(original_shooter: Node3D) -> Node3D:
	var shooter_enemy := original_shooter as Enemy
	if shooter_enemy != null and shooter_enemy.is_alive():
		return shooter_enemy
	var best: Enemy = null
	var best_distance := INF
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as Enemy
		if enemy == null or not enemy.is_alive():
			continue
		var distance := global_position.distance_squared_to(enemy.global_position)
		if distance < best_distance:
			best_distance = distance
			best = enemy
	return best
