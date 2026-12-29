class_name Arena
extends Node3D

signal started(arena_name: String)
signal wave_started(wave_index: int, total_waves: int)
signal cleared(arena_name: String)

@export var arena_name: String = "Arena"

var is_active: bool = false
var is_cleared: bool = false
var current_wave: int = -1
var alive_count: int = 0

var _waves: Array[ArenaWave] = []
var _spawns: Array[Marker3D] = []
var _doors: Array[Node3D] = []
var _spawned_enemies: Array[Enemy] = []
var _trigger: Area3D


func _ready() -> void:
	add_to_group(&"arenas")
	_waves.clear()
	_spawns.clear()
	_doors.clear()
	for child: Node in get_children():
		if child is ArenaWave:
			_waves.append(child as ArenaWave)
		elif child.name == "Spawns":
			for spawn_child: Node in child.get_children():
				if spawn_child is Marker3D:
					_spawns.append(spawn_child as Marker3D)
		elif child.name == "Doors":
			for door_child: Node in child.get_children():
				if door_child is Node3D:
					_doors.append(door_child as Node3D)
		elif child is Area3D:
			_trigger = child as Area3D
	if _trigger != null:
		_trigger.body_entered.connect(_on_trigger_entered)
	_set_doors_locked(false)


func _on_trigger_entered(body: Node3D) -> void:
	if body is Player:
		start()


func start() -> void:
	if is_active or is_cleared:
		return
	is_active = true
	if _trigger != null:
		_trigger.set_deferred(&"monitoring", false)
	_set_doors_locked(true)
	started.emit(arena_name)
	_start_next_wave()


func _start_next_wave() -> void:
	current_wave += 1
	if current_wave >= _waves.size():
		_finish_arena()
		return
	var wave := _waves[current_wave]
	alive_count = 0
	for i: int in wave.enemies.size():
		var scene := wave.enemies[i]
		if scene == null:
			continue
		var enemy := scene.instantiate() as Enemy
		if enemy == null:
			continue
		var spawn_pos := global_position
		if not _spawns.is_empty():
			var idx := i % _spawns.size()
			if i < wave.spawn_indices.size():
				idx = clampi(wave.spawn_indices[i], 0, _spawns.size() - 1)
			spawn_pos = _spawns[idx].global_position
		enemy.died.connect(_on_enemy_died)
		add_child(enemy)
		enemy.global_position = spawn_pos
		_spawned_enemies.append(enemy)
		alive_count += 1
	wave_started.emit(current_wave + 1, _waves.size())
	if alive_count <= 0:
		_start_next_wave()


func _on_enemy_died(_enemy: Enemy) -> void:
	alive_count = maxi(alive_count - 1, 0)
	if alive_count == 0 and is_active and not is_cleared:
		_start_next_wave()


func _finish_arena() -> void:
	is_active = false
	is_cleared = true
	_spawned_enemies.clear()
	_set_doors_locked(false)
	cleared.emit(arena_name)


func reset_arena() -> void:
	if is_cleared:
		return
	is_active = false
	current_wave = -1
	alive_count = 0
	for enemy: Enemy in _spawned_enemies:
		if is_instance_valid(enemy):
			enemy.queue_free()
	_spawned_enemies.clear()
	_set_doors_locked(false)
	if _trigger != null:
		_trigger.set_deferred(&"monitoring", true)


func _set_doors_locked(locked: bool) -> void:
	for door: Node3D in _doors:
		door.visible = locked
		if door is CollisionObject3D:
			var body := door as CollisionObject3D
			body.set_deferred(&"collision_layer", 1 if locked else 0)
			body.set_deferred(&"collision_mask", 0)
		for child: Node in door.get_children():
			if child is CollisionShape3D:
				(child as CollisionShape3D).set_deferred(&"disabled", not locked)


func get_total_waves() -> int:
	return _waves.size()
