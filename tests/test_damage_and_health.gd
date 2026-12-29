extends GutTest


class InvulnEntity:
	extends Node
	var flag: bool = true

	func is_invulnerable_now() -> bool:
		return flag


class StubPlayer:
	extends Node
	var health: HealthComponent
	var parry_ok: bool = false
	var parry_calls: int = 0
	var hurt_calls: int = 0

	func try_parry(_info: DamageInfo) -> bool:
		parry_calls += 1
		return parry_ok

	func on_hurt(_info: DamageInfo, _dealt: float) -> void:
		hurt_calls += 1


func _make_health(max_health: float = 100.0, armour: float = 0.0) -> HealthComponent:
	var health := HealthComponent.new()
	add_child_autofree(health)
	health.max_armour = 100.0
	health.armour_absorption = 0.6
	health.configure(max_health, armour)
	return health


func _make_info(amount: float, power: int = 1, parryable: bool = false) -> DamageInfo:
	var info := DamageInfo.new()
	info.amount = amount
	info.power = power
	info.is_parryable = parryable
	return info


func test_power_vs_armour_multiplier_table() -> void:
	assert_eq(DamageInfo.power_multiplier(3, 1), 1.0)
	assert_eq(DamageInfo.power_multiplier(2, 2), 1.0)
	assert_eq(DamageInfo.power_multiplier(4, 2), 1.0)
	assert_almost_eq(DamageInfo.power_multiplier(1, 2), 0.6, 0.0001)
	assert_almost_eq(DamageInfo.power_multiplier(2, 4), 0.25, 0.0001)
	assert_almost_eq(DamageInfo.power_multiplier(1, 3), 0.25, 0.0001)
	assert_almost_eq(DamageInfo.power_multiplier(1, 5), 0.25, 0.0001)


func test_health_armour_absorbs_sixty_percent() -> void:
	var health := _make_health(100.0, 40.0)
	watch_signals(health)
	var applied := health.take_damage(50.0)
	assert_almost_eq(applied, 20.0, 0.001)
	assert_almost_eq(health.armour, 10.0, 0.001)
	assert_almost_eq(health.current, 80.0, 0.001)
	assert_signal_emit_count(health, "armour_changed", 1)
	assert_signal_emit_count(health, "damaged", 1)
	assert_signal_emitted_with_parameters(health, "damaged", [20.0, 80.0], 0)
	applied = health.take_damage(50.0)
	assert_almost_eq(applied, 40.0, 0.001)
	assert_almost_eq(health.armour, 0.0, 0.001)
	assert_almost_eq(health.current, 40.0, 0.001)


func test_health_signals_and_death() -> void:
	var health := _make_health(100.0, 0.0)
	watch_signals(health)
	assert_eq(health.take_damage(0.0), 0.0)
	assert_eq(health.take_damage(-5.0), 0.0)
	assert_signal_emit_count(health, "damaged", 0)
	var applied := health.take_damage(150.0)
	assert_almost_eq(applied, 100.0, 0.001)
	assert_true(health.is_dead)
	assert_eq(health.current, 0.0)
	assert_signal_emit_count(health, "damaged", 1)
	assert_signal_emit_count(health, "died", 1)
	assert_eq(health.take_damage(10.0), 0.0)
	assert_signal_emit_count(health, "damaged", 1)
	assert_almost_eq(health.current, 0.0, 0.001)


func test_health_add_armour_clamps_and_ignores_dead() -> void:
	var health := _make_health(100.0, 90.0)
	watch_signals(health)
	health.add_armour(20.0)
	assert_almost_eq(health.armour, 100.0, 0.001)
	assert_signal_emit_count(health, "armour_changed", 1)
	health.add_armour(5.0)
	assert_almost_eq(health.armour, 100.0, 0.001)
	assert_signal_emit_count(health, "armour_changed", 1)
	health.add_armour(0.0)
	health.add_armour(-5.0)
	assert_signal_emit_count(health, "armour_changed", 1)
	health.configure(100.0, 0.0)
	health.add_armour(12.0)
	assert_almost_eq(health.armour, 12.0, 0.001)
	health.take_damage(1000.0)
	assert_true(health.is_dead)
	health.add_armour(30.0)
	assert_almost_eq(health.armour, 0.0, 0.001)


