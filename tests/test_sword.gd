extends "res://tests/game_test.gd"
## The sword that stands in for the mouse cursor, through the real main scene.


func test_sword_is_drawn_at_the_same_pixel_size_as_the_tiles() -> void:
	var sword: Sprite2D = add_main().get_node_or_null("SwordLayer/Sword")
	assert_not_null(sword)
	if sword == null:
		return
	assert_eq(sword.texture.resource_path, "res://assets/cursor/sword_upright.png")
	# A 32 px tile image fills a tile of 50 in the test config.
	assert_eq(sword.scale, Vector2.ONE * 50.0 / 32.0)
	assert_eq(sword.texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST)


func move_mouse(to: Vector2, relative := Vector2.ZERO, held: int = 0) -> void:
	var event := InputEventMouseMotion.new()
	event.position = to
	event.relative = relative
	event.button_mask = held
	get_viewport().push_input(event, true)


## Where the sword is on screen.
func on_screen(sword: Sprite2D) -> Vector2:
	return sword.get_global_transform_with_canvas().origin


func screen_size() -> Vector2:
	return get_viewport().get_visible_rect().size


func test_sword_appears_where_the_cursor_moves() -> void:
	var sword: Sword = add_main().get_node("SwordLayer/Sword")
	assert_false(sword.visible, "hidden until the cursor is known")
	var cursor := screen_size() * Vector2(0.3, 0.6)
	move_mouse(cursor)
	assert_true(sword.visible)
	assert_almost_eq(on_screen(sword), cursor, Vector2.ONE * 0.01)


func test_sword_is_hidden_while_dragging() -> void:
	var sword: Sword = add_main().get_node("SwordLayer/Sword")
	var from := screen_size() / 2.0
	move_mouse(from)
	var to := from + Vector2(40, 30)
	move_mouse(to, to - from, MOUSE_BUTTON_MASK_LEFT)
	assert_false(sword.visible)


