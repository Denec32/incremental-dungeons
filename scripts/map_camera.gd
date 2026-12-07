class_name MapCamera
extends Camera2D
## The view of the map. Zoom is expressed as the number of tiles visible from the top of
## the screen to the bottom, so it looks the same at every window size.

## The view moved or zoomed, so different things are under the cursor.
signal view_changed

## The view never shows anything outside this, in world coordinates.
var _bounds: Rect2
var _tile_size: float
var _min_tiles: float
var _max_tiles: float
var _zoom_step: float
var _smoothing: float
var _visible_tiles: float
## Where the zoom is heading.
var _target_tiles: float
## Screen position that stays over the same point of the map while zooming.
var _anchor: Vector2


func setup(config: GameConfig, bounds: Rect2) -> void:
	_bounds = bounds
	_tile_size = config.tile_size
	_min_tiles = config.min_visible_tiles
	_max_tiles = config.max_visible_tiles
	_zoom_step = config.zoom_step
	_smoothing = config.zoom_smoothing
	_visible_tiles = config.default_visible_tiles
	_target_tiles = config.default_visible_tiles
	get_viewport().size_changed.connect(_apply)
	_apply()


## The map was re-based: what the camera looks at moved by `shift` and the map is now `bounds`.
func rebase(shift: Vector2, bounds: Rect2) -> void:
	_bounds = bounds
	_move_to(position + shift)


## Positive notches zoom out, negative notches zoom in. The view eases there over time,
## around the `anchor` screen position.
func zoom_by(notches: int, anchor: Vector2) -> void:
	_anchor = anchor
	_target_tiles = clampf(_target_tiles * pow(_zoom_step, notches), _min_tiles, _max_tiles)


## Moves the map along with a cursor that is now at `cursor` after moving by `by`,
## both in screen coordinates. Does nothing when fully zoomed out.
func drag(cursor: Vector2, by: Vector2) -> void:
	if _is_fully_zoomed_out():
		return
	# A zoom still under way now keeps the dragged point in place.
	_anchor = cursor
	_move_to(position - by / zoom.x)


## Moves the zoom animation on by `delta` seconds.
func advance(delta: float) -> void:
	if _visible_tiles == _target_tiles:
		return
	# Easing the logarithm makes zooming in and out feel equally fast.
	var weight := 1.0 - exp(-_smoothing * delta)
	_visible_tiles = exp(lerpf(log(_visible_tiles), log(_target_tiles), weight))
	if absf(_visible_tiles - _target_tiles) < 0.001:
		_visible_tiles = _target_tiles
		weight = 1.0
	var from_centre := _anchor - get_viewport_rect().size / 2.0
	var old_zoom := zoom.x
	_apply()
	if _is_fully_zoomed_out():
		# Heading for the whole-map view, so glide to the middle instead of following the cursor.
		_move_to(position.lerp(_bounds.get_center(), weight))
	else:
		_move_to(position + from_centre / old_zoom - from_centre / zoom.x)


## True from the moment the wheel asks for the widest view, while still easing there.
func _is_fully_zoomed_out() -> bool:
	return _target_tiles >= _max_tiles


func _process(delta: float) -> void:
	advance(delta)


func _apply() -> void:
	zoom = Vector2.ONE * get_viewport_rect().size.y / (_visible_tiles * _tile_size)
	_move_to(position)


## Centres the view on `target`, or as near to it as the bounds allow. Along an axis where
## the view is larger than the bounds, it is centred on them.
func _move_to(target: Vector2) -> void:
	var half_view := get_viewport_rect().size / zoom / 2.0
	var lowest := _bounds.position + half_view
	var highest := _bounds.end - half_view
	var middle := _bounds.get_center()
	position = Vector2(
		clampf(target.x, lowest.x, highest.x) if lowest.x < highest.x else middle.x,
		clampf(target.y, lowest.y, highest.y) if lowest.y < highest.y else middle.y)
	force_update_scroll()
	view_changed.emit()
