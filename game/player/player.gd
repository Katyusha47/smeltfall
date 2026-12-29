class_name Player
extends CharacterBody3D

const HURT_SHAKE := 0.25

@export var movement_data: PlayerMovementData
@export var combat_data: PlayerCombatData
@export var capture_mouse: bool = true

var wish_direction: Vector3 = Vector3.ZERO
var jump_buffer_timer: float = 0.0
var coyote_timer: float = 0.0
var wall_jumps_used: int = 0
var wall_jump_lockout_timer: float = 0.0
var dash_requested: bool = false
var slide_requested: bool = false
var is_dashing: bool = false
var is_invulnerable: bool = false
var is_dead: bool = false

var _lunge_velocity: Vector3 = Vector3.ZERO
var _lunge_timer: float = 0.0
var _siphon_budget: float = 0.0
var _spawn_position: Vector3 = Vector3.ZERO
var _spawn_yaw: float = 0.0
var _spawn_pitch: float = 0.0

@onready var head: CameraRig = $Head
@onready var state_machine: StateMachine = $StateMachine
@onready var stamina: StaminaComponent = $StaminaComponent
@onready var health: HealthComponent = $HealthComponent
@onready var hurtbox: PlayerHurtbox = $Hurtbox
@onready var weapon_holder: WeaponHolder = $Head/Camera3D/WeaponHolder
@onready var style: StyleTracker = get_node_or_null("StyleTracker") as StyleTracker


