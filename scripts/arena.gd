class_name Arena
extends Node2D
## The working area in the middle of the map. Its origin is its centre, and goblins are its
## children. It draws the cave tiles and the debug outlines of the whole map.

const FLOOR_TILES: Array[Texture2D] = [
	preload("res://assets/tiles/cave/floor_1.png"),
	preload("res://assets/tiles/cave/floor_2.png"),
	preload("res://assets/tiles/cave/floor_3.png"),
	preload("res://assets/tiles/cave/floor_4.png"),
]
const EDGE_TOP := preload("res://assets/tiles/cave/edge_top.png")
const EDGE_BOTTOM := preload("res://assets/tiles/cave/edge_bottom.png")
const EDGE_LEFT := preload("res://assets/tiles/cave/edge_left.png")
const EDGE_RIGHT := preload("res://assets/tiles/cave/edge_right.png")
const CORNER_TOP_LEFT := preload("res://assets/tiles/cave/corner_top_left.png")
const CORNER_TOP_RIGHT := preload("res://assets/tiles/cave/corner_top_right.png")
const CORNER_BOTTOM_LEFT := preload("res://assets/tiles/cave/corner_bottom_left.png")
const CORNER_BOTTOM_RIGHT := preload("res://assets/tiles/cave/corner_bottom_right.png")

var _map_tiles: Vector2i
var _tile_size: float
var _tiles: int
var _debug_borders: bool
var _debug_border_color: Color
## Image per tile, by tile position, ring included.
var _textures := {}


func setup(config: GameConfig) -> void:
	_map_tiles = config.map_tiles
	_tile_size = config.tile_size
	_tiles = config.arena_tiles
	_debug_borders = config.debug_tile_borders
	_debug_border_color = config.debug_tile_border_color
	texture_filter = TEXTURE_FILTER_NEAREST
	_textures.clear()
	_fill_floor()
	_add_ring()
	queue_redraw()


## Makes the working area `tiles` x `tiles`, around the same centre. The whole map stays
## where it is on the map, so everything on it, goblins included, moves along with the
## arena's origin: this returns by how much, relative to the origin.
func resize(tiles: int) -> Vector2:
	var old_corner := map_rect().position
	var old_first := _first_tile()
	_tiles = tiles
	var shift := map_rect().position - old_corner
	var tile_shift := old_first - _first_tile()
	var floor_tiles := {}
	for tile: Vector2i in _textures:
		if FLOOR_TILES.has(_textures[tile]):
			floor_tiles[tile + tile_shift] = _textures[tile]
	_textures = floor_tiles
	_fill_floor()
	_add_ring()
	for goblin: Goblin in get_children():
		goblin.position += shift
		goblin.tile += tile_shift
	queue_redraw()
	return shift


## Map tile where the working area begins.
func _first_tile() -> Vector2i:
	return (_map_tiles - Vector2i.ONE * _tiles) / 2


## Gives every floor tile without an image a random one.
func _fill_floor() -> void:
	for y in _tiles:
		for x in _tiles:
			var tile := Vector2i(x, y)
			if not _textures.has(tile):
				_textures[tile] = FLOOR_TILES.pick_random()


## Surrounds the floor with rocks descending into the abyss.
func _add_ring() -> void:
	for i in _tiles:
		_textures[Vector2i(i, -1)] = EDGE_TOP
		_textures[Vector2i(i, _tiles)] = EDGE_BOTTOM
		_textures[Vector2i(-1, i)] = EDGE_LEFT
		_textures[Vector2i(_tiles, i)] = EDGE_RIGHT
	_textures[Vector2i(-1, -1)] = CORNER_TOP_LEFT
	_textures[Vector2i(_tiles, -1)] = CORNER_TOP_RIGHT
	_textures[Vector2i(-1, _tiles)] = CORNER_BOTTOM_LEFT
	_textures[Vector2i(_tiles, _tiles)] = CORNER_BOTTOM_RIGHT


## The image drawn on a tile. Tile (0, 0) is the working area's top-left one.
func tile_texture(tile: Vector2i) -> Texture2D:
	return _textures.get(tile)


func shows_tile_borders() -> bool:
	return _debug_borders and OS.is_debug_build()


## Width and height of the square, in pixels.
func side_length() -> float:
	return _tiles * _tile_size


## The whole map, relative to the arena's centre. The arena sits on whole map tiles, so
## when the spare tiles cannot be split evenly the extra one is on the right or bottom.
func map_rect() -> Rect2:
	var corner := -Vector2.ONE * side_length() / 2.0 - Vector2(_first_tile()) * _tile_size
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
	var size := Vector2.ONE * _tile_size
	for tile: Vector2i in _textures:
		draw_texture_rect(_textures[tile], Rect2(tile_center(tile) - size / 2.0, size), false)
	if shows_tile_borders():
		var map_corner := map_rect().position
		for y in _map_tiles.y:
			for x in _map_tiles.x:
				var corner := map_corner + Vector2(x, y) * _tile_size
				draw_rect(Rect2(corner, size), _debug_border_color, false)
