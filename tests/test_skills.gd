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


# The tab is a map of skills that can be zoomed and dragged like the game's own.

func world() -> Control:
	return screen().get_node("World")


func wheel(button_index: MouseButton, at: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button_index
	event.pressed = true
	event.position = at
	get_viewport().push_input(event, true)


func drag(from: Vector2, by: Vector2) -> void:
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.button_mask = MOUSE_BUTTON_MASK_LEFT
	press.position = from
	get_viewport().push_input(press, true)
	var motion := InputEventMouseMotion.new()
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	motion.position = from + by
	motion.relative = by
	get_viewport().push_input(motion, true)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = from + by
	get_viewport().push_input(release, true)


func test_map_starts_at_normal_size() -> void:
	open()
	assert_eq(world().scale, Vector2.ONE)


func test_wheel_zooms_the_skills_map_in_and_out() -> void:
	open()
	var at := get_viewport().get_visible_rect().size / 2.0
	wheel(MOUSE_BUTTON_WHEEL_UP, at)
	assert_almost_eq(world().scale.x, 1.25, 0.0001)
	wheel(MOUSE_BUTTON_WHEEL_DOWN, at)
	wheel(MOUSE_BUTTON_WHEEL_DOWN, at)
	assert_almost_eq(world().scale.x, 0.8, 0.0001)


func test_skills_map_zoom_is_limited() -> void:
	open()
	var at := get_viewport().get_visible_rect().size / 2.0
	for i in 20:
		wheel(MOUSE_BUTTON_WHEEL_UP, at)
	assert_almost_eq(world().scale.x, 2.0, 0.0001)
	for i in 40:
		wheel(MOUSE_BUTTON_WHEEL_DOWN, at)
	assert_almost_eq(world().scale.x, 0.5, 0.0001)


func test_zooming_keeps_the_point_under_the_cursor() -> void:
	open()
	# Sideways only: the test window is tall enough to centre the map up and down.
	var centre := get_viewport().get_visible_rect().size / 2.0
	wheel(MOUSE_BUTTON_WHEEL_UP, centre)
	wheel(MOUSE_BUTTON_WHEEL_UP, centre)
	var at := centre + Vector2(50, 0)
	var before := world().get_global_transform().affine_inverse() * at
	wheel(MOUSE_BUTTON_WHEEL_UP, at)
	var after := world().get_global_transform().affine_inverse() * at
	assert_almost_eq(after.x, before.x, 0.01)


func test_dragging_moves_a_zoomed_in_skills_map() -> void:
	open()
	var at := get_viewport().get_visible_rect().size / 2.0
	for i in 20:
		wheel(MOUSE_BUTTON_WHEEL_UP, at)
	var start := world().position
	drag(at, Vector2(-40, -30))
	assert_eq(world().position.x, start.x - 40.0)


func test_the_skills_map_cannot_be_dragged_off_its_edge() -> void:
	open()
	var at := get_viewport().get_visible_rect().size / 2.0
	for i in 20:
		wheel(MOUSE_BUTTON_WHEEL_UP, at)
	drag(at, Vector2(100000, 100000))
	var corner := world().get_global_transform() * Vector2.ZERO
	assert_almost_eq(corner.x, get_viewport().get_visible_rect().size.x / 2.0, 0.001)


func test_a_drag_that_ends_on_a_square_does_not_buy() -> void:
	open()
	main.gold = 100
	var at := get_viewport().get_visible_rect().size / 2.0
	square(&"map_size").pressed.emit()
	assert_eq(main.skills.tier(Skills.MAP_SIZE), 1, "a plain press buys")
	drag(at, Vector2(-40, 0))
	square(&"map_size").pressed.emit()
	assert_eq(main.skills.tier(Skills.MAP_SIZE), 1, "a press ending a drag does not")


func test_dragging_works_from_empty_space_too() -> void:
	open()
	var centre := get_viewport().get_visible_rect().size / 2.0
	for i in 20:
		wheel(MOUSE_BUTTON_WHEEL_UP, centre)
	var start := world().position
	drag(Vector2(5, 5), Vector2(-40, 0))
	assert_eq(world().position.x, start.x - 40.0)


func test_the_skills_map_can_be_dragged_at_normal_size() -> void:
	open()
	var start := world().position
	drag(Vector2(5, 5), Vector2(-40, -30))
	assert_eq(world().position, start + Vector2(-40, -30))