func test_health_revive_full_resets() -> void:
	var health := _make_health(100.0, 50.0)
	health.take_damage(1000.0)
	assert_true(health.is_dead)
	watch_signals(health)
	health.revive_full()
	assert_false(health.is_dead)
	assert_almost_eq(health.current, 100.0, 0.001)
	assert_almost_eq(health.armour, 0.0, 0.001)
	assert_signal_emit_count(health, "armour_changed", 1)
	health.heal(10.0)
	assert_almost_eq(health.current, 100.0, 0.001)
	health.take_damage(10.0)
	health.heal(4.0)
	assert_almost_eq(health.current, 94.0, 0.001)


func test_hurtbox_applies_power_multiplier() -> void:
	var health := _make_health(100.0, 0.0)
	var hurtbox := Hurtbox.new()
	add_child_autofree(hurtbox)
	hurtbox.setup(health, 2)
	hurtbox.position = Vector3(1.0, 2.0, 3.0)
	assert_eq(hurtbox.get_center(), Vector3(1.0, 2.0, 3.0))
	watch_signals(hurtbox)
	assert_almost_eq(hurtbox.receive(_make_info(10.0, 2)), 10.0, 0.001)
	assert_almost_eq(health.current, 90.0, 0.001)
	assert_almost_eq(hurtbox.receive(_make_info(10.0, 1)), 6.0, 0.001)
	assert_almost_eq(health.current, 84.0, 0.001)
	assert_almost_eq(hurtbox.receive(_make_info(10.0, 0)), 2.5, 0.001)
	assert_almost_eq(health.current, 81.5, 0.001)
	assert_signal_emit_count(hurtbox, "damaged", 3)


func test_hurtbox_rejects_invalid_and_invulnerable() -> void:
	var health := _make_health(100.0, 0.0)
	var hurtbox := Hurtbox.new()
	add_child_autofree(hurtbox)
	hurtbox.setup(health, 1)
	assert_eq(hurtbox.receive(null), 0.0)
	assert_eq(hurtbox.receive(_make_info(0.0, 3)), 0.0)
	assert_eq(hurtbox.receive(_make_info(-4.0, 3)), 0.0)
	assert_almost_eq(health.current, 100.0, 0.001)
	hurtbox.invulnerable = true
	assert_eq(hurtbox.receive(_make_info(10.0, 3)), 0.0)
	hurtbox.invulnerable = false
	assert_almost_eq(hurtbox.receive(_make_info(10.0, 3)), 10.0, 0.001)
	health.take_damage(1000.0)
	assert_eq(hurtbox.receive(_make_info(10.0, 3)), 0.0)


func test_hurtbox_uses_entity_invulnerability_hook() -> void:
	var health := _make_health(100.0, 0.0)
	var entity := InvulnEntity.new()
	add_child_autofree(entity)
	var hurtbox := Hurtbox.new()
	add_child_autofree(hurtbox)
	hurtbox.setup(health, 1, entity)
	assert_eq(hurtbox.receive(_make_info(10.0, 3)), 0.0)
	entity.flag = false
	assert_almost_eq(hurtbox.receive(_make_info(10.0, 3)), 10.0, 0.001)


func test_player_hurtbox_parries_parryable_damage() -> void:
	var stub := StubPlayer.new()
	add_child_autofree(stub)
	var health := HealthComponent.new()
	stub.add_child(health)
	health.configure(100.0, 0.0)
	stub.health = health
	var hurtbox := PlayerHurtbox.new()
	add_child_autofree(hurtbox)
	hurtbox.setup_player(stub)
	stub.parry_ok = true
	var info := _make_info(12.0, 3, true)
	assert_eq(hurtbox.receive(info), 0.0)
	assert_eq(stub.parry_calls, 1)
	assert_eq(stub.hurt_calls, 0)
	assert_almost_eq(health.current, 100.0, 0.001)
	stub.parry_ok = false
	assert_almost_eq(hurtbox.receive(info), 12.0, 0.001)
	assert_eq(stub.parry_calls, 2)
	assert_eq(stub.hurt_calls, 1)
	assert_almost_eq(health.current, 88.0, 0.001)
	var normal := _make_info(12.0, 3, false)
	assert_almost_eq(hurtbox.receive(normal), 12.0, 0.001)
	assert_eq(stub.parry_calls, 2)
	assert_eq(stub.hurt_calls, 2)


