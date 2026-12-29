class_name WeaponData
extends Resource

@export var id: StringName = &""
@export var display_name: String = ""
@export var damage: float = 10.0
@export var power: int = 2
@export var fire_interval: float = 0.12
@export var spread_degrees: float = 0.4
@export var pellet_count: int = 1
@export var projectile_scene: PackedScene
@export var projectile_speed: float = 40.0
@export var splash_radius: float = 2.0
@export var splash_fraction: float = 0.5
@export var recharge_time: float = 0.0
@export var shake_amount: float = 0.12
@export var pool_size: int = 24
@export var projectile_lifetime: float = 3.0
@export var alt_damage_min: float = 20.0
@export var alt_damage_max: float = 40.0
@export var alt_power: int = 3
@export var alt_charge_time: float = 1.0
@export var alt_cooldown: float = 0.55
@export var alt_spread_degrees: float = 0.2
@export var alt_splash_radius: float = 3.0
@export var alt_splash_fraction: float = 0.75
@export var alt_shake_amount: float = 0.3
@export var range_distance: float = 80.0
@export var pull_radius: float = 0.0
@export var pull_force: float = 0.0
@export var alt_knockback: float = 0.0
