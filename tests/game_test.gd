extends GutTest
## Shared helpers for the game's tests.

const MAIN_SCENE := preload("res://scenes/main.tscn")


## Fixed values, so tuning config/game_config.tres does not break the tests.
func make_config() -> GameConfig:
	var config := GameConfig.new()
	config.spawn_interval = 60.0
	config.goblin_max_hp = 3
	config.goblin_gold_reward = 5
	config.goblin_hitbox = Vector2(20, 20)
	config.goblin_idle_fps = 5.0
	config.goblin_death_fps = 50.0
	config.goblin_hit_duration = 0.2
	config.goblin_hit_shake = 3.0
	config.enemy_spawn_radius = 0.0
	config.cursor_damage = 1.0
	# A point, so tests can aim exactly. Tests of the sword's size set their own.
	config.sword_hitbox = Vector2.ZERO
	config.arena_tiles = 4
	config.tile_size = 50.0
	config.map_tiles = Vector2i(12, 8)
	config.default_visible_tiles = 4.0
	config.min_visible_tiles = 4.0
	config.max_visible_tiles = 8.0
	config.zoom_step = 1.25
	config.zoom_smoothing = 12.0
	config.debug_tile_borders = false
	config.coin_radius = 10.0
	config.gold_font_size = 24
	config.coin_scatter = 0.0
	config.coin_drop_radius = 3.0
	config.coin_fade_duration = 0.05
	config.coin_rise_height = 20.0
	config.coin_rise_duration = 0.1
	config.coin_fly_duration = 0.1
	config.skill_tiers = 3
	config.skill_first_cost = 10
	config.skill_cost_growth = 5.0
	config.skill_spawn_interval_factor = 0.5
	config.skill_damage_fraction = 1.0
	config.skill_arena_tiles_per_tier = 1
	config.skills_dim = 0.5
	config.bestiary_unlock_kills = PackedInt32Array([2, 4, 6])
	config.bestiary_costs = PackedInt32Array([10, 50, 500])
	# Tier 1 never doubles, tiers 2 and 3 always do, so tests need no luck.
	config.bestiary_double_gold_chances = PackedFloat32Array([0.0, 1.0, 1.0])
	return config


## Adds the main scene to the tree. GUT frees it after the test.
func add_main(config: GameConfig = make_config()) -> Node:
	var main := MAIN_SCENE.instantiate()
	main.config = config
	add_child_autofree(main)
	return main


## Spawns a goblin at a known place (relative to the arena centre), cursor away from it.
func spawn_at(main: Node, at: Vector2) -> Enemy:
	var goblin: Enemy = main.spawn_enemy()
	goblin.position = at
	goblin.init_cursor(Vector2(10000, 10000))
	return goblin
