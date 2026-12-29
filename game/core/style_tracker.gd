class_name StyleTracker
extends Node

signal changed(rank_name: String, points: float, max_points: float)
signal rank_changed(rank_name: String)

@export var style_data: StyleData

var points: float = 0.0
var rank_index: int = 0
var kills: int = 0
var parries: int = 0
var best_rank_index: int = 0
var elapsed_time: float = 0.0

var _last_weapon_id: StringName = &""
var _repeat_count: int = 0
var _multikill_timer: float = 0.0
var _multikill_count: int = 0


func _ready() -> void:
	if style_data == null:
		style_data = StyleData.new()
	_emit_changed()


func _physics_process(delta: float) -> void:
	elapsed_time += delta
	if _multikill_timer > 0.0:
		_multikill_timer = maxf(_multikill_timer - delta, 0.0)
		if _multikill_timer <= 0.0:
			_multikill_count = 0
	if points > 0.0:
		points = maxf(points - style_data.drain_per_second * delta, 0.0)
		_refresh_rank()
		_emit_changed()


func add_kill(base_points: int, weapon_id: StringName, airborne: bool = false) -> float:
	kills += 1
	if _multikill_timer > 0.0:
		_multikill_count += 1
	else:
		_multikill_count = 1
	_multikill_timer = style_data.multikill_window

	var freshness := _weapon_freshness(weapon_id)
	var multiplier := freshness
	if airborne:
		multiplier *= style_data.airborne_bonus
	if _multikill_count > 1:
		multiplier += style_data.multikill_bonus * float(_multikill_count - 1)
	var gained := float(base_points) * multiplier
	add_points(gained)
	return gained


func add_parry() -> float:
	parries += 1
	add_points(style_data.parry_points)
	return style_data.parry_points


func on_player_damaged() -> void:
	points = maxf(points - style_data.damage_drop_points, 0.0)
	_refresh_rank()
	_emit_changed()


func add_points(amount: float) -> void:
	if amount <= 0.0:
		return
	points = clampf(points + amount, 0.0, style_data.max_points)
	_refresh_rank()
	_emit_changed()


func get_rank_name() -> String:
	if style_data.rank_names.is_empty():
		return "D"
	return style_data.rank_names[clampi(rank_index, 0, style_data.rank_names.size() - 1)]


func get_best_rank_name() -> String:
	if style_data.rank_names.is_empty():
		return "D"
	return style_data.rank_names[clampi(best_rank_index, 0, style_data.rank_names.size() - 1)]


func get_grade() -> String:
	if best_rank_index >= 5:
		return "S"
	if best_rank_index >= 3:
		return "A"
	if best_rank_index >= 2:
		return "B"
	if best_rank_index >= 1:
		return "C"
	return "D"


func reset_run() -> void:
	points = 0.0
	rank_index = 0
	kills = 0
	parries = 0
	best_rank_index = 0
	elapsed_time = 0.0
	_last_weapon_id = &""
	_repeat_count = 0
	_multikill_timer = 0.0
	_multikill_count = 0
	_emit_changed()


func _weapon_freshness(weapon_id: StringName) -> float:
	if weapon_id == _last_weapon_id and weapon_id != &"":
		_repeat_count += 1
	else:
		_last_weapon_id = weapon_id
		_repeat_count = 0
	return maxf(
		1.0 - float(_repeat_count) * style_data.repeat_penalty_step, style_data.repeat_penalty_min
	)


func _refresh_rank() -> void:
	var previous := rank_index
	var next_index := 0
	for i: int in style_data.rank_thresholds.size():
		if points >= style_data.rank_thresholds[i]:
			next_index = i
	rank_index = next_index
	if rank_index > best_rank_index:
		best_rank_index = rank_index
	if rank_index != previous:
		rank_changed.emit(get_rank_name())


func _emit_changed() -> void:
	changed.emit(get_rank_name(), points, style_data.max_points)
