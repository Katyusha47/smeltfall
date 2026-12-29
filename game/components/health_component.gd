class_name HealthComponent
extends Node

signal damaged(amount: float, current: float)
signal died
signal armour_changed(current: float, maximum: float)

@export var max_health: float = 100.0
@export var max_armour: float = 100.0
@export var armour_absorption: float = 0.6

var current: float
var armour: float = 0.0
var is_dead: bool = false


func _ready() -> void:
	if current <= 0.0 and not is_dead:
		current = max_health


func configure(p_max_health: float, starting_armour: float = 0.0) -> void:
	max_health = p_max_health
	current = max_health
	armour = clampf(starting_armour, 0.0, max_armour)
	is_dead = false
	armour_changed.emit(armour, max_armour)


func take_damage(amount: float) -> float:
	if is_dead or amount <= 0.0:
		return 0.0
	var remaining := amount
	if armour > 0.0:
		var absorbed := minf(remaining * armour_absorption, armour)
		armour -= absorbed
		remaining -= absorbed
		armour_changed.emit(armour, max_armour)
	var applied := minf(remaining, current)
	current -= applied
	if applied > 0.0:
		damaged.emit(applied, current)
	if current <= 0.0:
		current = 0.0
		is_dead = true
		died.emit()
	return applied


func add_armour(amount: float) -> void:
	if is_dead or amount <= 0.0:
		return
	var previous := armour
	armour = clampf(armour + amount, 0.0, max_armour)
	if armour != previous:
		armour_changed.emit(armour, max_armour)


func heal(amount: float) -> void:
	if is_dead or amount <= 0.0:
		return
	current = minf(current + amount, max_health)


func revive_full() -> void:
	is_dead = false
	current = max_health
	armour = 0.0
	armour_changed.emit(armour, max_armour)
