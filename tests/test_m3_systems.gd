extends GutTest

const LEVEL_SCENE := preload("res://game/levels/level_01_intake.tscn")


func _spawn_player() -> Player:
	var scene := load("res://game/player/player.tscn") as PackedScene
	var player := scene.instantiate() as Player
	player.capture_mouse = false
	add_child_autofree(player)
	return player


func test_player_has_shotgun_and_rail_spike_and_rail_recharges_holstered() -> void:
	var player := _spawn_player()
	var holder := player.weapon_holder
	assert_true(holder.switch_to_slot(2))
	var shotgun := holder.active_weapon as ScrapShotgun
	assert_not_null(shotgun)
	assert_not_null(shotgun.get_pool())
	shotgun.primary_pressed()
	assert_gt(shotgun.get_fire_cooldown(), 0.0)

	assert_true(holder.switch_to_slot(3))
	var rail := holder.active_weapon as RailSpike
	assert_not_null(rail)
	assert_true(rail.is_ready_to_fire())
	rail.primary_pressed()
	assert_false(rail.is_ready_to_fire())
	assert_almost_eq(rail.get_recharge_remaining(), 2.0, 0.01)

	# Holster and verify recharge continues ticking while holstered.
	assert_true(holder.switch_to_slot(1))
	rail.physics_update(1.0)
	assert_almost_eq(rail.get_recharge_remaining(), 1.0, 0.01)
	rail.physics_update(1.1)
	assert_true(rail.is_ready_to_fire())


func test_bulwark_front_shield_blocks_low_power_but_flank_and_rail_bypass() -> void:
	var scene := load("res://game/enemies/bulwark.tscn") as PackedScene
	var bulwark := scene.instantiate() as Bulwark
	add_child_autofree(bulwark)
	assert_almost_eq(bulwark.health.current, 200.0, 0.001)
	assert_eq(bulwark.hurtbox.armour, 4)

	# Hit from the front (traveling +Z into a Bulwark facing -Z) with power 4 -> reduced by shield.
	var front := DamageInfo.new()
	front.amount = 100.0
	front.power = 4
	front.direction = Vector3(0.0, 0.0, 1.0)
	var dealt_front := bulwark.hurtbox.receive(front)
	assert_almost_eq(dealt_front, 20.0, 0.01)

	# Hit from behind (traveling -Z) bypasses the shield.
	var flank := DamageInfo.new()
	flank.amount = 100.0
	flank.power = 4
	flank.direction = Vector3(0.0, 0.0, -1.0)
	var dealt_flank := bulwark.hurtbox.receive(flank)
	assert_almost_eq(dealt_flank, 100.0, 0.01)

	# Hit from the front with power 5 (Rail Spike) pierces the shield.
	var rail := DamageInfo.new()
	rail.amount = 50.0
	rail.power = 5
	rail.direction = Vector3(0.0, 0.0, 1.0)
	var dealt_rail := bulwark.hurtbox.receive(rail)
	assert_almost_eq(dealt_rail, 50.0, 0.01)


func test_censer_drone_initializes_with_orb_pool() -> void:
	var scene := load("res://game/enemies/censer_drone.tscn") as PackedScene
	var drone := scene.instantiate() as CenserDrone
	add_child_autofree(drone)
	assert_almost_eq(drone.health.current, 40.0, 0.001)
	assert_eq(drone.hurtbox.armour, 2)
	assert_not_null(drone.get_pool())
	assert_gt(drone.enemy_data.hover_height, 0.0)


func test_style_tracker_ranks_freshness_drain_and_damage_drop() -> void:
	var tracker := StyleTracker.new()
	tracker.style_data = load("res://data/style_data.tres") as StyleData
	add_child_autofree(tracker)
	assert_eq(tracker.get_rank_name(), "D")

	var first := tracker.add_kill(100, &"rivet_gun", false)
	assert_gt(first, 0.0)
	# Repeating the same weapon reduces freshness factor (multikill bonus may still raise total).
	tracker.reset_run()
	var fresh := tracker.add_kill(100, &"rivet_gun", false)
	tracker._multikill_timer = 0.0
	tracker._multikill_count = 0
	var stale := tracker.add_kill(100, &"rivet_gun", false)
	assert_lt(stale, fresh)

	tracker.add_parry()
	assert_eq(tracker.parries, 1)
	tracker.add_points(1200.0)
	assert_eq(tracker.get_rank_name(), "SSS")
	assert_eq(tracker.get_grade(), "S")

	tracker.on_player_damaged()
	assert_lt(tracker.points, 1600.0)


