class_name StaminaComponent
extends Node

signal changed(current: float, maximum: float)

@export var max_stamina: float = 3.0
@export var regen_rate: float = 0.7

var current: float


func _ready() -> void:
	current = max_stamina


func _physics_process(delta: float) -> void:
	refill(delta)


func configure(p_max_stamina: float, p_regen_rate: float) -> void:
	max_stamina = p_max_stamina
	regen_rate = p_regen_rate
	current = max_stamina
	changed.emit(current, max_stamina)


func refill(delta: float) -> void:
	if current >= max_stamina:
		return
	current = minf(current + regen_rate * delta, max_stamina)
	changed.emit(current, max_stamina)


func can_spend(amount: float) -> bool:
	return current >= amount


func spend(amount: float) -> bool:
	if not can_spend(amount):
		return false
	current -= amount
	changed.emit(current, max_stamina)
	return true
