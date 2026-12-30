extends GutTest


func _spawn_enemy(path: String) -> Enemy:
	var scene := load(path) as PackedScene
	var enemy := scene.instantiate() as Enemy
	add_child_autofree(enemy)
	return enemy


func _spawn_fx() -> CombatFx:
	var scene := load("res://game/fx/combat_fx.tscn") as PackedScene
	var fx := scene.instantiate() as CombatFx
	add_child_autofree(fx)
	return fx


func test_husk_initializes_parries_and_dies() -> void:
	var husk := _spawn_enemy("res://game/enemies/husk.tscn") as Husk
	assert_not_null(husk)
	assert_true(husk.is_in_group(&"enemies"))
	assert_true(husk.is_alive())
	assert_almost_eq(husk.health.current, 30.0, 0.001)
	assert_eq(husk.hurtbox.armour, 1)

	# Parrying staggers the husk.
	husk.on_parried(null)
	assert_eq(husk.state, &"stagger")
	assert_almost_eq(husk.state_timer, husk.enemy_data.stagger_duration, 0.001)

	# Lethal damage marks dead and disables processing/group membership.
	var info := DamageInfo.new()
	info.amount = 100.0
	info.power = 3
	husk.hurtbox.receive(info)
	assert_false(husk.is_alive())
	assert_true(husk.dead)
	assert_eq(husk.state, &"dead")
	assert_false(husk.is_in_group(&"enemies"))
	assert_false(husk.visual.visible)
	assert_false(husk.is_physics_processing())


func test_cantor_initializes_with_bolt_pool_and_staggers() -> void:
	var cantor := _spawn_enemy("res://game/enemies/cantor.tscn") as Cantor
	assert_not_null(cantor)
	assert_true(cantor.is_in_group(&"enemies"))
	assert_true(cantor.is_alive())
	assert_almost_eq(cantor.health.current, 60.0, 0.001)
	assert_eq(cantor.hurtbox.armour, 2)
	assert_not_null(cantor.get_pool())

	cantor.on_parried(null)
	assert_eq(cantor.state, &"stagger")
	assert_almost_eq(cantor.state_timer, cantor.enemy_data.stagger_duration, 0.001)


func test_combat_fx_pools_splats_gibs_sfx_and_hitstop() -> void:
	var fx := _spawn_fx()
	assert_eq(CombatFx.active(get_tree()), fx)
	assert_eq(fx.get_sfx_pool_size(), fx.fx_data.sfx_pool_size)

	fx.spawn_splat(Vector3.ZERO, Vector3.UP, Color.RED)
	assert_eq(fx.get_active_splat_count(), 1)
	fx._update_splats(fx.fx_data.splat_lifetime + 0.1)
	assert_eq(fx.get_active_splat_count(), 0)

	fx.spawn_gibs(Vector3.ZERO, Color.GRAY, 4)
	assert_eq(fx.get_active_gib_count(), 4)
	fx._update_gibs(fx.fx_data.gib_lifetime + 0.1)
	assert_eq(fx.get_active_gib_count(), 0)

	fx.hitstop(0.05)
	assert_true(fx.is_hitstop_active())
	assert_almost_eq(Engine.time_scale, fx.fx_data.hitstop_scale, 0.001)
	# Ensure time_scale is restored immediately for subsequent tests.
	fx._hitstop_until_usec = 0
	fx._update_hitstop()
	assert_false(fx.is_hitstop_active())
	assert_almost_eq(Engine.time_scale, 1.0, 0.001)


func test_test_arena_contains_m2_enemies_and_fx() -> void:
	var scene := load("res://game/levels/test_arena.tscn") as PackedScene
	var arena := scene.instantiate()
	add_child_autofree(arena)
	assert_not_null(arena.get_node_or_null("CombatFx"))
	var asset_visual := arena.get_node_or_null("AssetTestVisual") as Node3D
	assert_not_null(asset_visual)
	var skeleton := asset_visual.get_node_or_null("SkeletonPlaceholder") as Node3D
	assert_not_null(skeleton)
	var skull := skeleton.get_node_or_null("Skull") as MeshInstance3D
	assert_not_null(skull)
	var psx_material := skull.material_override as ShaderMaterial
	assert_not_null(psx_material)
	assert_not_null(psx_material.get_shader_parameter(&"albedo_tex"))
	var texture_sample := asset_visual.get_node_or_null("TextureSample") as MeshInstance3D
	assert_not_null(texture_sample)
	assert_eq(texture_sample.material_override, psx_material)
	var room_sound := asset_visual.get_node_or_null("RoomSound") as AudioStreamPlayer3D
	assert_not_null(room_sound)
	assert_not_null(room_sound.stream)
	assert_true(room_sound.playing)
	assert_not_null(arena.get_node_or_null("HuskA"))
	assert_not_null(arena.get_node_or_null("HuskB"))
	assert_not_null(arena.get_node_or_null("Cantor"))
