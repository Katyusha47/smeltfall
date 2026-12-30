class_name Hud
extends CanvasLayer

var _player: Player

@onready var _health_label: Label = %HealthLabel
@onready var _armour_label: Label = %ArmourLabel
@onready var _stamina_label: Label = %StaminaLabel
@onready var _weapon_label: Label = %WeaponLabel
@onready var _style_rank_label: Label = %StyleRankLabel
@onready var _style_bar: ProgressBar = %StyleBar
@onready var _status_label: Label = %StatusLabel
@onready var _grade_panel: PanelContainer = %GradePanel
@onready var _grade_label: Label = %GradeLabel
@onready var _stats_label: Label = %StatsLabel
@onready var _retry_button: Button = %RetryButton


func _ready() -> void:
	_grade_panel.visible = false
	_retry_button.pressed.connect(_on_retry_pressed)
	_player = get_tree().get_first_node_in_group(&"player") as Player
	if _player != null:
		if _player.style != null:
			_player.style.changed.connect(_on_style_changed)
			_on_style_changed(
				_player.style.get_rank_name(),
				_player.style.points,
				_player.style.style_data.max_points
			)
	_connect_level_nodes.call_deferred()


func _process(_delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		return
	_health_label.text = "HP %d" % ceili(_player.health.current)
	_armour_label.text = "AR %d" % ceili(_player.health.armour)
	_stamina_label.text = "ST %.1f" % _player.stamina.current
	_update_weapon_label()


func _update_weapon_label() -> void:
	var weapon := _player.weapon_holder.active_weapon
	if weapon == null or weapon.weapon_data == null:
		_weapon_label.text = ""
		return
	var text := "[%d] %s" % [weapon.slot, weapon.weapon_data.display_name]
	if weapon is RailSpike:
		var rail := weapon as RailSpike
		if not rail.is_ready_to_fire():
			text += " (%.1fs)" % rail.get_recharge_remaining()
	_weapon_label.text = text


func _on_style_changed(rank_name: String, points: float, max_points: float) -> void:
	_style_rank_label.text = rank_name
	_style_bar.max_value = max_points
	_style_bar.value = points


func _connect_level_nodes() -> void:
	var tree := get_tree()
	if tree == null:
		return
	for node: Node in tree.get_nodes_in_group(&"arenas"):
		if node is Arena:
			var arena := node as Arena
			arena.wave_started.connect(
				func(wave: int, total: int) -> void:
					set_status("%s  WAVE %d/%d" % [arena.arena_name, wave, total])
			)
			arena.cleared.connect(
				func(arena_name: String) -> void: set_status("%s CLEARED" % arena_name)
			)
	for node: Node in tree.get_nodes_in_group(&"checkpoints"):
		if node is Checkpoint:
			var cp := node as Checkpoint
			cp.reached.connect(
				func(cp_name: String) -> void: set_status("CHECKPOINT: %s" % cp_name)
			)
	for node: Node in tree.get_nodes_in_group(&"level_exits"):
		if node is LevelExit:
			var exit_node := node as LevelExit
			exit_node.completed.connect(show_level_grade)


func set_status(text: String) -> void:
	if _status_label != null:
		_status_label.text = text


func show_level_grade() -> void:
	if _player == null or _player.style == null:
		return
	var style := _player.style
	_grade_label.text = "GRADE: %s" % style.get_grade()
	_stats_label.text = (
		"TIME: %.1fs   KILLS: %d   STYLE: %s"
		% [style.elapsed_time, style.kills, style.get_best_rank_name()]
	)
	_grade_panel.visible = true
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _on_retry_pressed() -> void:
	var tree := get_tree()
	if tree != null:
		tree.reload_current_scene()
