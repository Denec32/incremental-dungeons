class_name SkillsScreen
extends Control
## The skills tab: a dark veil over the game and a map of squares, one per skill. The map
## zooms with the wheel and is dragged with the left mouse button, like the game's own map.

## A square was pressed.
signal skill_pressed(id: StringName)

const SQUARE_SIZE := Vector2(180, 180)
## Empty space around the squares that can still be scrolled to.
const MARGIN := 180.0
const MIN_SCALE := 0.5
const MAX_SCALE := 2.0
## Scale change of one wheel notch.
const ZOOM_STEP := 1.25
## A press that moved the mouse further than this is a drag, not a click on a square.
const DRAG_SLOP := 4.0

var _dim: ColorRect
var _world: Control
var _grid: GridContainer
var _drag_distance := 0.0
## Whether the map has been put in the middle yet. After that the view is kept between visits.
var _placed := false


func _init() -> void:
	name = "SkillsScreen"
	set_anchors_preset(PRESET_FULL_RECT)
	hide()
	_dim = ColorRect.new()
	_dim.name = "Dim"
	_dim.set_anchors_preset(PRESET_FULL_RECT)
	add_child(_dim)
	_world = Control.new()
	_world.name = "World"
	_world.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_world)
	_grid = GridContainer.new()
	_grid.name = "Grid"
	_grid.columns = 3
	_grid.position = Vector2(MARGIN, MARGIN)
	_grid.add_theme_constant_override("h_separation", 16)
	_grid.add_theme_constant_override("v_separation", 16)
	_world.add_child(_grid)
	for id in Skills.IDS:
		var square := Button.new()
		square.name = id
		ButtonStyle.apply(square)
		square.custom_minimum_size = SQUARE_SIZE
		square.pressed.connect(_on_square_pressed.bind(id))
		_grid.add_child(square)
	resized.connect(_fit)
	visibility_changed.connect(_on_visibility_changed)


func setup(config: GameConfig) -> void:
	_dim.color = Color(0, 0, 0, config.skills_dim)


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom(ZOOM_STEP, event.position)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom(1.0 / ZOOM_STEP, event.position)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			_drag_distance = 0.0
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_drag_distance += event.relative.length()
		_world.position += event.relative
		_fit()


## Redraws the squares: tier, next price, and whether it can be bought with `gold`.
func refresh(skills: Skills, gold: int) -> void:
	for id in Skills.IDS:
		var square: Button = _grid.get_node(NodePath(id))
		var tier := skills.tier(id)
		var line := "MAX" if skills.is_maxed(id) else "%d gold" % skills.next_cost(id)
		square.text = "%s\n%d/%d\n%s" % [Skills.NAMES[id], tier, skills.max_tier(), line]
		square.disabled = skills.is_maxed(id) or skills.next_cost(id) > gold


func _on_visibility_changed() -> void:
	if not _placed and is_visible_in_tree():
		_placed = true
		_centre()


func _on_square_pressed(id: StringName) -> void:
	if _drag_distance <= DRAG_SLOP:
		skill_pressed.emit(id)


## Zooms by `factor` around the screen position `anchor`, which stays over the same spot.
func _zoom(factor: float, anchor: Vector2) -> void:
	var new_scale := clampf(_world.scale.x * factor, MIN_SCALE, MAX_SCALE)
	var ratio := new_scale / _world.scale.x
	_world.position = anchor - (anchor - _world.position) * ratio
	_world.scale = Vector2.ONE * new_scale
	_fit()


## Keeps the map within reach: it can be dragged until one of its edges reaches the middle
## of the screen, at any zoom.
func _fit() -> void:
	var shown := _content_size() * _world.scale.x
	_world.position = Vector2(
		clampf(_world.position.x, size.x / 2.0 - shown.x, size.x / 2.0),
		clampf(_world.position.y, size.y / 2.0 - shown.y, size.y / 2.0))


func _content_size() -> Vector2:
	return _grid.get_combined_minimum_size() + Vector2.ONE * MARGIN * 2.0


## Puts the middle of the map in the middle of the screen.
func _centre() -> void:
	_world.position = (size - _content_size() * _world.scale.x) / 2.0