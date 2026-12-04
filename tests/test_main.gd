extends "res://tests/game_test.gd"
## Spawning, mouse input, gold and HUD, through the real main scene.


func move_mouse(to: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = to
	get_viewport().push_input(event, true)


func arena_of(main: Node) -> Arena:
	return main.get_node("Arena")


func gold_text(main: Node) -> String:
	return main.get_node("HUD/Gold/Amount").text


func test_starts_with_no_goblins_and_no_gold() -> void:
	var main := add_main()
	assert_eq(arena_of(main).get_child_count(), 0)
	assert_eq(main.gold, 0)
	assert_eq(gold_text(main), "0")


func test_arena_is_centred_on_screen() -> void:
	var main := add_main()
	assert_eq(arena_of(main).position, get_viewport().get_visible_rect().size / 2.0)


func test_goblins_spawn_fully_inside_arena() -> void:
	var main := add_main()
	var bounds := Rect2(-100, -100, 200, 200)
	var outside := 0
	for i in 500:
		var goblin: Goblin = main.spawn_goblin()
		if not bounds.encloses(goblin.get_rect()):
			outside += 1
		goblin.free()
	assert_eq(outside, 0, "goblins outside the arena")


func test_goblin_larger_than_arena_spawns_in_centre() -> void:
	var config := make_config()
	config.goblin_size = 500.0
	var goblin: Goblin = add_main(config).spawn_goblin()
	assert_eq(goblin.position, Vector2.ZERO)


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
	var centre := arena_of(main).position + goblin.position
	move_mouse(centre + Vector2(-50, 0))
	assert_eq(goblin.hp, 3, "before reaching it")
	move_mouse(centre)
	assert_eq(goblin.hp, 2, "after entering")


func test_one_swipe_hits_every_goblin_on_its_path() -> void:
	var main := add_main()
	var left := spawn_at(main, Vector2(-40, 0))
	var right := spawn_at(main, Vector2(40, 0))
	var centre := arena_of(main).position
	move_mouse(centre + Vector2(-90, 0))
	move_mouse(centre + Vector2(90, 0))
	assert_eq(left.hp, 2, "left goblin")
	assert_eq(right.hp, 2, "right goblin")


func test_leaving_the_window_breaks_the_swipe() -> void:
	var main := add_main()
	var goblin := spawn_at(main, Vector2.ZERO)
	var centre := arena_of(main).position
	move_mouse(centre + Vector2(-90, 0))
	main.notification(Node.NOTIFICATION_WM_MOUSE_EXIT)
	move_mouse(centre + Vector2(90, 0))
	assert_eq(goblin.hp, 3)


func test_killing_goblins_adds_gold_and_updates_hud() -> void:
	var main := add_main()
	spawn_at(main, Vector2(-40, 0)).take_damage(3)
	assert_eq(main.gold, 5)
	assert_eq(gold_text(main), "5")
	spawn_at(main, Vector2(40, 0)).take_damage(3)
	assert_eq(main.gold, 10)
	assert_eq(gold_text(main), "10")


func test_hud_uses_configured_sizes() -> void:
	var main := add_main()
	assert_eq(main.get_node("HUD/Gold/CoinIcon").custom_minimum_size, Vector2(20, 20))
	assert_eq(main.get_node("HUD/Gold/Amount").get_theme_font_size("font_size"), 24)


func test_shipped_config_loads_with_playable_values() -> void:
	var config: GameConfig = load("res://config/game_config.tres")
	assert_not_null(config)
	assert_gt(config.spawn_interval, 0.0, "spawn_interval")
	assert_gt(config.goblin_max_hp, 0, "goblin_max_hp")
	assert_gt(config.cursor_damage, 0, "cursor_damage")
	assert_gte(config.arena_size, config.goblin_size, "goblin fits in the arena")