func test_player_siphon_heals_within_range_and_respects_cap() -> void:
	var player := _spawn_player()
	player.health.take_damage(60.0)
	assert_almost_eq(player.health.current, 40.0, 0.001)

	# Out of range (> 4 m) does not heal.
	var far_heal := player.on_dealt_damage(40.0, Vector3(0.0, 1.0, -8.0))
	assert_almost_eq(far_heal, 0.0, 0.001)
	assert_almost_eq(player.health.current, 40.0, 0.001)

	# Within 4 m heals at siphon_ratio, capped by siphon_cap_per_second.
	var close_heal := player.on_dealt_damage(200.0, Vector3(0.0, 1.0, -2.0))
	assert_almost_eq(close_heal, player.combat_data.siphon_cap_per_second, 0.001)
	assert_almost_eq(player.health.current, 40.0 + player.combat_data.siphon_cap_per_second, 0.001)


func test_pickups_restore_health_and_armour() -> void:
	var player := _spawn_player()
	player.health.take_damage(50.0)
	var hp_scene := load("res://game/components/health_pickup.tscn") as PackedScene
	var hp_pickup := hp_scene.instantiate() as Pickup
	add_child_autofree(hp_pickup)
	assert_true(hp_pickup._apply(player))
	assert_almost_eq(player.health.current, 75.0, 0.001)

	var ar_scene := load("res://game/components/armour_pickup.tscn") as PackedScene
	var ar_pickup := ar_scene.instantiate() as Pickup
	add_child_autofree(ar_pickup)
	assert_true(ar_pickup._apply(player))
	assert_almost_eq(player.health.armour, 25.0, 0.001)


func test_arena_waves_and_level_01_intake_structure() -> void:
	var scene := LEVEL_SCENE
	assert_not_null(scene)
	var level := scene.instantiate()
	add_child_autofree(level)

	var arena1 := level.get_node_or_null("Arena1") as Arena
	assert_not_null(arena1)
	assert_eq(arena1.get_total_waves(), 2)
	assert_not_null(level.get_node_or_null("Arena2"))
	assert_not_null(level.get_node_or_null("Checkpoint1"))
	assert_not_null(level.get_node_or_null("LevelExit"))
	assert_not_null(level.get_node_or_null("Hud"))
	assert_not_null(level.get_node_or_null("World/WallNorthShape"))
	assert_not_null(level.get_node_or_null("World/WallSouthShape"))
	assert_not_null(level.get_node_or_null("Arena1/Doors/SouthDoor"))
	assert_not_null(level.get_node_or_null("Arena2/Doors/SouthDoor"))
	assert_not_null(level.get_node_or_null("Hud/Root/GradePanel/Box/RetryButton"))

	watch_signals(arena1)
	arena1.start()
	assert_true(arena1.is_active)
	assert_eq(arena1.current_wave, 0)
	assert_eq(arena1.alive_count, 2)
	assert_signal_emitted(arena1, "started")
	assert_signal_emitted(arena1, "wave_started")

	# Restarting at checkpoint resets the active arena and refills siphon budget.
	var player := level.get_node_or_null("Player") as Player
	assert_not_null(player)
	player._siphon_budget = 0.0
	player.restart_checkpoint()
	assert_false(arena1.is_active)
	assert_eq(arena1.current_wave, -1)
	assert_eq(arena1.alive_count, 0)
	assert_almost_eq(player._siphon_budget, player.combat_data.siphon_cap_per_second, 0.001)

	# Restarting arena1 again runs Wave 1 -> Wave 2 -> cleared cleanly.
	arena1.start()
	assert_eq(arena1.current_wave, 0)
	assert_eq(arena1.alive_count, 2)

	# Killing wave 1 enemies advances to wave 2.
	arena1._on_enemy_died(null)
	arena1._on_enemy_died(null)
	assert_eq(arena1.current_wave, 1)
	assert_eq(arena1.alive_count, 2)

	# Killing wave 2 enemies clears the arena.
	arena1._on_enemy_died(null)
	arena1._on_enemy_died(null)
	assert_true(arena1.is_cleared)
	assert_false(arena1.is_active)
	assert_signal_emitted(arena1, "cleared")


func test_level_exit_shows_grade_in_hud() -> void:
	var scene := LEVEL_SCENE
	var level := scene.instantiate()
	add_child_autofree(level)
	await wait_process_frames(1)

	var player := level.get_node("Player") as Player
	var hud := level.get_node("Hud") as Hud
	var level_exit := level.get_node("LevelExit") as LevelExit
	var grade_panel := hud.get_node("Root/GradePanel") as Control
	assert_false(grade_panel.visible)

	level_exit._on_body_entered(player)

	assert_true(grade_panel.visible)
