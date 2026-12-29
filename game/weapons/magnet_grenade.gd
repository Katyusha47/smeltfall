class_name MagnetGrenade
extends Projectile

const ENEMY_MASK := 4

var pull_radius: float = 6.0
var pull_force: float = 18.0


func _handle_hit(collider: Object, point: Vector3) -> void:
	var hurtbox := collider as Hurtbox
	if hurtbox != null:
		hurtbox.receive(make_damage_info(point))
	_pull_enemies(point)
	_apply_splash(point, hurtbox)
	_impact_fx(point)
	_finish()


func _pull_enemies(point: Vector3) -> void:
	if pull_radius <= 0.0 or pull_force <= 0.0:
		return
	var shape := SphereShape3D.new()
	shape.radius = pull_radius
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, point)
	query.collision_mask = ENEMY_MASK
	query.collide_with_areas = false
	query.collide_with_bodies = true
	var space := get_world_3d().direct_space_state
	var hits := space.intersect_shape(query, 32)
	for hit: Dictionary in hits:
		var enemy := hit["collider"] as Enemy
		if enemy == null or not enemy.is_alive():
			continue
		var to_center := point - enemy.global_position
		to_center.y = 0.0
		var distance := to_center.length()
		if distance <= 0.1 or distance > pull_radius:
			continue
		var strength := lerpf(pull_force, pull_force * 0.3, distance / pull_radius)
		enemy.apply_impulse(to_center.normalized() * strength)
