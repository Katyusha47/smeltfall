class_name CombatFx
extends Node3D

const SFX_IDS: Array[StringName] = [
	&"sfx_rivet_fire",
	&"sfx_rivet_alt",
	&"sfx_rivet_hit",
	&"sfx_explosion",
	&"sfx_saw_swing",
	&"sfx_saw_hit",
	&"sfx_parry",
	&"sfx_enemy_hit",
	&"sfx_enemy_die",
	&"sfx_husk_tell",
	&"sfx_husk_attack",
	&"sfx_cantor_tell",
	&"sfx_cantor_fire",
	&"sfx_player_hurt",
]

@export var fx_data: CombatFxData

var _splat_pool: Array[MeshInstance3D] = []
var _splat_materials: Array[StandardMaterial3D] = []
var _splat_active: Array[bool] = []
var _splat_remaining: Array[float] = []
var _gib_pool: Array[MeshInstance3D] = []
var _gib_materials: Array[StandardMaterial3D] = []
var _gib_velocities: Array[Vector3] = []
var _gib_remaining: Array[float] = []
var _gib_active: Array[bool] = []
var _sfx_pool: Array[AudioStreamPlayer3D] = []
var _sfx_bank: Dictionary = {}
var _sfx_cursor: int = 0
var _rng := RandomNumberGenerator.new()
var _hitstop_active: bool = false
var _hitstop_until_usec: int = 0


func _ready() -> void:
	add_to_group(&"combat_fx")
	if fx_data == null:
		fx_data = CombatFxData.new()
	_rng.randomize()
	_build_splat_pool()
	_build_gib_pool()
	_build_sfx_pool()
	_build_sfx_bank()


func _exit_tree() -> void:
	if _hitstop_active:
		Engine.time_scale = 1.0
		_hitstop_active = false
	for player: AudioStreamPlayer3D in _sfx_pool:
		player.stop()
		player.stream = null


static func active(tree: SceneTree) -> CombatFx:
	if tree == null:
		return null
	return tree.get_first_node_in_group(&"combat_fx") as CombatFx


func _build_splat_pool() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(0.7, 0.7)
	for i: int in fx_data.max_splats:
		var node := MeshInstance3D.new()
		node.mesh = quad
		node.visible = false
		node.top_level = true
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		node.material_override = material
		add_child(node)
		_splat_pool.append(node)
		_splat_materials.append(material)
		_splat_active.append(false)
		_splat_remaining.append(0.0)


func _build_gib_pool() -> void:
	var box := BoxMesh.new()
	box.size = Vector3(0.18, 0.18, 0.18)
	for i: int in fx_data.max_gibs:
		var node := MeshInstance3D.new()
		node.mesh = box
		node.visible = false
		node.top_level = true
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		node.material_override = material
		add_child(node)
		_gib_pool.append(node)
		_gib_materials.append(material)
		_gib_velocities.append(Vector3.ZERO)
		_gib_remaining.append(0.0)
		_gib_active.append(false)


func _build_sfx_pool() -> void:
	for i: int in fx_data.sfx_pool_size:
		var player := AudioStreamPlayer3D.new()
		player.max_distance = 45.0
		player.unit_size = 8.0
		add_child(player)
		_sfx_pool.append(player)


func _build_sfx_bank() -> void:
	for id: StringName in SFX_IDS:
		var path := "res://assets/audio/%s.wav" % id
		if ResourceLoader.exists(path):
			_sfx_bank[id] = load(path)


func _process(delta: float) -> void:
	_update_hitstop()
	_update_splats(delta)


func _physics_process(delta: float) -> void:
	_update_gibs(delta)


func _update_hitstop() -> void:
	if not _hitstop_active:
		return
	if Time.get_ticks_usec() >= _hitstop_until_usec:
		Engine.time_scale = 1.0
		_hitstop_active = false


func _update_splats(delta: float) -> void:
	for i: int in _splat_pool.size():
		if not _splat_active[i]:
			continue
		_splat_remaining[i] -= delta
		if _splat_remaining[i] <= 0.0:
			_splat_active[i] = false
			_splat_pool[i].visible = false


func _update_gibs(delta: float) -> void:
	for i: int in _gib_pool.size():
		if not _gib_active[i]:
			continue
		_gib_remaining[i] -= delta
		if _gib_remaining[i] <= 0.0:
			_gib_active[i] = false
			_gib_pool[i].visible = false
			continue
		var node := _gib_pool[i]
		_gib_velocities[i] += Vector3.DOWN * fx_data.gib_gravity * delta
		node.global_position += _gib_velocities[i] * delta
		node.rotate_x(delta * 6.0)


