class_name WeaponHolder
extends Node3D

var player: Player
var weapons: Array[Weapon] = []
var active_weapon: Weapon
var melee_weapon: Weapon

var _current_slot: int = -1


func setup(p_player: Player) -> void:
	player = p_player
	weapons.clear()
	for child: Node in get_children():
		var weapon := child as Weapon
		if weapon != null:
			weapons.append(weapon)
	weapons.sort_custom(func(a: Weapon, b: Weapon) -> bool: return a.slot < b.slot)
	melee_weapon = null
	active_weapon = null
	_current_slot = -1
	for weapon: Weapon in weapons:
		weapon.setup(self, player)
		weapon.visible = false
		weapon.is_equipped = false
		if weapon.slot == 0:
			melee_weapon = weapon
	if melee_weapon != null:
		melee_weapon.equip()
	_equip_first_gun()


func _equip_first_gun() -> void:
	for weapon: Weapon in weapons:
		if weapon.slot >= 1:
			_current_slot = weapon.slot
			active_weapon = weapon
			active_weapon.equip()
			return


func _physics_process(_delta: float) -> void:
	if player == null:
		return
	if player.is_dead:
		if active_weapon != null:
			active_weapon.cancel_input()
		if melee_weapon != null:
			melee_weapon.cancel_input()
		return
	_poll_switch()
	_poll_combat()


func _poll_switch() -> void:
	for index: int in 4:
		var action := StringName("weapon_%d" % (index + 1))
		if Input.is_action_just_pressed(action):
			switch_to_slot(index + 1)
			return
	if Input.is_action_just_pressed(&"weapon_next"):
		next_weapon()
	elif Input.is_action_just_pressed(&"weapon_prev"):
		previous_weapon()


func _poll_combat() -> void:
	if active_weapon != null:
		if Input.is_action_just_pressed(&"fire"):
			active_weapon.primary_pressed()
		if Input.is_action_just_released(&"fire"):
			active_weapon.primary_released()
		if Input.is_action_just_pressed(&"alt_fire"):
			active_weapon.alt_pressed()
		if Input.is_action_just_released(&"alt_fire"):
			active_weapon.alt_released()
	if melee_weapon != null:
		if Input.is_action_just_pressed(&"melee"):
			melee_weapon.primary_pressed()
		if Input.is_action_just_released(&"melee"):
			melee_weapon.primary_released()


func switch_to_slot(slot: int) -> bool:
	if slot < 1:
		return false
	var next := get_weapon_in_slot(slot)
	if next == null or next == active_weapon:
		return false
	if active_weapon != null:
		active_weapon.holster()
	_current_slot = slot
	active_weapon = next
	active_weapon.equip()
	return true


func next_weapon() -> void:
	_step_weapon(1)


func previous_weapon() -> void:
	_step_weapon(-1)


func _step_weapon(direction: int) -> void:
	var slots: Array[int] = []
	for weapon: Weapon in weapons:
		if weapon.slot >= 1:
			slots.append(weapon.slot)
	if slots.size() <= 1:
		return
	var current_index := slots.find(_current_slot)
	var next_index := wrapi(current_index + direction, 0, slots.size())
	switch_to_slot(slots[next_index])


func get_weapon_in_slot(slot: int) -> Weapon:
	for weapon: Weapon in weapons:
		if weapon.slot == slot:
			return weapon
	return null


func get_active_slot() -> int:
	return _current_slot


func try_parry(info: DamageInfo) -> bool:
	if melee_weapon == null:
		return false
	return melee_weapon.try_parry(info)
