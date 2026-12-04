extends Node
## Spawns goblins, forwards cursor movement to them and tracks gold.

const GOBLIN_SCENE := preload("res://scenes/goblin.tscn")

@export var config: GameConfig

var gold := 0
var _last_cursor := Vector2.ZERO
var _has_last_cursor := false

@onready var _arena: Arena = $Arena
@onready var _spawn_timer: Timer = $SpawnTimer
@onready var _coin_icon: CoinIcon = $HUD/Gold/CoinIcon
@onready var _gold_label: Label = $HUD/Gold/Amount


func _ready() -> void:
	RenderingServer.set_default_clear_color(config.background_color)
	_arena.setup(config)
	_coin_icon.setup(config)
	_gold_label.add_theme_font_size_override("font_size", config.gold_font_size)
	_update_gold_label()

	get_viewport().size_changed.connect(_center_arena)
	_center_arena()

	_spawn_timer.timeout.connect(spawn_goblin)
	_spawn_timer.start(config.spawn_interval)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		move_cursor(event.position)


func _notification(what: int) -> void:
	# Do not sweep a line across the screen when the cursor re-enters elsewhere.
	if what == NOTIFICATION_WM_MOUSE_EXIT:
		_has_last_cursor = false


func move_cursor(screen_position: Vector2) -> void:
	var from := _last_cursor if _has_last_cursor else screen_position
	_last_cursor = screen_position
	_has_last_cursor = true
	for goblin: Goblin in _arena.get_children():
		goblin.sweep_cursor(
			from - _arena.position, screen_position - _arena.position, config.cursor_damage)


## Adds a goblin at a random point fully inside the arena.
func spawn_goblin() -> Goblin:
	var reach := maxf(config.arena_size - config.goblin_size, 0.0) / 2.0
	var goblin: Goblin = GOBLIN_SCENE.instantiate()
	goblin.setup(config)
	goblin.position = Vector2(randf_range(-reach, reach), randf_range(-reach, reach))
	goblin.died.connect(_on_goblin_died)
	_arena.add_child(goblin)
	goblin.init_cursor(_arena.get_local_mouse_position())
	return goblin


func _on_goblin_died(reward: int) -> void:
	gold += reward
	_update_gold_label()


func _update_gold_label() -> void:
	_gold_label.text = str(gold)


func _center_arena() -> void:
	_arena.position = get_viewport().get_visible_rect().size / 2.0
