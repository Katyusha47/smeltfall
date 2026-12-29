class_name StateMachine
extends Node

signal state_changed(previous: StringName, current: StringName)

@export var initial_state: StringName = &"ground"

var current: PlayerState
var states: Dictionary[StringName, PlayerState] = {}


func setup(host: Player) -> void:
	for child in get_children():
		var state := child as PlayerState
		if state == null:
			continue
		var key := StringName(String(state.name).to_lower())
		state.player = host
		state.machine = self
		states[key] = state
	if states.is_empty():
		push_error("StateMachine has no states")
		return
	var start: StringName = initial_state
	if not states.has(start):
		push_error("StateMachine missing initial state: %s" % start)
		return
	current = states[start]
	current.enter()


func transition_to(state_name: StringName) -> void:
	var next := states.get(state_name) as PlayerState
	if next == null:
		push_error("StateMachine missing state: %s" % state_name)
		return
	if next == current:
		return
	var previous_name: StringName = &""
	if current != null:
		previous_name = StringName(String(current.name).to_lower())
		current.exit()
	current = next
	next.enter()
	state_changed.emit(previous_name, state_name)


func physics_update(delta: float) -> void:
	if current != null:
		current.physics_update(delta)


func current_state_name() -> StringName:
	if current == null:
		return &""
	return StringName(String(current.name).to_lower())