func release_left_button(at: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = false
	event.position = at
	get_viewport().push_input(event, true)


func test_sword_comes_back_when_the_drag_ends() -> void:
	var sword: Sword = add_main().get_node("SwordLayer/Sword")
	var from := screen_size() / 2.0
	var to := from + Vector2(40, 30)
	move_mouse(to, to - from, MOUSE_BUTTON_MASK_LEFT)
	release_left_button(to)
	assert_true(sword.visible)
	assert_almost_eq(on_screen(sword), to, Vector2.ONE * 0.01)


func test_zooming_during_a_drag_keeps_the_sword_hidden() -> void:
	var main := add_main()
	var from := screen_size() / 2.0
	move_mouse(from + Vector2(40, 0), Vector2(40, 0), MOUSE_BUTTON_MASK_LEFT)
	var camera: MapCamera = main.get_node("Camera")
	camera.zoom_by(1, from)
	camera.advance(10.0)
	assert_false(main.get_node("SwordLayer/Sword").visible)


func test_sword_stays_under_the_cursor_and_grows_when_zooming_in() -> void:
	var main := add_main()
	var sword: Sword = main.get_node("SwordLayer/Sword")
	var camera: MapCamera = main.get_node("Camera")
	camera.zoom_by(1, screen_size() / 2.0)
	camera.advance(10.0)
	var cursor := screen_size() * Vector2(0.6, 0.4)
	move_mouse(cursor)
	var before := sword.get_global_transform_with_canvas().get_scale()
	camera.zoom_by(-1, screen_size() / 2.0)
	camera.advance(10.0)
	assert_almost_eq(on_screen(sword), cursor, Vector2.ONE * 0.01)
	assert_almost_eq(
			sword.get_global_transform_with_canvas().get_scale(), before * 1.25, Vector2.ONE * 0.01)


func test_sword_is_hidden_when_the_cursor_leaves_the_window() -> void:
	var main := add_main()
	move_mouse(screen_size() / 2.0)
	main.notification(Node.NOTIFICATION_WM_MOUSE_EXIT)
	assert_false(main.get_node("SwordLayer/Sword").visible)


func test_the_visible_sword_is_centred_on_the_cursor() -> void:
	var sword: Sword = add_main().get_node("SwordLayer/Sword")
	var used := Rect2(sword.texture.get_image().get_used_rect())
	# The sprite is centred, then shifted by its offset, in art pixels.
	var from_cursor := used.get_center() - sword.texture.get_size() / 2.0 + sword.offset
	assert_eq(from_cursor, Vector2.ZERO)


func test_sword_hitbox_matches_the_art_by_default() -> void:
	var used: Vector2i = load("res://assets/cursor/sword_upright.png").get_image().get_used_rect().size
	# The art is shown at 2x.
	assert_eq(GameConfig.new().get("sword_hitbox"), Vector2(used * 2))


## A main scene whose sword can hit 4 wide and 40 tall, with one goblin (20x20) in the middle.
func add_main_with_goblin() -> Array:
	var config := make_config()
	config.sword_hitbox = Vector2(4, 40)
	var main := add_main(config)
	return [main, spawn_at(main, Vector2.ZERO)]


## Moves the mouse to a point given relative to the arena centre.
func move_over_arena(main: Node, at: Vector2) -> void:
	move_mouse(main.get_node("Arena").get_global_transform_with_canvas() * at)


func test_the_tip_of_the_sword_hits() -> void:
	var made := add_main_with_goblin()
	var goblin: Goblin = made[1]
	# The goblin reaches down to 10, and the tip is 20 above the cursor.
	move_over_arena(made[0], Vector2(0, 60))
	move_over_arena(made[0], Vector2(0, 28))
	assert_eq(goblin.hp, 2)
	move_over_arena(made[0], Vector2(0, 26))
	assert_eq(goblin.hp, 2, "once per pass")


func test_the_side_of_the_sword_hits_in_a_fast_swipe() -> void:
	var made := add_main_with_goblin()
	var goblin: Goblin = made[1]
	move_over_arena(made[0], Vector2(-80, -28))
	move_over_arena(made[0], Vector2(80, -28))
	assert_eq(goblin.hp, 2)


func test_a_sword_passing_clear_of_a_goblin_does_not_hit() -> void:
	var made := add_main_with_goblin()
	var goblin: Goblin = made[1]
	move_over_arena(made[0], Vector2(-80, 32))
	move_over_arena(made[0], Vector2(80, 32))
	assert_eq(goblin.hp, 3)


func test_sword_is_mirrored_when_the_cursor_moves_right() -> void:
	var sword: Sword = add_main().get_node("SwordLayer/Sword")
	var middle := screen_size() / 2.0
	move_mouse(middle)
	assert_false(sword.flip_h, "as drawn before it has moved")
	move_mouse(middle + Vector2(30, 0))
	assert_true(sword.flip_h, "moving right")
	move_mouse(middle + Vector2(10, 0))
	assert_false(sword.flip_h, "moving left")


func test_moving_straight_up_or_down_keeps_the_side_the_sword_faces() -> void:
	var sword: Sword = add_main().get_node("SwordLayer/Sword")
	var middle := screen_size() / 2.0
	move_mouse(middle)
	move_mouse(middle + Vector2(30, 0))
	move_mouse(middle + Vector2(30, 40))
	assert_true(sword.flip_h)


func test_the_mirrored_sword_is_still_centred_on_the_cursor() -> void:
	var sword: Sword = add_main().get_node("SwordLayer/Sword")
	move_mouse(screen_size() / 2.0)
	move_mouse(screen_size() / 2.0 + Vector2(30, 0))
	var image := sword.texture.get_image()
	if sword.flip_h:
		image.flip_x()
	var used := Rect2(image.get_used_rect())
	assert_true(sword.flip_h)
	assert_eq(used.get_center() - sword.texture.get_size() / 2.0 + sword.offset, Vector2.ZERO)


func test_sword_is_drawn_above_the_buttons_and_still_moves_with_the_map() -> void:
	var main := add_main()
	var layer: CanvasLayer = main.get_node("SwordLayer")
	assert_gt(layer.layer, main.get_node("HUD").layer, "above the HUD")
	assert_true(layer.follow_viewport_enabled, "part of the map")
