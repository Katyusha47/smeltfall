class_name EnemyData
extends Resource

@export var id: StringName = &""
@export var display_name: String = ""
@export var max_health: float = 30.0
@export var armour: int = 1
@export var move_speed: float = 7.0
@export var strafe_speed: float = 0.0
@export var preferred_range: float = 0.0
@export var attack_damage: float = 12.0
@export var attack_power: int = 1
@export var attack_range: float = 2.2
@export var tell_duration: float = 0.4
@export var recover_duration: float = 0.6
@export var attack_cooldown: float = 0.6
@export var stagger_duration: float = 0.6
@export var style_points: int = 100
@export var gravity: float = 30.0
@export var separation_radius: float = 1.2
@export var projectile_scene: PackedScene
@export var projectile_speed: float = 8.0
@export var projectile_pool_size: int = 8
@export var projectile_lifetime: float = 6.0
@export var body_color: Color = Color(0.55, 0.18, 0.16, 1.0)
@export var tell_color: Color = Color(1.0, 0.95, 0.7, 1.0)
@export var hover_height: float = 0.0
@export var front_shield_angle_degrees: float = 0.0
@export var front_shield_multiplier: float = 1.0
@export var front_shield_pierce_power: int = 5
@export var charge_speed: float = 0.0
@export var charge_duration: float = 0.0
