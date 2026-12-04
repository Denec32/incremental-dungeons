extends "res://tests/game_test.gd"
## Zooming and dragging, through the real main scene.
## The test config shows 4 to 8 tiles of 50, and one wheel notch changes that by 1.25 times.

var main: Node
var camera: MapCamera


func before_each() -> void:
	main = add_main()
	camera = main.get_node("Camera")


func screen_size() -> Vector2:
	return get_viewport().get_visible_rect().size


func visible_tiles() -> float:
	return screen_size().y / get_viewport().get_canvas_transform().get_scale().y / 50.0


func scroll(button: MouseButton, notches: int, at: Vector2 = screen_size() / 2.0) -> void:
	for i in notches:
		var event := InputEventMouseButton.new()
		event.button_index = button
		event.pressed = true
		event.position = at
		get_viewport().push_input(event, true)


func zoom_out(notches: int, at: Vector2 = screen_size() / 2.0) -> void:
	scroll(MOUSE_BUTTON_WHEEL_DOWN, notches, at)


func zoom_in(notches: int, at: Vector2 = screen_size() / 2.0) -> void:
	scroll(MOUSE_BUTTON_WHEEL_UP, notches, at)


## Long enough for any zoom to finish.
func settle() -> void:
	camera.advance(10.0)


func test_default_zoom_range_is_5_to_20_tiles() -> void:
	assert_eq(GameConfig.new().min_visible_tiles, 5.0)
	assert_eq(GameConfig.new().max_visible_tiles, 20.0)


func test_wheel_down_zooms_out_one_step() -> void:
	zoom_out(1)
	settle()
	assert_almost_eq(visible_tiles(), 5.0, 0.001)


func test_wheel_up_zooms_back_in() -> void:
	zoom_out(2)
	zoom_in(1)
	settle()
	assert_almost_eq(visible_tiles(), 5.0, 0.001)


func test_zooming_out_stops_at_the_maximum() -> void:
	zoom_out(20)
	settle()
	assert_almost_eq(visible_tiles(), 8.0, 0.001)
	# Notches past the limit are not saved up.
	zoom_in(1)
	settle()
	assert_almost_eq(visible_tiles(), 6.4, 0.001)


func test_zooming_in_stops_at_the_minimum() -> void:
	zoom_in(20)
	settle()
	assert_almost_eq(visible_tiles(), 4.0, 0.001)
	zoom_out(1)
	settle()
	assert_almost_eq(visible_tiles(), 5.0, 0.001)


func test_zoom_is_smooth() -> void:
	zoom_out(1)
	assert_almost_eq(visible_tiles(), 4.0, 0.001, "nothing jumps on the wheel event")
	var previous := visible_tiles()
	for frame in 3:
		camera.advance(1.0 / 60.0)
		assert_between(visible_tiles(), previous + 0.001, 4.999, "frame %d" % frame)
		previous = visible_tiles()


func test_zoom_animates_without_help() -> void:
	zoom_out(1)
	await wait_seconds(1.0)
	assert_almost_eq(visible_tiles(), 5.0, 0.01)


## The point on the map under a screen position.
func map_point(screen_position: Vector2) -> Vector2:
	return get_viewport().get_canvas_transform().affine_inverse() * screen_position


func view_centre() -> Vector2:
	return map_point(screen_size() / 2.0)


func test_zoom_keeps_the_point_under_the_cursor() -> void:
	var cursor := screen_size() * Vector2(0.6, 0.4)
	var pointed_at := map_point(cursor)
	zoom_out(1, cursor)
	for frame in 3:
		camera.advance(1.0 / 60.0)
		assert_almost_eq(map_point(cursor), pointed_at, Vector2.ONE * 0.01, "frame %d" % frame)
	settle()
	assert_almost_eq(map_point(cursor), pointed_at, Vector2.ONE * 0.01, "zoomed out")
	zoom_in(1, cursor)
	settle()
	assert_almost_eq(map_point(cursor), pointed_at, Vector2.ONE * 0.01, "zoomed back in")


func test_zooming_out_does_not_show_past_the_map_edge() -> void:
	# The map is 400 high, exactly what 8 tiles show.
	zoom_out(20, Vector2.ZERO)
	settle()
	assert_almost_eq(view_centre().y, 0.0, 0.01)


func test_view_larger_than_the_map_is_centred_on_it() -> void:
	var config := make_config()
	# Its middle is at x = 25, because the spare column cannot be split.
	config.map_tiles = Vector2i(9, 8)
	config.max_visible_tiles = 20.0
	main.free()
	main = add_main(config)
	camera = main.get_node("Camera")
	zoom_out(20, Vector2.ZERO)
	settle()
	assert_almost_eq(view_centre(), Vector2(25, 0), Vector2.ONE * 0.01)


func move_mouse(to: Vector2, relative := Vector2.ZERO, held: int = 0) -> void:
	var event := InputEventMouseMotion.new()
	event.position = to
	event.relative = relative
	event.button_mask = held
	get_viewport().push_input(event, true)


## Moves the mouse with the left button held.
func drag(from: Vector2, to: Vector2) -> void:
	move_mouse(to, to - from, MOUSE_BUTTON_MASK_LEFT)


