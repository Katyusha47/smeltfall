class_name Checkpoint
extends Area3D

signal reached(checkpoint_name: String)

@export var checkpoint_name: String = "Checkpoint"
@export var spawn_yaw: float = 0.0

var activated: bool = false


func _ready() -> void:
	add_to_group(&"checkpoints")
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if activated:
		return
	var player := body as Player
	if player == null:
		return
	activated = true
	player.set_checkpoint(global_position, spawn_yaw)
	reached.emit(checkpoint_name)
