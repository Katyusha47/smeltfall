class_name ProjectilePool
extends Node3D

var _scene: PackedScene
var _available: Array[Projectile] = []
var _active: Array[Projectile] = []
var _capacity: int = 0


func _enter_tree() -> void:
	top_level = true


func configure(scene: PackedScene, count: int) -> void:
	_scene = scene
	top_level = true
	global_transform = Transform3D.IDENTITY
	for child: Node in get_children():
		child.queue_free()
	_available.clear()
	_active.clear()
	_capacity = maxi(count, 0)
	for i: int in _capacity:
		_add_projectile()


func _add_projectile() -> void:
	if _scene == null:
		return
	var projectile := _scene.instantiate() as Projectile
	if projectile == null:
		return
	projectile.pool = self
	add_child(projectile)
	projectile.deactivate()
	_available.append(projectile)


func acquire() -> Projectile:
	if _available.is_empty():
		return null
	var projectile: Projectile = _available.pop_back()
	_active.append(projectile)
	return projectile


func release(projectile: Projectile) -> void:
	var index := _active.find(projectile)
	if index >= 0:
		_active.remove_at(index)
	projectile.deactivate()
	if not _available.has(projectile):
		_available.append(projectile)


func get_capacity() -> int:
	return _capacity


func get_available_count() -> int:
	return _available.size()


func get_active_count() -> int:
	return _active.size()