func play_sfx(id: StringName, position: Vector3, volume_db: float = 0.0) -> void:
	if not _sfx_bank.has(id):
		return
	var player := _next_sfx_player()
	player.stream = _sfx_bank[id]
	player.global_position = position
	player.volume_db = volume_db
	player.pitch_scale = 1.0 + _rng.randf_range(-fx_data.pitch_variation, fx_data.pitch_variation)
	# The Dummy driver (headless) never mixes out playbacks and leaks them at exit.
	if AudioServer.get_driver_name() != "Dummy":
		player.play()


func _next_sfx_player() -> AudioStreamPlayer3D:
	if _sfx_pool.is_empty():
		var player := AudioStreamPlayer3D.new()
		player.max_distance = 45.0
		player.unit_size = 8.0
		add_child(player)
		_sfx_pool.append(player)
		return player
	for i: int in _sfx_pool.size():
		var index := (_sfx_cursor + i) % _sfx_pool.size()
		if not _sfx_pool[index].playing:
			_sfx_cursor = (index + 1) % _sfx_pool.size()
			return _sfx_pool[index]
	var stolen := _sfx_pool[_sfx_cursor]
	_sfx_cursor = (_sfx_cursor + 1) % _sfx_pool.size()
	return stolen


func spawn_splat(position: Vector3, normal: Vector3, color: Color) -> void:
	if _splat_pool.is_empty():
		return
	var index := _claim_splat_index()
	var node := _splat_pool[index]
	var dir := normal.normalized() if normal.length_squared() > 0.0001 else Vector3.UP
	var up := Vector3.UP
	if absf(dir.dot(up)) > 0.99:
		up = Vector3.RIGHT
	node.global_transform = Transform3D(Basis.looking_at(-dir, up), position + dir * 0.02)
	node.visible = true
	_splat_active[index] = true
	_splat_remaining[index] = fx_data.splat_lifetime
	_splat_materials[index].albedo_color = color


func _claim_splat_index() -> int:
	for i: int in _splat_pool.size():
		if not _splat_active[i]:
			return i
	var oldest := 0
	var oldest_remaining := INF
	for i: int in _splat_pool.size():
		if _splat_remaining[i] < oldest_remaining:
			oldest_remaining = _splat_remaining[i]
			oldest = i
	return oldest


func spawn_gibs(position: Vector3, color: Color, count: int) -> void:
	if _gib_pool.is_empty() or count <= 0:
		return
	for i: int in count:
		var index := _claim_gib_index()
		if index < 0:
			return
		var node := _gib_pool[index]
		node.global_position = position
		node.visible = true
		_gib_active[index] = true
		_gib_remaining[index] = fx_data.gib_lifetime
		var horizontal := Vector3(_rng.randf_range(-1.0, 1.0), 0.0, _rng.randf_range(-1.0, 1.0))
		var up := _rng.randf_range(0.4, 1.0)
		_gib_velocities[index] = (
			(horizontal.normalized() + Vector3.UP * up).normalized()
			* (fx_data.gib_speed * _rng.randf_range(0.7, 1.2))
		)
		_gib_materials[index].albedo_color = color


func _claim_gib_index() -> int:
	for i: int in _gib_pool.size():
		if not _gib_active[i]:
			return i
	return -1


func hitstop(duration: float = -1.0) -> void:
	var length := fx_data.hitstop_duration if duration <= 0.0 else duration
	if length <= 0.0:
		return
	Engine.time_scale = fx_data.hitstop_scale
	var until := Time.get_ticks_usec() + int(length * 1000000.0)
	_hitstop_until_usec = maxi(_hitstop_until_usec, until)
	_hitstop_active = true


func shake(amount: float) -> void:
	if amount <= 0.0:
		return
	var scaled := amount * fx_data.shake_scale
	for node: Node in get_tree().get_nodes_in_group(&"player"):
		if node.has_method(&"add_shake"):
			node.call(&"add_shake", scaled)


func is_hitstop_active() -> bool:
	return _hitstop_active


func get_active_splat_count() -> int:
	var count := 0
	for active: bool in _splat_active:
		if active:
			count += 1
	return count


func get_active_gib_count() -> int:
	var count := 0
	for active: bool in _gib_active:
		if active:
			count += 1
	return count


func get_sfx_pool_size() -> int:
	return _sfx_pool.size()