func test_combat_data_matches_gdd_values() -> void:
	var combat := load("res://data/player_combat.tres") as PlayerCombatData
	assert_not_null(combat)
	assert_eq(combat.max_health, 100.0)
	assert_eq(combat.max_armour, 100.0)
	assert_eq(combat.armour_absorption, 0.6)
	assert_eq(combat.starting_armour, 0.0)
	assert_eq(combat.parry_window, 0.15)
	assert_eq(combat.parry_armour_gain, 12.0)
	assert_eq(combat.cleaver_damage, 20.0)
	assert_eq(combat.cleaver_power, 3)
	assert_eq(combat.cleaver_range, 2.6)
	assert_eq(combat.cleaver_arc_degrees, 70.0)
	assert_eq(combat.cleaver_cooldown, 0.35)
	assert_eq(combat.lunge_hold_time, 0.4)
	assert_eq(combat.lunge_range, 9.0)
	assert_eq(combat.lunge_speed, 24.0)
	assert_eq(combat.lunge_duration, 0.22)
	assert_eq(combat.lunge_damage_multiplier, 1.5)
	assert_eq(combat.lunge_contact_radius, 1.6)
	assert_eq(combat.lunge_aim_degrees, 30.0)


func test_weapon_and_enemy_data_match_gdd() -> void:
	var gun := load("res://data/weapon_rivet_gun.tres") as WeaponData
	assert_not_null(gun)
	assert_eq(gun.id, &"rivet_gun")
	assert_eq(gun.damage, 10.0)
	assert_eq(gun.power, 2)
	assert_eq(gun.fire_interval, 0.12)
	assert_eq(gun.projectile_speed, 40.0)
	assert_eq(gun.splash_radius, 2.0)
	assert_eq(gun.splash_fraction, 0.5)
	assert_eq(gun.shake_amount, 0.12)
	assert_eq(gun.pool_size, 24)
	assert_eq(gun.projectile_lifetime, 3.0)
	assert_eq(gun.alt_damage_min, 20.0)
	assert_eq(gun.alt_damage_max, 40.0)
	assert_eq(gun.alt_power, 3)
	assert_eq(gun.alt_charge_time, 1.0)
	assert_eq(gun.alt_cooldown, 0.55)
	assert_eq(gun.alt_splash_radius, 3.0)
	assert_eq(gun.alt_splash_fraction, 0.75)
	assert_eq(gun.alt_shake_amount, 0.3)
	assert_not_null(gun.projectile_scene)
	var husk := load("res://data/husk.tres") as EnemyData
	assert_not_null(husk)
	assert_eq(husk.max_health, 30.0)
	assert_eq(husk.armour, 1)
	assert_eq(husk.move_speed, 7.0)
	assert_eq(husk.attack_damage, 12.0)
	assert_eq(husk.attack_power, 1)
	assert_eq(husk.attack_range, 2.2)
	assert_eq(husk.tell_duration, 0.4)
	assert_eq(husk.recover_duration, 0.6)
	assert_eq(husk.attack_cooldown, 0.6)
	assert_eq(husk.stagger_duration, 0.6)
	var cantor := load("res://data/cantor.tres") as EnemyData
	assert_not_null(cantor)
	assert_eq(cantor.max_health, 60.0)
	assert_eq(cantor.armour, 2)
	assert_eq(cantor.move_speed, 2.5)
	assert_eq(cantor.strafe_speed, 3.0)
	assert_eq(cantor.preferred_range, 7.0)
	assert_eq(cantor.attack_damage, 14.0)
	assert_eq(cantor.attack_power, 2)
	assert_eq(cantor.attack_range, 12.0)
	assert_eq(cantor.tell_duration, 0.6)
	assert_eq(cantor.recover_duration, 0.9)
	assert_eq(cantor.attack_cooldown, 2.2)
	assert_eq(cantor.stagger_duration, 0.6)
	assert_eq(cantor.projectile_speed, 8.0)
	assert_eq(cantor.projectile_pool_size, 8)
	assert_eq(cantor.projectile_lifetime, 6.0)
	assert_not_null(cantor.projectile_scene)
	var fx := load("res://data/combat_fx.tres") as CombatFxData
	assert_not_null(fx)
	assert_eq(fx.hitstop_duration, 0.04)
	assert_eq(fx.hitstop_scale, 0.05)
	assert_eq(fx.max_splats, 64)
	assert_eq(fx.max_gibs, 32)
	assert_eq(fx.splat_lifetime, 12.0)
	assert_eq(fx.gib_lifetime, 1.6)
	assert_eq(fx.gib_gravity, 22.0)
	assert_eq(fx.gib_speed, 5.5)
	assert_eq(fx.sfx_pool_size, 16)
	assert_eq(fx.pitch_variation, 0.08)
	assert_eq(fx.shake_scale, 1.0)
