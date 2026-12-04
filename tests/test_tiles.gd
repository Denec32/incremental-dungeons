extends "res://tests/game_test.gd"
## The cave tiles drawn in and around the working area. The test area is 4x4 tiles, so
## the ring around it is at -1 and 4.

const DIR := "res://assets/tiles/cave/"


func _tile_name(arena: Arena, x: int, y: int) -> String:
	var texture: Texture2D = arena.tile_texture(Vector2i(x, y))
	return "" if texture == null else texture.resource_path.trim_prefix(DIR).trim_suffix(".png")


func test_working_area_is_covered_in_floor_tiles() -> void:
	var arena: Arena = add_main().get_node("Arena")
	for y in 4:
		for x in 4:
			assert_has(["floor_1", "floor_2", "floor_3", "floor_4"], _tile_name(arena, x, y))


func test_floor_variations_are_mixed_at_random() -> void:
	seed(1)
	var arena: Arena = add_main().get_node("Arena")
	var used := {}
	for y in 4:
		for x in 4:
			used[_tile_name(arena, x, y)] = true
	assert_eq(used.size(), 4)


func test_a_ring_of_edges_and_corners_surrounds_the_working_area() -> void:
	var arena: Arena = add_main().get_node("Arena")
	for i in 4:
		assert_eq(_tile_name(arena, i, -1), "edge_top")
		assert_eq(_tile_name(arena, i, 4), "edge_bottom")
		assert_eq(_tile_name(arena, -1, i), "edge_left")
		assert_eq(_tile_name(arena, 4, i), "edge_right")
	assert_eq(_tile_name(arena, -1, -1), "corner_top_left")
	assert_eq(_tile_name(arena, 4, -1), "corner_top_right")
	assert_eq(_tile_name(arena, -1, 4), "corner_bottom_left")
	assert_eq(_tile_name(arena, 4, 4), "corner_bottom_right")


func test_nothing_is_drawn_beyond_the_ring() -> void:
	var arena: Arena = add_main().get_node("Arena")
	assert_null(arena.tile_texture(Vector2i(-2, 0)))
	assert_null(arena.tile_texture(Vector2i(0, 5)))


func test_pixel_art_is_not_smoothed() -> void:
	var arena: Arena = add_main().get_node("Arena")
	assert_eq(arena.texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST)


func test_tile_images_are_kept_at_their_32px_art_size() -> void:
	var arena: Arena = add_main().get_node("Arena")
	for y in range(-1, 5):
		for x in range(-1, 5):
			assert_eq(arena.tile_texture(Vector2i(x, y)).get_size(), Vector2(32, 32))
