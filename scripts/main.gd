extends Node
## Spawns goblins, forwards cursor movement to them and tracks gold.

const GOBLIN_SCENE := preload("res://scenes/goblin.tscn")

@export var config: GameConfig

var gold := 0
var _last_cursor := Vector2.ZERO
var _has_last_cursor := false

@onready var _arena: Arena = $Arena
@onready var _camera: MapCamera = $Camera
@onready var _spawn_timer: Timer = $SpawnTimer
@onready var _coin_icon: CoinIcon = $HUD/Gold/CoinIcon
@onready var _gold_label: Label = $HUD/Gold/Amount


func _ready() -> void:
	RenderingServer.set_default_clear_color(config.background_color)
	_arena.setup(config)
	_coin_icon.setup(config)
	_gold_label.add_theme_font_size_override("font_size", config.gold_font_size)
	_update_gold_label()

	_camera.view_changed.connect(_forget_goblins_under_cursor)
	_camera.setup(config, _arena.map_rect())

	_spawn_timer.timeout.connect(spawn_goblin)
	_spawn_timer.start(config.spawn_interval)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			drag_map(event.position, event.relative)
		else:
			move_cursor(event.position)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_camera.zoom_by(-1, event.position)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_camera.zoom_by(1, event.position)


func _notification(what: int) -> void:
	# Do not sweep a line across the screen when the cursor re-enters elsewhere.
	if what == NOTIFICATION_WM_MOUSE_EXIT:
		_has_last_cursor = false


func move_cursor(screen_position: Vector2) -> void:
	var from := _last_cursor if _has_last_cursor else screen_position
	_last_cursor = screen_position
	_has_last_cursor = true
	for goblin: Goblin in _arena.get_children():
		goblin.sweep_cursor(_to_arena(from), _to_arena(screen_position), config.cursor_damage)


## Drags the view. The cursor deals no damage while doing so.
func drag_map(screen_position: Vector2, by: Vector2) -> void:
	_last_cursor = screen_position
	_has_last_cursor = true
	_camera.drag(screen_position, by)
	# The view may not have moved, for example at the edge of the map.
	_forget_goblins_under_cursor()


## Treats goblins now under the cursor as already hit, so the cursor has to leave and
## come back to damage them. Only moving the cursor deals damage.
func _forget_goblins_under_cursor() -> void:
	if not _has_last_cursor:
		return
	for goblin: Goblin in _arena.get_children():
		goblin.init_cursor(_to_arena(_last_cursor))


func _to_arena(screen_position: Vector2) -> Vector2:
	return _arena.get_global_transform_with_canvas().affine_inverse() * screen_position


## Adds a goblin near the centre of a random free tile. Returns null if there is none.
func spawn_goblin() -> Goblin:
	var free_tiles := _arena.free_tiles()
	if free_tiles.is_empty():
		return null
	var tile: Vector2i = free_tiles.pick_random()
	var goblin: Goblin = GOBLIN_SCENE.instantiate()
	goblin.setup(config)
	goblin.tile = tile
	# The square root spreads spawns evenly over the circle instead of bunching them in the middle.
	var offset := Vector2.from_angle(randf() * TAU) * sqrt(randf()) * config.goblin_spawn_radius
	goblin.position = _arena.tile_center(tile) + offset
	goblin.died.connect(_on_goblin_died)
	_arena.add_child(goblin)
	goblin.init_cursor(_arena.get_local_mouse_position())
	return goblin


func _on_goblin_died(reward: int) -> void:
	gold += reward
	_update_gold_label()


func _update_gold_label() -> void:
	_gold_label.text = str(gold)
