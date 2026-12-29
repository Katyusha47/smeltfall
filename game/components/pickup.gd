class_name Pickup
extends Area3D

signal collected(kind: Kind, amount: float)

enum Kind { HEALTH, ARMOUR }

@export var kind: Kind = Kind.HEALTH
@export var amount: float = 25.0

var _used: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if _used:
		return
	var player := body as Player
	if player == null or player.is_dead:
		return
	if not _apply(player):
		return
	_used = true
	collected.emit(kind, amount)
	visible = false
	set_deferred(&"monitoring", false)
	queue_free()


func _apply(player: Player) -> bool:
	if kind == Kind.HEALTH:
		if player.health.current >= player.health.max_health:
			return false
		player.health.heal(amount)
		return true
	if player.health.armour >= player.health.max_armour:
		return false
	player.health.add_armour(amount)
	return true
