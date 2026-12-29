class_name LevelExit
extends Area3D

signal completed

var _triggered: bool = false


func _ready() -> void:
	add_to_group(&"level_exits")
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if _triggered:
		return
	if body is Player:
		_triggered = true
		completed.emit()
