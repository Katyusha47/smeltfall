# Graph Report - /mnt/redacted/project-game/smeltfall  (2026-12-28)

## Corpus Check
- Corpus is ~16,081 words - fits in a single context window. You may not need a graph.

## Summary
- 426 nodes · 696 edges · 39 communities (16 shown, 23 thin omitted)
- Extraction: 91% EXTRACTED · 9% INFERRED · 0% AMBIGUOUS · INFERRED: 66 edges (avg confidence: 0.84)
- Token cost: 0 input · 0 output

## Community Hubs (Navigation)
- [[_COMMUNITY_Combat Entities and Projectiles|Combat Entities and Projectiles]]
- [[_COMMUNITY_Combat Design and Data|Combat Design and Data]]
- [[_COMMUNITY_Player Movement and States|Player Movement and States]]
- [[_COMMUNITY_Combat FX and Hit Feedback|Combat FX and Hit Feedback]]
- [[_COMMUNITY_Enemy AI State Machine|Enemy AI State Machine]]
- [[_COMMUNITY_Health, Armour and Hurtboxes|Health, Armour and Hurtboxes]]
- [[_COMMUNITY_Project Docs and Setup|Project Docs and Setup]]
- [[_COMMUNITY_Player Core and Damage Handling|Player Core and Damage Handling]]
- [[_COMMUNITY_Weapon Holder and Switching|Weapon Holder and Switching]]
- [[_COMMUNITY_Visual Style and Design Pillars|Visual Style and Design Pillars]]
- [[_COMMUNITY_Projectile Behaviour and Enemy Setup|Projectile Behaviour and Enemy Setup]]
- [[_COMMUNITY_Rivet Gun and Projectile Fire|Rivet Gun and Projectile Fire]]
- [[_COMMUNITY_Game Settings and Player Motor|Game Settings and Player Motor]]
- [[_COMMUNITY_Architecture and Autoload Design|Architecture and Autoload Design]]
- [[_COMMUNITY_Test Arena and Husk Placement|Test Arena and Husk Placement]]
- [[_COMMUNITY_Movement Tuning and Abilities|Movement Tuning and Abilities]]
- [[_COMMUNITY_Saw Cleaver Scene|Saw Cleaver Scene]]
- [[_COMMUNITY_Application Icon|Application Icon]]
- [[_COMMUNITY_PR and Commit Conventions|PR and Commit Conventions]]
- [[_COMMUNITY_Weapon Physics Update|Weapon Physics Update]]
- [[_COMMUNITY_Weapon Parry Interface|Weapon Parry Interface]]
- [[_COMMUNITY_Difficulty and Accessibility|Difficulty and Accessibility]]
- [[_COMMUNITY_Out of Scope Notes|Out of Scope Notes]]
- [[_COMMUNITY_Folder Layout|Folder Layout]]
- [[_COMMUNITY_Player Lunge Start|Player Lunge Start]]
- [[_COMMUNITY_Camera Follow Target|Camera Follow Target]]
- [[_COMMUNITY_Enemy Center Helper|Enemy Center Helper]]
- [[_COMMUNITY_Enemy Hurtbox Center|Enemy Hurtbox Center]]
- [[_COMMUNITY_Weapon Readiness Hook|Weapon Readiness Hook]]
- [[_COMMUNITY_Active Weapon Slot|Active Weapon Slot]]
- [[_COMMUNITY_Rivet Gun Input Cancel|Rivet Gun Input Cancel]]
- [[_COMMUNITY_Rivet Gun Primary Release|Rivet Gun Primary Release]]
- [[_COMMUNITY_Rivet Gun Alt Press|Rivet Gun Alt Press]]
- [[_COMMUNITY_Rivet Gun Projectile Pool|Rivet Gun Projectile Pool]]
- [[_COMMUNITY_Rivet Gun Charge Accessor|Rivet Gun Charge Accessor]]
- [[_COMMUNITY_Saw Cleaver Setup Hook|Saw Cleaver Setup Hook]]
- [[_COMMUNITY_Saw Cleaver Input Cancel|Saw Cleaver Input Cancel]]
- [[_COMMUNITY_Parry Window Accessor|Parry Window Accessor]]
- [[_COMMUNITY_Saw Cleaver Lunge State|Saw Cleaver Lunge State]]

## God Nodes (most connected - your core abstractions)
1. `CombatFx` - 18 edges
2. `Player` - 17 edges
3. `HealthComponent` - 16 edges
4. `CombatFxData` - 14 edges
5. `data/player_movement.tres` - 13 edges
6. `Level 1: The Intake` - 12 edges
7. `PlayerState` - 12 edges
8. `Enemy` - 12 edges
9. `StateMachine` - 11 edges
10. `StaminaComponent` - 11 edges

## Surprising Connections (you probably didn't know these)
- `Data over Code` --semantically_similar_to--> `Code Rules`  [INFERRED] [semantically similar]
  ARCHITECTURE.md → AGENTS.md
