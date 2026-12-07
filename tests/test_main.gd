extends "res://tests/game_test.gd"
## Spawning, mouse input, gold and HUD, through the real main scene.


func move_mouse(to: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = to
	get_viewport().push_input(event, true)


func arena_of(main: Node) -> Arena:
	return main.get_node("Arena")


## Where a point given relative to the arena centre appears on screen.
func to_screen(main: Node, at: Vector2) -> Vector2:
	return arena_of(main).get_global_transform_with_canvas() * at


func screen_size() -> Vector2:
	return get_viewport().get_visible_rect().size


func gold_text(main: Node) -> String:
	return main.get_node("HUD/Gold/Amount").text


func test_starts_with_no_goblins_and_no_gold() -> void:
	var main := add_main()
	assert_eq(arena_of(main).get_child_count(), 0)
	assert_eq(main.gold, 0)
	assert_eq(gold_text(main), "0")


func test_arena_is_centred_on_screen() -> void:
	var main := add_main()
	assert_almost_eq(to_screen(main, Vector2.ZERO), screen_size() / 2.0, Vector2.ONE * 0.01)


func test_square_is_as_big_as_its_tiles() -> void:
	var config := make_config()
	config.arena_tiles = 3
	config.tile_size = 40.0
	assert_eq(arena_of(add_main(config)).side_length(), 120.0)


func test_debug_tile_borders_follow_the_config() -> void:
	var config := make_config()
	config.debug_tile_borders = true
	assert_true(arena_of(add_main(config)).shows_tile_borders(), "switched on")
	config.debug_tile_borders = false
	assert_false(arena_of(add_main(config)).shows_tile_borders(), "switched off")


func test_goblins_spawn_fully_inside_arena() -> void:
	var main := add_main()
	var bounds := Rect2(-100, -100, 200, 200)
	var outside := 0
	for i in 500:
		var goblin: Enemy = main.spawn_enemy()
		if not bounds.encloses(goblin.get_rect()):
			outside += 1
		goblin.free()
	assert_eq(outside, 0, "goblins outside the arena")


func test_goblins_spawn_at_tile_centres() -> void:
	var main := add_main()
	# 4x4 tiles of 50 make a 200 square.
	var centres := [-75.0, -25.0, 25.0, 75.0]
	var off_centre := 0
	for i in 100:
		var goblin: Enemy = main.spawn_enemy()
		if goblin.position.x not in centres or goblin.position.y not in centres:
			off_centre += 1
		goblin.free()
	assert_eq(off_centre, 0, "goblins off a tile centre")


func test_goblins_spawn_within_the_radius_around_the_tile_centre() -> void:
	var config := make_config()
	config.arena_tiles = 1
	config.enemy_spawn_radius = 3.0
	var main := add_main(config)
	var farthest := 0.0
	for i in 500:
		var goblin: Enemy = main.spawn_enemy()
		# The only tile is centred on the arena's origin.
		farthest = maxf(farthest, goblin.position.length())
		goblin.free()
	assert_between(farthest, 2.0, 3.001, "farthest spawn from the centre")


func test_goblin_larger_than_its_tile_is_still_centred_on_it() -> void:
	var config := make_config()
	config.arena_tiles = 1
	config.goblin_hitbox = Vector2(500, 500)
	var goblin: Enemy = add_main(config).spawn_enemy()
	assert_eq(goblin.position, Vector2.ZERO)


func test_goblins_never_share_a_tile() -> void:
	var main := add_main()
	var taken := {}
	for i in 16:
		taken[main.spawn_enemy().position] = true
	assert_eq(taken.size(), 16, "distinct tiles used by 16 goblins")


func test_no_goblin_spawns_when_every_tile_is_taken() -> void:
	var main := add_main()
	for i in 16:
		main.spawn_enemy()
	assert_null(main.spawn_enemy())
	assert_eq(arena_of(main).get_child_count(), 16)


func test_a_tile_is_freed_when_the_death_animation_ends() -> void:
	var main := add_main()
	var goblins: Array[Enemy] = []
	for i in 16:
		goblins.append(main.spawn_enemy())
	var victim := goblins[5]
	var at := victim.position
	victim.take_damage(3)
	assert_null(main.spawn_enemy(), "still taken while dying")
	await wait_seconds(0.5)
	var replacement: Enemy = main.spawn_enemy()
	assert_not_null(replacement)
	if replacement:
		assert_eq(replacement.position, at)



func test_timer_spawns_a_goblin_every_interval() -> void:
	var config := make_config()
	config.spawn_interval = 0.2
	var main := add_main(config)
	assert_eq(arena_of(main).get_child_count(), 0, "none before the first interval")
	await wait_seconds(0.5)
	assert_between(arena_of(main).get_child_count(), 2, 3)


func test_mouse_motion_damages_goblin() -> void:
	var main := add_main()
	var goblin := spawn_at(main, Vector2(30, 40))
	move_mouse(to_screen(main, goblin.position + Vector2(-50, 0)))
	assert_eq(goblin.hp, 3, "before reaching it")
	move_mouse(to_screen(main, goblin.position))
	assert_eq(goblin.hp, 2, "after entering")


func test_one_swipe_hits_every_goblin_on_its_path() -> void:
	var main := add_main()
	var left := spawn_at(main, Vector2(-40, 0))
	var right := spawn_at(main, Vector2(40, 0))
	move_mouse(to_screen(main, Vector2(-90, 0)))
	move_mouse(to_screen(main, Vector2(90, 0)))
	assert_eq(left.hp, 2, "left goblin")
	assert_eq(right.hp, 2, "right goblin")


func test_leaving_the_window_breaks_the_swipe() -> void:
	var main := add_main()
	var goblin := spawn_at(main, Vector2.ZERO)
	move_mouse(to_screen(main, Vector2(-90, 0)))
	main.notification(Node.NOTIFICATION_WM_MOUSE_EXIT)
	move_mouse(to_screen(main, Vector2(90, 0)))
	assert_eq(goblin.hp, 3)


func test_killing_goblins_adds_gold_and_updates_hud() -> void:
	var main := add_main()
	spawn_at(main, Vector2(-40, 0)).take_damage(3)
	await wait_seconds(0.4)
	assert_eq(main.gold, 5)
	assert_eq(gold_text(main), "5")
	spawn_at(main, Vector2(40, 0)).take_damage(3)
	await wait_seconds(0.4)
	assert_eq(main.gold, 10)
	assert_eq(gold_text(main), "10")


func test_hud_uses_configured_sizes() -> void:
	var main := add_main()
	assert_eq(main.get_node("HUD/Gold/CoinIcon").custom_minimum_size, Vector2(20, 20))
	assert_eq(main.get_node("HUD/Gold/Amount").get_theme_font_size("font_size"), 24)


func test_working_area_is_5_by_5_tiles_by_default() -> void:
	# Checks the default, so changing the size in game_config.tres does not break it.
	assert_eq(GameConfig.new().arena_tiles, 5)


func test_shipped_config_loads_with_playable_values() -> void:
	var config: GameConfig = load("res://config/game_config.tres")
	assert_not_null(config)
	assert_gt(config.spawn_interval, 0.0, "spawn_interval")
	assert_gt(config.goblin_max_hp, 0, "goblin_max_hp")
	assert_gt(config.cursor_damage, 0, "cursor_damage")
	assert_gt(config.arena_tiles, 0, "arena_tiles")
	assert_gte(config.map_tiles.x, config.arena_tiles, "the working area fits across the map")
	assert_gte(config.map_tiles.y, config.arena_tiles, "the working area fits down the map")
	assert_between(config.min_visible_tiles, 1.0, config.max_visible_tiles, "zoom range")
	assert_between(
		config.default_visible_tiles,
		config.min_visible_tiles,
		config.max_visible_tiles,
		"the starting zoom is within the range")
	assert_gt(config.zoom_step, 1.0, "zoom_step")
	assert_gt(config.zoom_smoothing, 0.0, "zoom_smoothing")
	assert_gte(
		config.tile_size,
		maxf(config.goblin_hitbox.x, config.goblin_hitbox.y) + 2.0 * config.enemy_spawn_radius,
		"an off-centre goblin fits in its tile")


func test_spawned_enemies_are_enemies_and_the_arena_holds_only_enemies() -> void:
	var main := add_main()
	var enemy: Enemy = main.spawn_enemy()
	assert_is(enemy, Enemy)
	assert_eq(arena_of(main).get_child_count(), 1)
	assert_is(arena_of(main).get_child(0), Enemy)
