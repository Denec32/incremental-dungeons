extends "res://tests/game_test.gd"
## The skills tab: opening it, buying tiers and what they change. The test config has
## tier prices 10, 50 and 500, halves the spawn interval per tier, adds 1 damage and 1 arena
## tile per tier, and darkens the game by half.

var main: Node


func before_each() -> void:
	main = add_main()


func button() -> Button:
	return main.get_node("HUD/SkillsButton")


func screen() -> Control:
	return main.get_node("HUD/SkillsScreen")


func square(id: StringName) -> Button:
	return screen().find_child(id, true, false)


func open() -> void:
	button().pressed.emit()


func buy(id: StringName) -> void:
	square(id).pressed.emit()


func arena() -> Arena:
	return main.get_node("Arena")


func move_mouse(to: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = to
	get_viewport().push_input(event, true)


func to_screen(at: Vector2) -> Vector2:
	return arena().get_global_transform_with_canvas() * at


func test_button_says_skills_and_tab_starts_closed() -> void:
	assert_eq(button().text, "Skills")
	assert_false(screen().visible)


func test_button_opens_and_closes_the_tab() -> void:
	open()
	assert_true(screen().visible, "opened")
	open()
	assert_false(screen().visible, "closed")


func test_tab_has_a_square_for_each_skill() -> void:
	for id in [&"spawn_rate", &"weapon_damage", &"map_size"]:
		assert_not_null(square(id), id)


func test_game_is_darkened_by_the_configured_amount_but_not_paused() -> void:
	open()
	var dim: ColorRect = screen().get_node("Dim")
	assert_eq(dim.color, Color(0, 0, 0, 0.5))
	assert_false(get_tree().paused)
	assert_false(main.get_node("SpawnTimer").is_stopped())


func test_goblins_can_still_spawn_while_the_tab_is_open() -> void:
	open()
	main.spawn_enemy()
	assert_eq(arena().get_child_count(), 1)


func test_squares_show_tier_and_next_price() -> void:
	assert_string_contains(square(&"map_size").text, "0/3")
	assert_string_contains(square(&"map_size").text, "10")
	main.gold = 10
	buy(&"map_size")
	assert_string_contains(square(&"map_size").text, "1/3")
	assert_string_contains(square(&"map_size").text, "50")


func test_cannot_buy_without_enough_gold() -> void:
	main.gold = 9
	buy(&"weapon_damage")
	assert_eq(main.skills.tier(&"weapon_damage"), 0)
	assert_eq(main.gold, 9)


func test_buying_takes_the_price_and_shows_the_new_gold() -> void:
	main.gold = 15
	buy(&"weapon_damage")
	assert_eq(main.skills.tier(&"weapon_damage"), 1)
	assert_eq(main.gold, 5)
	assert_eq(main.get_node("HUD/Gold/Amount").text, "5")


func test_tiers_cost_10_then_50_then_250_and_stop_at_three() -> void:
	main.gold = 1000
	buy(&"weapon_damage")
	buy(&"weapon_damage")
	buy(&"weapon_damage")
	assert_eq(main.gold, 1000 - 10 - 50 - 250)
	assert_eq(main.skills.tier(&"weapon_damage"), 3)
	buy(&"weapon_damage")
	assert_eq(main.skills.tier(&"weapon_damage"), 3)
	assert_eq(main.gold, 690, "a maxed skill costs nothing")


func test_real_config_has_ten_tiers_each_costing_20_percent_more() -> void:
	var costs := GameConfig.new().skill_costs()
	assert_eq(costs.size(), 10)
	assert_eq(costs[0], 10)
	assert_eq(costs[1], 12)
	assert_eq(costs[2], 14, "14.4 rounded")
	assert_eq(costs[9], 52, "10 * 1.2^9 = 51.6")


func test_real_config_goblin_has_12_hp_and_the_sword_does_2() -> void:
	var real := GameConfig.new()
	assert_eq(real.goblin_max_hp, 12.0)
	assert_eq(real.cursor_damage, 2.0)


func test_weapon_damage_adds_a_fraction_of_the_base_each_tier() -> void:
	var config := make_config()
	config.cursor_damage = 2.0
	config.skill_damage_fraction = 0.1
	main = add_main(config)
	assert_almost_eq(main.cursor_damage(), 2.0, 0.0001)
	main.gold = 1000
	buy(&"weapon_damage")
	assert_almost_eq(main.cursor_damage(), 2.2, 0.0001)
	buy(&"weapon_damage")
	assert_almost_eq(main.cursor_damage(), 2.4, 0.0001)


func test_fractional_hits_still_kill_exactly_when_hp_runs_out() -> void:
	var goblin := spawn_at(main, Vector2(0, 0))
	goblin.hp = 12.0
	watch_signals(goblin)
	for i in 4:
		goblin.take_damage(2.4)
	assert_signal_not_emitted(goblin, "died")
	goblin.take_damage(2.4)
	assert_signal_emitted(goblin, "died", "5 x 2.4 is 12, whatever the float rounding")


func test_squares_you_cannot_afford_or_that_are_maxed_are_disabled() -> void:
	assert_true(square(&"spawn_rate").disabled, "no gold")
	main.gold = 10
	main._update_gold_label()
	assert_false(square(&"spawn_rate").disabled, "enough gold")
	main.gold = 1000
	buy(&"spawn_rate")
	buy(&"spawn_rate")
	buy(&"spawn_rate")
	assert_true(square(&"spawn_rate").disabled, "maxed")


func test_spawn_rate_shortens_the_interval_each_tier() -> void:
	var timer: Timer = main.get_node("SpawnTimer")
	assert_eq(timer.wait_time, 60.0)
	main.gold = 1000
	buy(&"spawn_rate")
	assert_eq(timer.wait_time, 30.0)
	buy(&"spawn_rate")
	buy(&"spawn_rate")
	assert_eq(timer.wait_time, 7.5)


func test_weapon_damage_adds_to_each_hit() -> void:
	assert_eq(main.cursor_damage(), 1)
	main.gold = 10
	buy(&"weapon_damage")
	assert_eq(main.cursor_damage(), 2)
	var goblin := spawn_at(main, Vector2(0, 0))
	move_mouse(to_screen(Vector2(-30, 0)))
	move_mouse(to_screen(Vector2(30, 0)))
	assert_eq(goblin.hp, 1)


func test_map_size_grows_the_working_area() -> void:
	main.gold = 10
	buy(&"map_size")
	assert_eq(arena().side_length(), 250.0)
	assert_eq(arena().free_tiles().size(), 25)


func test_map_size_keeps_the_whole_map_where_it_was() -> void:
	var before := to_screen(arena().map_rect().position)
	main.gold = 10
	buy(&"map_size")
	assert_almost_eq(to_screen(arena().map_rect().position), before, Vector2.ONE * 0.01)


func test_map_size_keeps_goblins_on_the_same_map_tile() -> void:
	var goblin := spawn_at(main, arena().tile_center(Vector2i(1, 1)))
	goblin.tile = Vector2i(1, 1)
	var before := to_screen(goblin.position)
	main.gold = 10
	buy(&"map_size")
	assert_almost_eq(to_screen(goblin.position), before, Vector2.ONE * 0.01)
	# The 4x4 area starts at map tile (4, 2), the 5x5 one at (3, 1).
	assert_eq(goblin.tile, Vector2i(2, 2))
	assert_false(arena().free_tiles().has(goblin.tile))


func test_map_size_puts_the_ring_around_the_bigger_area() -> void:
	main.gold = 10
	buy(&"map_size")
	assert_eq(arena().tile_texture(Vector2i(-1, 2)), Arena.EDGE_LEFT)
	assert_eq(arena().tile_texture(Vector2i(5, 2)), Arena.EDGE_RIGHT)
	assert_null(arena().tile_texture(Vector2i(-2, 2)), "nothing outside the ring")
	assert_true(Arena.FLOOR_TILES.has(arena().tile_texture(Vector2i(4, 4))), "new floor")
	assert_true(Arena.FLOOR_TILES.has(arena().tile_texture(Vector2i(0, 0))), "old floor")


func test_opening_the_tab_hides_the_sword() -> void:
	move_mouse(Vector2(10, 10))
	assert_true(main.get_node("SwordLayer/Sword").visible)
	open()
	assert_false(main.get_node("SwordLayer/Sword").visible)


func test_the_sword_stays_hidden_after_closing_until_the_mouse_moves() -> void:
	open()
	open()
	assert_false(main.get_node("SwordLayer/Sword").visible, "until the mouse moves")


func test_mouse_moves_deal_no_damage_while_the_tab_is_open() -> void:
	var goblin := spawn_at(main, Vector2(0, 0))
	open()
	move_mouse(to_screen(Vector2(-30, 0)))
	move_mouse(to_screen(Vector2(30, 0)))
	assert_eq(goblin.hp, 3)


func test_wheel_does_not_zoom_while_the_tab_is_open() -> void:
	open()
	var camera: MapCamera = main.get_node("Camera")
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_WHEEL_DOWN
	event.pressed = true
	event.position = Vector2(100, 100)
	get_viewport().push_input(event, true)
	camera.advance(10.0)
	assert_almost_eq(camera.zoom.x, get_viewport().get_visible_rect().size.y / (4.0 * 50.0), 0.0001)


func test_buttons_are_fully_opaque_in_every_state() -> void:
	for node: Button in [button(), square(&"map_size")]:
		for state in ["normal", "hover", "pressed", "disabled", "focus"]:
			var style := node.get_theme_stylebox(state) as StyleBoxFlat
			assert_not_null(style, "%s %s" % [node.name, state])
			if style != null and state != "focus":
				assert_eq(style.bg_color.a, 1.0, "%s %s" % [node.name, state])
