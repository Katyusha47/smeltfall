class_name PlayerState
extends Node

var player: Player
var machine: StateMachine


func enter() -> void:
	pass


func exit() -> void:
	pass


func physics_update(_delta: float) -> void:
	pass


func try_start_dash() -> bool:
	if not player.dash_requested:
		return false
	if not player.stamina.spend(player.movement_data.dash_stamina_cost):
		return false
	machine.transition_to(&"dash")
	return true
