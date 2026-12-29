extends GutTest

const RIVET_PROJECTILE_SCENE := preload("res://game/weapons/rivet_projectile.tscn")


class ParrySourceStub:
	extends Node3D
	var parried_count: int = 0
	var last_parrier: Node3D

	func on_parried(parrier: Node3D) -> void:
		parried_count += 1
		last_parrier = parrier


func _spawn_player() -> Player:
	var scene := load("res://game/player/player.tscn") as PackedScene
	var player := scene.instantiate() as Player
	player.capture_mouse = false
	add_child_autofree(player)
	return player


func _spawn_rivet_projectile() -> Projectile:
	var projectile := RIVET_PROJECTILE_SCENE.instantiate() as Projectile
	add_child_autofree(projectile)
	return projectile


func _spawn_cantor_bolt() -> Projectile:
	var scene := load("res://game/enemies/cantor_bolt.tscn") as PackedScene
	var projectile := scene.instantiate() as Projectile
	add_child_autofree(projectile)
	return projectile


func test_projectile_pool_acquires_and_releases() -> void:
	var pool := ProjectilePool.new()
	add_child_autofree(pool)
	pool.configure(RIVET_PROJECTILE_SCENE, 2)
	var first := pool.acquire()
	var second := pool.acquire()
	assert_not_null(first)
	assert_not_null(second)
	assert_ne(first, second)
	assert_eq(first.pool, pool)
	assert_null(pool.acquire())
	pool.release(first)
	assert_false(first.is_active)
	assert_false(first.visible)
	assert_eq(pool.acquire(), first)


func test_projectile_parry_reflects_and_triples_damage() -> void:
	var enemy_scene := load("res://game/enemies/cantor.tscn") as PackedScene
	var cantor := enemy_scene.instantiate() as Cantor
	cantor.position = Vector3(0.0, 0.0, -8.0)
	add_child_autofree(cantor)

	var player := _spawn_player()
	var bolt := _spawn_cantor_bolt()
	bolt.team = Projectile.Team.ENEMY
	bolt.damage = 14.0
	bolt.power = 2
	bolt.parryable = true
	bolt.shooter = cantor
	bolt.activate(Vector3(0.0, 1.2, -1.0), Vector3(0.0, 0.0, 1.0))

	bolt.on_parried(player)
	assert_eq(bolt.team, Projectile.Team.PLAYER)
	assert_almost_eq(bolt.damage, 42.0, 0.001)
	assert_false(bolt.parryable)
	assert_eq(bolt.shooter, player)

	# Calling on_parried again on a non-parryable projectile does nothing.
	bolt.on_parried(player)
	assert_almost_eq(bolt.damage, 42.0, 0.001)


func test_projectile_make_damage_info_copies_fields() -> void:
	var projectile := _spawn_rivet_projectile()
	projectile.damage = 10.0
	projectile.power = 2
	projectile.weapon_id = &"rivet_gun"
	projectile.parryable = false
	projectile.activate(Vector3.ZERO, Vector3.FORWARD)
	var point := Vector3(1.0, 2.0, -3.0)
	var info := projectile.make_damage_info(point)
	assert_eq(info.amount, 10.0)
	assert_eq(info.power, 2)
	assert_eq(info.weapon_id, &"rivet_gun")
	assert_eq(info.source, projectile)
	assert_eq(info.position, point)
	assert_false(info.is_parryable)


func test_weapon_holder_equips_rivet_gun_and_saw_cleaver() -> void:
	var player := _spawn_player()
	var holder := player.weapon_holder
	assert_not_null(holder.melee_weapon)
	assert_true(holder.melee_weapon is SawCleaver)
	assert_not_null(holder.active_weapon)
	assert_true(holder.active_weapon is RivetGun)
	assert_eq(holder.get_active_slot(), 1)
	assert_false(holder.switch_to_slot(0))
	assert_false(holder.switch_to_slot(1))
	assert_false(holder.switch_to_slot(9))


func test_rivet_gun_primary_and_charged_alt_fire() -> void:
	var player := _spawn_player()
	var gun := player.weapon_holder.active_weapon as RivetGun
	assert_not_null(gun)
	var pool := gun.get_pool()
	assert_not_null(pool)

	gun.primary_pressed()
	gun.primary_released()
	var active_after_primary := 0
	for child: Node in pool.get_children():
		var projectile := child as Projectile
		if projectile != null and projectile.is_active:
			active_after_primary += 1
			assert_eq(projectile.team, Projectile.Team.PLAYER)
			assert_eq(projectile.damage, gun.weapon_data.damage)
			assert_eq(projectile.power, gun.weapon_data.power)
			assert_eq(projectile.weapon_id, &"rivet_gun")
	assert_eq(active_after_primary, 1)

	# Fire cooldown blocks an immediate second primary shot.
	gun.primary_pressed()
	gun.primary_released()
	var active_after_blocked := 0
	for child: Node in pool.get_children():
		var projectile := child as Projectile
		if projectile != null and projectile.is_active:
			active_after_blocked += 1
	assert_eq(active_after_blocked, 1)

	# Charging alt fire scales damage up to alt_damage_max.
	gun.alt_pressed()
	gun.physics_update(gun.weapon_data.alt_charge_time)
	assert_almost_eq(gun.get_alt_charge(), 1.0, 0.001)
	gun.alt_released()
	assert_eq(gun.get_alt_charge(), 0.0)
	var found_max_alt := false
	for child: Node in pool.get_children():
		var projectile := child as Projectile
		if projectile != null and projectile.is_active:
			if is_equal_approx(projectile.damage, gun.weapon_data.alt_damage_max):
				found_max_alt = true
				assert_eq(projectile.power, gun.weapon_data.alt_power)
	assert_true(found_max_alt)


func test_saw_cleaver_parry_window_and_cancel() -> void:
	var player := _spawn_player()
	var cleaver := player.weapon_holder.melee_weapon as SawCleaver
	assert_not_null(cleaver)
	var source := ParrySourceStub.new()
	add_child_autofree(source)

	var info := DamageInfo.new()
	info.amount = 12.0
	info.power = 1
	info.source = source
	info.is_parryable = true

	# Cannot parry before swinging.
	assert_false(player.try_parry(info))
	assert_eq(source.parried_count, 0)

	# Parry succeeds inside the window and consumes it.
	cleaver.primary_pressed()
	assert_gt(cleaver.get_parry_remaining(), 0.0)
	assert_true(player.try_parry(info))
	assert_eq(source.parried_count, 1)
	assert_eq(source.last_parrier, player)
	assert_almost_eq(player.health.armour, player.combat_data.parry_armour_gain, 0.001)
	assert_eq(cleaver.get_parry_remaining(), 0.0)
	assert_false(player.try_parry(info))

	# Non-parryable damage never triggers a parry.
	cleaver.primary_pressed()
	info.is_parryable = false
	assert_false(player.try_parry(info))
	assert_eq(source.parried_count, 1)

	# Window expires naturally over time.
	cleaver.physics_update(player.combat_data.parry_window + 0.01)
	assert_eq(cleaver.get_parry_remaining(), 0.0)
