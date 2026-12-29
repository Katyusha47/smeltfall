class_name Enemy
extends CharacterBody3D

signal died(enemy: Enemy)

const HIT_SPLAT_COLOR := Color(0.55, 0.05, 0.04, 1.0)
const HIT_SHAKE := 0.15
const DEATH_SHAKE := 0.3
const DEATH_GIB_COUNT := 6
const WORLD_MASK := 1

@export var enemy_data: EnemyData

var target: Player
var state: StringName = &"idle"
var state_timer: float = 0.0
var cooldown_timer: float = 0.0
var dead: bool = false
var last_damage_info: DamageInfo

var _impulse: Vector3 = Vector3.ZERO
var _material: StandardMaterial3D

@onready var health: HealthComponent = $HealthComponent
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var visual: Node3D = $Visual


func _ready() -> void:
	add_to_group(&"enemies")
	if enemy_data == null:
		enemy_data = EnemyData.new()
	_setup_health()
	_setup_hurtbox()
	_setup_visual()
	target = _find_target()
	state = &"idle"


func _setup_health() -> void:
	health.max_armour = 0.0
	health.armour_absorption = 0.0
	health.configure(enemy_data.max_health, 0.0)
	health.died.connect(_on_died)


func _setup_hurtbox() -> void:
	hurtbox.setup(health, enemy_data.armour, self)
	hurtbox.damaged.connect(_on_hurtbox_damaged)


func _setup_visual() -> void:
	var body := visual.get_node_or_null("Body") as MeshInstance3D
	if body == null:
		return
	_material = StandardMaterial3D.new()
	_material.albedo_color = enemy_data.body_color
	body.material_override = _material


func _physics_process(delta: float) -> void:
	if dead:
		return
	cooldown_timer = maxf(cooldown_timer - delta, 0.0)
	if not _target_alive():
		target = _find_target()
	_tick_state(delta)
	_apply_vertical_motion(delta)
	velocity += _impulse
	_impulse = _impulse.move_toward(Vector3.ZERO, 30.0 * delta)
	move_and_slide()


func _apply_vertical_motion(delta: float) -> void:
	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= enemy_data.gravity * delta


func _tick_state(delta: float) -> void:
	match state:
		&"idle":
			_tick_idle()
		&"chase":
			_tick_chase(delta)
		&"telegraph":
			_tick_telegraph(delta)
		&"attack":
			_tick_attack()
		&"recover":
			_tick_timed_idle(delta, &"chase")
		&"stagger":
			_tick_timed_idle(delta, &"chase")
		_:
			_tick_idle()


func _tick_idle() -> void:
	velocity.x = 0.0
	velocity.z = 0.0
	if _target_alive():
		_set_state(&"chase")


func _tick_chase(delta: float) -> void:
	var desired := _chase_velocity(delta)
	velocity.x = desired.x
	velocity.z = desired.z
	if _can_attack():
		state_timer = enemy_data.tell_duration
		_set_state(&"telegraph")


func _tick_telegraph(delta: float) -> void:
	velocity.x = 0.0
	velocity.z = 0.0
	state_timer -= delta
	if state_timer <= 0.0:
		_set_state(&"attack")


func _tick_attack() -> void:
	_perform_attack()
	if state == &"attack":
		cooldown_timer = enemy_data.attack_cooldown
		state_timer = enemy_data.recover_duration
		_set_state(&"recover")


func _tick_timed_idle(delta: float, next_state: StringName) -> void:
	velocity.x = 0.0
	velocity.z = 0.0
	state_timer -= delta
	if state_timer <= 0.0:
		_set_state(next_state)


func _set_state(new_state: StringName) -> void:
	state = new_state
	_enter_state(new_state)


func _enter_state(_new_state: StringName) -> void:
	pass


func _chase_velocity(_delta: float) -> Vector3:
	if not _target_alive():
		return Vector3.ZERO
	var flat := _flat_to_target()
	var distance := flat.length()
	if distance <= 0.001:
		return Vector3.ZERO
	var desired := flat / distance * enemy_data.move_speed
	desired += _separation_velocity()
	if desired.length() > enemy_data.move_speed:
		desired = desired.normalized() * enemy_data.move_speed
	return desired


