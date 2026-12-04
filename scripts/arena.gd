class_name Arena
extends Node2D
## The working area in the middle of the map. Its origin is its centre, and goblins are its
## children. It also draws the debug outlines of the whole map.

var _map_tiles: Vector2i
var _tile_size: float
var _color: Color
var _tiles: int
var _debug_borders: bool
var _debug_border_color: Color


func setup(config: GameConfig) -> void:
	_map_tiles = config.map_tiles
	_tile_size = config.tile_size
	_color = config.arena_color
	_tiles = config.arena_tiles
	_debug_borders = config.debug_tile_borders
	_debug_border_color = config.debug_tile_border_color
	queue_redraw()


func shows_tile_borders() -> bool:
	return _debug_borders and OS.is_debug_build()


## Width and height of the square, in pixels.
func side_length() -> float:
	return _tiles * _tile_size


## The whole map, relative to the arena's centre. The arena sits on whole map tiles, so
## when the spare tiles cannot be split evenly the extra one is on the right or bottom.
func map_rect() -> Rect2:
	var tiles_before := (_map_tiles - Vector2i.ONE * _tiles) / 2
	var corner := -Vector2.ONE * side_length() / 2.0 - Vector2(tiles_before) * _tile_size
	return Rect2(corner, Vector2(_map_tiles) * _tile_size)


## Tiles with no goblin on them.
func free_tiles() -> Array[Vector2i]:
	var taken := {}
	for goblin: Goblin in get_children():
		# A dead goblin stays in the tree until the end of the frame.
		if not goblin.is_queued_for_deletion():
			taken[goblin.tile] = true
	var free: Array[Vector2i] = []
	for y in _tiles:
		for x in _tiles:
			if not taken.has(Vector2i(x, y)):
				free.append(Vector2i(x, y))
	return free


## Centre of a tile, relative to the arena's centre.
func tile_center(tile: Vector2i) -> Vector2:
	return (Vector2(tile) + Vector2.ONE * 0.5) * _tile_size - Vector2.ONE * side_length() / 2.0


func _draw() -> void:
	draw_rect(Rect2(-Vector2.ONE * side_length() / 2.0, Vector2.ONE * side_length()), _color)
	if shows_tile_borders():
		var tile := Vector2.ONE * _tile_size
		var map_corner := map_rect().position
		for y in _map_tiles.y:
			for x in _map_tiles.x:
				var corner := map_corner + Vector2(x, y) * _tile_size
				draw_rect(Rect2(corner, tile), _debug_border_color, false)
