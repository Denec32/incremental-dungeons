extends "res://tests/game_test.gd"
## The map around the working area, and the camera's starting view.
## The test map is 12x8 tiles of 50 with a 4x4 working area in the middle.


func test_default_map_is_36_by_20_tiles() -> void:
	assert_eq(GameConfig.new().map_tiles, Vector2i(36, 20))


func test_map_surrounds_the_working_area() -> void:
	var arena: Arena = add_main().get_node("Arena")
	assert_eq(arena.map_rect(), Rect2(-300, -200, 600, 400))


func test_working_area_stays_on_whole_map_tiles() -> void:
	var config := make_config()
	config.map_tiles = Vector2i(9, 8)
	var arena: Arena = add_main(config).get_node("Arena")
	# Five spare columns cannot be split evenly, so the extra one goes on the right.
	assert_eq(arena.map_rect(), Rect2(-200, -200, 450, 400))


func test_default_starting_view_is_10_tiles() -> void:
	assert_eq(GameConfig.new().default_visible_tiles, 10.0)


func test_starts_at_the_default_zoom() -> void:
	var config := make_config()
	config.default_visible_tiles = 6.0
	add_main(config)
	var visible_height: float = (
		get_viewport().get_visible_rect().size.y / get_viewport().get_canvas_transform().get_scale().y)
	assert_almost_eq(visible_height, 300.0, 0.01)