func _separation_velocity() -> Vector3:
	var push := Vector3.ZERO
	for node: Node in get_tree().get_nodes_in_group(&"enemies"):
		if node == self:
			continue
		var other := node as Enemy
		if other == null or other.dead:
			continue
		var offset := global_position - other.global_position
		offset.y = 0.0
		var distance := offset.length()
		if distance <= 0.001 or distance >= enemy_data.separation_radius * 2.0:
			continue
		var strength := 1.0 - distance / (enemy_data.separation_radius * 2.0)
		push += offset / distance * enemy_data.move_speed * strength
	return push


func _can_attack() -> bool:
	if not _target_alive():
		return false
	if cooldown_timer > 0.0:
		return false
	return _flat_distance_to_target() <= enemy_data.attack_range


func _perform_attack() -> void:
	pass


func _target_alive() -> bool:
	if target == null or not is_instance_valid(target):
		return false
	return not target.is_dead


func _find_target() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func _flat_to_target() -> Vector3:
	if not _target_alive():
		return Vector3.ZERO
	var flat := target.global_position - global_position
	flat.y = 0.0
	return flat


func _flat_distance_to_target() -> float:
	return _flat_to_target().length()


func _has_line_of_sight(from: Vector3, to: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from, to, WORLD_MASK)
	var space := get_world_3d().direct_space_state
	return space.intersect_ray(query).is_empty()


func _center() -> Vector3:
	return global_position + Vector3.UP * 1.0


func _set_body_color(color: Color) -> void:
	if _material != null:
		_material.albedo_color = color


func _reset_body_color() -> void:
	_set_body_color(enemy_data.body_color)


func _play_sfx(id: StringName, position: Vector3) -> void:
	var fx := CombatFx.active(get_tree())
	if fx != null:
		fx.play_sfx(id, position)


func _on_hurtbox_damaged(info: DamageInfo, dealt: float) -> void:
	if dead:
		return
	last_damage_info = info
	var attacker := _attacker_from_info(info)
	if dealt > 0.0 and attacker != null and attacker.has_method(&"on_dealt_damage"):
		attacker.call(&"on_dealt_damage", dealt, hurtbox.get_center())
	var fx := CombatFx.active(get_tree())
	if fx == null:
		return
	var point := hurtbox.get_center()
	var normal := Vector3.UP
	if info != null and info.direction.length_squared() > 0.001:
		normal = -info.direction.normalized()
	fx.spawn_splat(point, normal, HIT_SPLAT_COLOR)
	fx.play_sfx(&"sfx_enemy_hit", point)
	fx.hitstop()
	fx.shake(HIT_SHAKE)


func _on_died() -> void:
	if dead:
		return
	dead = true
	state = &"dead"
	velocity = Vector3.ZERO
	_impulse = Vector3.ZERO
	var point := hurtbox.get_center()
	var fx := CombatFx.active(get_tree())
	if fx != null:
		fx.spawn_gibs(point, enemy_data.body_color, DEATH_GIB_COUNT)
		fx.play_sfx(&"sfx_enemy_die", point)
		fx.hitstop()
		fx.shake(DEATH_SHAKE)
	var killer := _attacker_from_info(last_damage_info)
	if killer != null and killer.has_method(&"on_enemy_killed"):
		killer.call(&"on_enemy_killed", enemy_data, last_damage_info)
	remove_from_group(&"enemies")
	set_deferred(&"collision_layer", 0)
	set_deferred(&"collision_mask", 0)
	hurtbox.set_deferred(&"monitorable", false)
	visual.visible = false
	set_physics_process(false)
	died.emit(self)


func _attacker_from_info(info: DamageInfo) -> Node:
	if info == null or info.source == null:
		return null
	if info.source is Projectile:
		var projectile := info.source as Projectile
		return projectile.shooter
	return info.source


func apply_impulse(impulse: Vector3) -> void:
	if dead:
		return
	_impulse += impulse


func is_alive() -> bool:
	return not dead and health != null and not health.is_dead


func get_hurtbox_center() -> Vector3:
	return hurtbox.get_center()


func on_parried(_player: Node3D) -> void:
	if dead:
		return
	_reset_body_color()
	state_timer = enemy_data.stagger_duration
	_set_state(&"stagger")
