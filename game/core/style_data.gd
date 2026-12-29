class_name StyleData
extends Resource

@export
var rank_names: PackedStringArray = PackedStringArray(["D", "C", "B", "A", "S", "SS", "SSS"])
@export var rank_thresholds: PackedFloat32Array = PackedFloat32Array(
	[0.0, 100.0, 250.0, 450.0, 700.0, 1000.0, 1400.0]
)
@export var max_points: float = 1600.0
@export var drain_per_second: float = 45.0
@export var damage_drop_points: float = 200.0
@export var parry_points: float = 150.0
@export var airborne_bonus: float = 1.5
@export var multikill_window: float = 1.5
@export var multikill_bonus: float = 0.5
@export var repeat_penalty_step: float = 0.25
@export var repeat_penalty_min: float = 0.25