func to_screen(map_position: Vector2) -> Vector2:
	return get_viewport().get_canvas_transform() * map_position


func test_dragging_moves_the_map_with_the_cursor() -> void:
	var from := screen_size() / 2.0
	var to := from + Vector2(40, 30)
	var grabbed := map_point(from)
	drag(from, to)
	assert_almost_eq(map_point(to), grabbed, Vector2.ONE * 0.01)


func test_moving_without_the_button_does_not_drag() -> void:
	var before := view_centre()
	move_mouse(screen_size() / 2.0, Vector2(40, 30))
	assert_almost_eq(view_centre(), before, Vector2.ONE * 0.01)


func test_dragging_stops_at_the_map_edges() -> void:
	drag(Vector2.ZERO, Vector2(100000, 100000))
	assert_almost_eq(map_point(Vector2.ZERO), Vector2(-300, -200), Vector2.ONE * 0.01, "top left")
	drag(Vector2(100000, 100000), Vector2.ZERO)
	assert_almost_eq(map_point(screen_size()), Vector2(300, 200), Vector2.ONE * 0.01, "bottom right")


func test_dragging_while_zooming_keeps_hold_of_the_map() -> void:
	zoom_out(1, screen_size() * 0.4)
	var from := screen_size() * 0.5
	var to := screen_size() * 0.55
	drag(from, to)
	var grabbed := map_point(to)
	settle()
	assert_almost_eq(map_point(to), grabbed, Vector2.ONE * 0.01)


func test_dragging_deals_no_damage() -> void:
	# At the map's edge the view stays put, so the cursor really does cross the goblin.
	drag(Vector2.ZERO, Vector2(100000, 100000))
	var goblin := spawn_at(main, map_point(screen_size() / 2.0))
	var over := to_screen(goblin.position)
	var left := over - Vector2(200, 0)
	move_mouse(left)
	drag(left, left + Vector2(0, 1))
	drag(left, over)
	assert_eq(goblin.hp, 3, "dragged onto it")
	move_mouse(over + Vector2(1, 0))
	assert_eq(goblin.hp, 3, "released while still on it")
	move_mouse(left)
	move_mouse(over)
	assert_eq(goblin.hp, 2, "left and came back")


func test_zooming_a_goblin_under_the_cursor_deals_no_damage() -> void:
	# The goblin spans x 40 to 60, and the cursor is just left of it.
	var goblin := spawn_at(main, Vector2(50, 0))
	var cursor := to_screen(Vector2(38, 0))
	move_mouse(cursor)
	# Zooming around the screen centre slides the goblin under the cursor.
	camera.zoom_by(1, screen_size() / 2.0)
	settle()
	assert_true(goblin.get_rect().has_point(map_point(cursor)), "goblin is under the cursor")
	move_mouse(cursor + Vector2(1, 0))
	assert_eq(goblin.hp, 3)


## Restarts with a map much wider than the view, even fully zoomed out. Its middle is at
## x = 25, because the spare column cannot be split.
func use_wide_map() -> void:
	var config := make_config()
	config.map_tiles = Vector2i(41, 8)
	main.free()
	main = add_main(config)
	camera = main.get_node("Camera")


func test_fully_zoomed_out_cannot_be_dragged() -> void:
	use_wide_map()
	zoom_out(20)
	settle()
	var before := view_centre()
	drag(screen_size() / 2.0, screen_size() / 2.0 + Vector2(40, 30))
	assert_almost_eq(view_centre(), before, Vector2.ONE * 0.01)


func test_dragging_stops_as_soon_as_full_zoom_out_is_asked_for() -> void:
	use_wide_map()
	zoom_out(20)
	var before := view_centre()
	drag(screen_size() / 2.0, screen_size() / 2.0 + Vector2(40, 0))
	assert_almost_eq(view_centre(), before, Vector2.ONE * 0.01)


func test_fully_zoomed_out_view_is_centred_on_the_map() -> void:
	use_wide_map()
	zoom_out(20, Vector2.ZERO)
	settle()
	assert_almost_eq(view_centre(), Vector2(25, 0), Vector2.ONE * 0.01)


func test_view_glides_to_the_centre_while_zooming_out() -> void:
	use_wide_map()
	drag(Vector2.ZERO, Vector2(300, 0))
	zoom_out(20)
	var previous := view_centre()
	var biggest_step := 0.0
	var distance := previous.distance_to(Vector2(25, 0))
	for frame in 120:
		camera.advance(1.0 / 60.0)
		biggest_step = maxf(biggest_step, view_centre().distance_to(previous))
		previous = view_centre()
	assert_almost_eq(previous, Vector2(25, 0), Vector2.ONE * 0.1, "ends centred")
	assert_lt(biggest_step, distance * 0.3, "no jump on the way")


func test_dragging_works_again_after_zooming_back_in() -> void:
	use_wide_map()
	zoom_out(20)
	settle()
	zoom_in(1)
	settle()
	var before := view_centre()
	drag(screen_size() / 2.0, screen_size() / 2.0 + Vector2(40, 0))
	assert_lt(view_centre().x, before.x - 1.0)
