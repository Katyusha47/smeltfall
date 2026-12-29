class_name PlayerHurtbox
extends Hurtbox

var player: Node


func setup_player(p_player: Node) -> void:
	player = p_player
	setup(player.get("health") as HealthComponent, 0, player)


func receive(info: DamageInfo) -> float:
	if player == null:
		return 0.0
	if info != null and info.is_parryable and bool(player.call(&"try_parry", info)):
		return 0.0
	var dealt := super.receive(info)
	if dealt > 0.0:
		player.call(&"on_hurt", info, dealt)
	return dealt