- `Working Rules` --semantically_similar_to--> `PR Size Rules`  [INFERRED] [semantically similar]
  AGENTS.md → PR.md
- `Slide` --references--> `data/player_movement.tres`  [INFERRED]
  GDD.md → data/player_movement.tres
- `Ground Slam` --references--> `data/player_movement.tres`  [INFERRED]
  GDD.md → data/player_movement.tres
- `M1: Movement` --references--> `data/player_movement.tres`  [INFERRED]
  ROADMAP.md → data/player_movement.tres

## Hyperedges (group relationships)
- **Movement System Tuning Pipeline** — gdd_movement, player_movement_tres, player_movement_player_movement_data, player_motor_gd, gdd_dash [INFERRED 0.95]
- **Power vs Armour Damage Pipeline** — gdd_power_vs_armour, architecture_damage_flow, architecture_damageinfo, player_combat_tres, gdd_melee_parry [INFERRED 0.85]
- **PS1 Rendering Pipeline** — art_style_ps1_rules, art_style_psx_shader, art_style_dither_shader, art_style_project_settings, psx_gdshader, dither_gdshader [EXTRACTED 1.00]
- **Damage resolution and power-vs-armour pipeline** — hurtbox_receive, damage_info_power_multiplier, health_component_take_damage, health_component_healthcomponent [EXTRACTED 1.00]
- **Fixed-size projectile pool lifecycle** — projectile_pool_projectilepool, projectile_pool_configure, projectile_pool_acquire, projectile_pool_release, projectile_projectile [EXTRACTED 1.00]
- **Combat feedback effects: splats, gibs, SFX, hitstop, shake** — combat_fx_combatfx, combat_fx_tscn_combatfx, combat_fx_data_combatfxdata, combat_fx_tres, combat_fx_spawn_splat, combat_fx_spawn_gibs [EXTRACTED 1.00]
- **Player Finite State Machine States** — player_player, player_state_playerstate, ground_state_groundstate, slide_state_slidestate, air_state_airstate, dash_state_dashstate, slam_state_slamstate [EXTRACTED 1.00]
- **Player Scene Composition and Data Wiring** — player_tscn, player_player, player_hurtbox_playerhurtbox, camera_rig_camerarig, state_machine_gd, stamina_component_gd, health_component_gd, weapon_holder_gd [EXTRACTED 1.00]
- **Player Movement Velocity Calculation Pipeline** — player_player, player_motor_playermotor, ground_state_groundstate, air_state_airstate, dash_state_dashstate, slide_state_slidestate, slam_state_slamstate [INFERRED 0.85]
- **Enemy AI State Machine** — enemy_tick_state, enemy_tick_idle, enemy_tick_chase, enemy_tick_telegraph, enemy_tick_attack, enemy_tick_timed_idle [EXTRACTED 1.00]
- **Weapon Input and Combat Flow** — weapon_holder_poll_combat, weapon_primary_pressed, rivet_gun_fire_primary, projectile_activate, weapon_holder_poll_switch [EXTRACTED 1.00]

## Communities (39 total, 23 thin omitted)

### Community 0 - "Combat Entities and Projectiles"
Cohesion: 0.07
Nodes (39): CantorBolt/Glow, CantorBolt, game/enemies/cantor_bolt.tscn, CantorBolt/Visual, Cantor, Cantor.get_pool, Cantor/HealthComponent, Cantor/Hurtbox (+31 more)

### Community 1 - "Combat Design and Data"
Cohesion: 0.07
Nodes (46): HealthComponent Example, Collision Layers, Damage Flow, DamageInfo, Data Resources, Enemy Architecture, EnemyData, StyleTracker (+38 more)

### Community 2 - "Player Movement and States"
Cohesion: 0.08
Nodes (36): AirState, AirState._perform_wall_jump, CameraRig.apply_look, CameraRig, CameraRig._update_shake, DashState, GroundState, Player.get_dash_direction (+28 more)

### Community 3 - "Combat FX and Hit Feedback"
Cohesion: 0.12
Nodes (27): active(), CombatFx, CombatFxData, @export gib_gravity, @export gib_lifetime, @export gib_speed, @export hitstop_duration, @export hitstop_scale (+19 more)

### Community 4 - "Enemy AI State Machine"
Cohesion: 0.12
Nodes (28): Cantor._can_attack, Cantor._chase_velocity, Cantor._enter_state, Enemy._can_attack, Enemy._chase_velocity, Enemy._enter_state, Enemy._find_target, Enemy._flat_distance_to_target (+20 more)

### Community 5 - "Health, Armour and Hurtboxes"
Cohesion: 0.16
Nodes (23): Cantor EnemyData Resource, data/cantor.tres, DamageInfo, power_multiplier(), EnemyData, game/enemies/enemy_data.gd, add_armour(), @export armour_absorption (+15 more)

