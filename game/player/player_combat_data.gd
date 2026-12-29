class_name PlayerCombatData
extends Resource

@export var max_health: float = 100.0
@export var max_armour: float = 100.0
@export var armour_absorption: float = 0.6
@export var starting_armour: float = 0.0
@export var parry_window: float = 0.15
# Not fixed by GDD: parry grants a slice of armour so it feeds the same pool as pickups.
@export var parry_armour_gain: float = 12.0
@export var parry_shake: float = 0.35
@export var cleaver_damage: float = 20.0
@export var cleaver_power: int = 3
@export var cleaver_range: float = 2.6
@export var cleaver_arc_degrees: float = 70.0
@export var cleaver_cooldown: float = 0.35
@export var lunge_hold_time: float = 0.4
@export var lunge_range: float = 9.0
@export var lunge_speed: float = 24.0
@export var lunge_duration: float = 0.22
@export var lunge_damage_multiplier: float = 1.5
@export var lunge_contact_radius: float = 1.6
@export var lunge_aim_degrees: float = 30.0
@export var siphon_range: float = 4.0
@export var siphon_ratio: float = 0.25
@export var siphon_cap_per_second: float = 20.0