func _ready() -> void:
	assert(movement_data != null, "Player needs movement_data")
	assert(combat_data != null, "Player needs combat_data")
	add_to_group(&"player")
	_spawn_position = global_position
	_spawn_yaw = head.yaw
	_spawn_pitch = head.pitch
	stamina.configure(movement_data.max_stamina, movement_data.stamina_regen)
	health.max_armour = combat_data.max_armour
	health.armour_absorption = combat_data.armour_absorption
	health.configure(combat_data.max_health, combat_data.starting_armour)
	_siphon_budget = combat_data.siphon_cap_per_second
	health.died.connect(_on_died)
	hurtbox.setup_player(self)
	weapon_holder.setup(self)
	head.set_target(self)
	head.snap_to_target()
	state_machine.setup(self)
	reset_physics_interpolation()
	if capture_mouse and DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if not capture_mouse or DisplayServer.get_name() == "headless":
		return
	if event.is_action_pressed(&"ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		var click := event as InputEventMouseButton
		if click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _physics_process(delta: float) -> void:
	if Input.is_action_just_pressed(&"restart_checkpoint"):
		restart_checkpoint()
	if is_dead:
		velocity = Vector3.ZERO
		return
	_poll_input()
	_update_timers(delta)
	_siphon_budget = minf(
		_siphon_budget + combat_data.siphon_cap_per_second * delta,
		combat_data.siphon_cap_per_second
	)
	if _lunge_timer > 0.0:
		_update_lunge(delta)
	else:
		state_machine.physics_update(delta)
	dash_requested = false
	slide_requested = false


func _poll_input() -> void:
	var move_input := Vector2(
		Input.get_axis(&"move_left", &"move_right"), Input.get_axis(&"move_forward", &"move_back")
	)
	if move_input.length_squared() > 1.0:
		move_input = move_input.normalized()
	var direction := Basis(Vector3.UP, head.yaw) * Vector3(move_input.x, 0.0, move_input.y)
	if direction.length_squared() > 0.0:
		wish_direction = direction.normalized()
	else:
		wish_direction = Vector3.ZERO
	if Input.is_action_just_pressed(&"jump"):
		buffer_jump()
	if Input.is_action_just_pressed(&"dash"):
		request_dash()
	if Input.is_action_just_pressed(&"slide"):
		request_slide()


func teleport_to(new_position: Vector3) -> void:
	global_position = new_position
	velocity = Vector3.ZERO
	_lunge_velocity = Vector3.ZERO
	_lunge_timer = 0.0
	jump_buffer_timer = 0.0
	coyote_timer = 0.0
	wall_jumps_used = 0
	wall_jump_lockout_timer = 0.0
	state_machine.transition_to(&"air")
	move_and_slide()
	reset_physics_interpolation()
	head.snap_to_target()


func set_checkpoint(new_position: Vector3, new_yaw: float) -> void:
	_spawn_position = new_position
	_spawn_yaw = new_yaw
	_spawn_pitch = 0.0


func restart_checkpoint() -> void:
	is_dead = false
	_lunge_velocity = Vector3.ZERO
	_lunge_timer = 0.0
	_siphon_budget = combat_data.siphon_cap_per_second
	health.revive_full()
	for node: Node in get_tree().get_nodes_in_group(&"arenas"):
		if node is Arena:
			var arena := node as Arena
			if arena.is_active:
				arena.reset_arena()
	if weapon_holder.active_weapon != null:
		weapon_holder.active_weapon.cancel_input()
	if weapon_holder.melee_weapon != null:
		weapon_holder.melee_weapon.cancel_input()
	head.reset_look(_spawn_yaw, _spawn_pitch)
	teleport_to(_spawn_position)


func _update_timers(delta: float) -> void:
	if is_on_floor():
		coyote_timer = movement_data.coyote_time
		wall_jumps_used = 0
	else:
		coyote_timer = maxf(coyote_timer - delta, 0.0)
	jump_buffer_timer = maxf(jump_buffer_timer - delta, 0.0)
	wall_jump_lockout_timer = maxf(wall_jump_lockout_timer - delta, 0.0)


func buffer_jump() -> void:
	jump_buffer_timer = movement_data.jump_buffer_time


func request_dash() -> void:
	dash_requested = true


func request_slide() -> void:
	slide_requested = true


func has_buffered_jump() -> bool:
	return jump_buffer_timer > 0.0


func consume_jump_buffer() -> void:
	jump_buffer_timer = 0.0


func can_coyote_jump() -> bool:
	return coyote_timer > 0.0


func consume_coyote() -> void:
	coyote_timer = 0.0


func can_wall_jump() -> bool:
	if is_on_floor():
		return false
	if wall_jumps_used >= movement_data.max_wall_jumps:
		return false
	if not is_on_wall():
		return false
	return absf(get_wall_normal().y) < 0.5


func get_jump_velocity() -> float:
	return PlayerMotor.jump_velocity(movement_data.gravity, movement_data.jump_height)


func is_running() -> bool:
	return Input.is_action_pressed(&"run") and wish_direction != Vector3.ZERO


func get_move_speed() -> float:
	if is_running():
		return movement_data.run_speed
	return movement_data.walk_speed


func get_horizontal_velocity() -> Vector3:
	return Vector3(velocity.x, 0.0, velocity.z)


func get_horizontal_speed() -> float:
	return Vector2(velocity.x, velocity.z).length()


func get_forward_direction() -> Vector3:
	return Vector3(-sin(head.yaw), 0.0, -cos(head.yaw))


func get_slide_direction() -> Vector3:
	var horizontal := get_horizontal_velocity()
	if horizontal.length_squared() > 0.01:
		return horizontal.normalized()
	return wish_direction


func get_dash_direction() -> Vector3:
	if wish_direction != Vector3.ZERO:
		return wish_direction
	var horizontal := get_horizontal_velocity()
	if horizontal.length_squared() > 0.01:
		return horizontal.normalized()
	return get_forward_direction()


func get_aim_origin() -> Vector3:
	return head.camera.global_position


func get_aim_direction() -> Vector3:
	return -head.camera.global_transform.basis.z.normalized()


func is_invulnerable_now() -> bool:
	return is_invulnerable or is_dead


func add_shake(amount: float) -> void:
	if head != null:
		head.add_shake(amount)


func try_parry(info: DamageInfo) -> bool:
	if is_dead or info == null:
		return false
	if not weapon_holder.try_parry(info):
		return false
	health.add_armour(combat_data.parry_armour_gain)
	if style != null:
		style.add_parry()
	add_shake(combat_data.parry_shake)
	var fx := CombatFx.active(get_tree())
	if fx != null:
		var position := info.position if info.position != Vector3.ZERO else global_position
		fx.play_sfx(&"sfx_parry", position)
		fx.hitstop()
	return true


func on_hurt(_info: DamageInfo, _dealt: float) -> void:
	if style != null:
		style.on_player_damaged()
	add_shake(HURT_SHAKE)
	var fx := CombatFx.active(get_tree())
	if fx != null:
		fx.play_sfx(&"sfx_player_hurt", head.camera.global_position)


func on_dealt_damage(dealt: float, target_position: Vector3) -> float:
	if is_dead or dealt <= 0.0 or combat_data == null:
		return 0.0
	if global_position.distance_to(target_position) > combat_data.siphon_range:
		return 0.0
	var heal_amount := minf(dealt * combat_data.siphon_ratio, _siphon_budget)
	if heal_amount <= 0.0:
		return 0.0
	_siphon_budget -= heal_amount
	health.heal(heal_amount)
	return heal_amount


func on_enemy_killed(enemy_data: EnemyData, info: DamageInfo) -> void:
	if style == null or enemy_data == null:
		return
	var weapon_id := info.weapon_id if info != null else &""
	style.add_kill(enemy_data.style_points, weapon_id, not is_on_floor())


func _on_died() -> void:
	is_dead = true
	velocity = Vector3.ZERO
	_lunge_velocity = Vector3.ZERO
	_lunge_timer = 0.0
	if weapon_holder.active_weapon != null:
		weapon_holder.active_weapon.cancel_input()
	if weapon_holder.melee_weapon != null:
		weapon_holder.melee_weapon.cancel_input()


func start_lunge(direction: Vector3, speed: float, duration: float) -> void:
	if is_dead:
		return
	var flat := Vector3(direction.x, 0.0, direction.z)
	if flat.length_squared() <= 0.0001:
		return
	_lunge_velocity = flat.normalized() * speed
	_lunge_timer = duration


func stop_lunge() -> void:
	_lunge_timer = 0.0
	_lunge_velocity = Vector3.ZERO
	if is_dead:
		return
	velocity.x = 0.0
	velocity.z = 0.0
	state_machine.transition_to(&"ground" if is_on_floor() else &"air")


func is_lunging() -> bool:
	return _lunge_timer > 0.0


func _update_lunge(delta: float) -> void:
	_lunge_timer -= delta
	velocity = Vector3(_lunge_velocity.x, 0.0, _lunge_velocity.z)
	move_and_slide()
	if _lunge_timer <= 0.0:
		_lunge_timer = 0.0
		stop_lunge()