### Community 6 - "Project Docs and Setup"
Cohesion: 0.13
Nodes (13): Project Commands, Definition of Done, Read Before You Change Things, Working Rules, Asset Licensing, assets/shaders/dither.gdshader, PR Pre-Opening Checklist, PR Review Order (+5 more)

### Community 7 - "Player Core and Damage Handling"
Cohesion: 0.1
Nodes (20): CameraRig.add_shake, CameraRig.reset_look, CameraRig.set_target, CameraRig.snap_to_target, Player.add_shake, Player.buffer_jump, PlayerHurtbox.receive, PlayerHurtbox.setup_player (+12 more)

### Community 8 - "Weapon Holder and Switching"
Cohesion: 0.11
Nodes (21): Weapon.alt_pressed, Weapon.alt_released, Weapon.cancel_input, Weapon.equip, WeaponHolder._equip_first_gun, WeaponHolder.get_weapon_in_slot, WeaponHolder.next_weapon, WeaponHolder._physics_process (+13 more)

### Community 9 - "Visual Style and Design Pillars"
Cohesion: 0.11
Nodes (18): Asset Budgets, Audio Style, Dither Shader, File Rules, Gothic Industry Look, Project Settings (PS1), PS1 Rules, PSX Base Shader (+10 more)

### Community 10 - "Projectile Behaviour and Enemy Setup"
Cohesion: 0.13
Nodes (18): Cantor._ready, Enemy._on_died, Enemy._on_hurtbox_damaged, Enemy._ready, Enemy._setup_health, Enemy._setup_hurtbox, Enemy._setup_visual, Husk._ready (+10 more)

### Community 11 - "Rivet Gun and Projectile Fire"
Cohesion: 0.14
Nodes (16): Cantor._perform_attack, Enemy.is_alive, Projectile.activate, Projectile.deactivate, Projectile._find_retarget, Projectile.on_parried, Projectile._ready, Projectile._update_glow (+8 more)

### Community 12 - "Game Settings and Player Motor"
Cohesion: 0.27
Nodes (11): ensure_loaded(), GameSettings, game/core/game_settings.gd, load_from_file(), reset_to_defaults(), save_to_file(), set_fov(), set_mouse_sensitivity() (+3 more)

### Community 13 - "Architecture and Autoload Design"
Cohesion: 0.15
Nodes (13): Code Rules, Autoload Set, Camera and Interpolation, Composition over Inheritance, Data over Code, Decoupled by Signals, Events Autoload, GameState Autoload (+5 more)

### Community 14 - "Test Arena and Husk Placement"
Cohesion: 0.18
Nodes (10): Husk, Husk/HealthComponent, Husk/Hurtbox, Husk (scene root), HuskA (instance of husk.tscn), HuskB (instance of husk.tscn), Player (instance of player.tscn), PlayerSpawn (Marker3D) (+2 more)

### Community 15 - "Movement Tuning and Abilities"
Cohesion: 0.33
Nodes (11): Dash, Ground Slam, Movement System, Slide, Stamina, Wall Jump, game/player/player_movement_data.gd, PlayerMovementData (+3 more)

## Knowledge Gaps
- **113 isolated node(s):** `assets/shaders/psx.gdshader`, `assets/shaders/dither.gdshader`, `PlayerMovementData`, `PlayerCombatData`, `CombatFxData` (+108 more)
  These have ≤1 connection - possible missing edges or undocumented components.
- **23 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Player` connect `Player Movement and States` to `Combat Entities and Projectiles`, `Combat Design and Data`, `Combat FX and Hit Feedback`, `Player Core and Damage Handling`, `Game Settings and Player Motor`, `Movement Tuning and Abilities`?**
  _High betweenness centrality (0.104) - this node is a cross-community bridge._
- **Why does `game/levels/test_arena.tscn` connect `Project Docs and Setup` to `Player Movement and States`, `Combat FX and Hit Feedback`, `Test Arena and Husk Placement`?**
  _High betweenness centrality (0.075) - this node is a cross-community bridge._
- **Why does `Enemy._target_alive` connect `Enemy AI State Machine` to `Combat Entities and Projectiles`, `Rivet Gun and Projectile Fire`?**
  _High betweenness centrality (0.071) - this node is a cross-community bridge._
- **Are the 8 inferred relationships involving `data/player_movement.tres` (e.g. with `Movement System` and `Dash`) actually correct?**
  _`data/player_movement.tres` has 8 INFERRED edges - model-reasoned connections that need verification._
- **What connects `assets/shaders/psx.gdshader`, `assets/shaders/dither.gdshader`, `PlayerMovementData` to the rest of the system?**
  _113 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `Combat Entities and Projectiles` be split into smaller, more focused modules?**
  _Cohesion score 0.07 - nodes in this community are weakly interconnected._
- **Should `Combat Design and Data` be split into smaller, more focused modules?**
  _Cohesion score 0.07 - nodes in this community are weakly interconnected._