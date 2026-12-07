extends Node
## Spawns enemies, forwards cursor movement to them and tracks gold.

const GOBLIN_SCENE := preload("res://scenes/goblin.tscn")

@export var config: GameConfig

var gold := 0
var skills: Skills
var bestiary: Bestiary
var _last_cursor := Vector2.ZERO
var _has_last_cursor := false
var _dragging := false
## The tab covering the game, if one is open.
var _open_tab: Control

@onready var _arena: Arena = $Arena
@onready var _sword: Sword = $SwordLayer/Sword
@onready var _camera: MapCamera = $Camera
@onready var _coin_layer: CanvasLayer = $CoinLayer
@onready var _spawn_timer: Timer = $SpawnTimer
@onready var _coin_icon: CoinIcon = $HUD/Gold/CoinIcon
@onready var _gold_label: Label = $HUD/Gold/Amount
@onready var _skills_button: Button = $HUD/SkillsButton
@onready var _skills_screen: SkillsScreen = $HUD/SkillsScreen
@onready var _bestiary_button: Button = $HUD/BestiaryButton
@onready var _bestiary_screen: BestiaryScreen = $HUD/BestiaryScreen


func _ready() -> void:
	RenderingServer.set_default_clear_color(config.background_color)
	_arena.setup(config)
	_sword.setup(config)
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	_coin_icon.setup(config)
	_gold_label.add_theme_font_size_override("font_size", config.gold_font_size)
	skills = Skills.new(config.skill_costs())
	_skills_screen.setup(config)
	_skills_screen.skill_pressed.connect(buy_skill)
	ButtonStyle.apply(_skills_button)
	_skills_button.text = "Skills"
	_skills_button.pressed.connect(toggle_skills)
	bestiary = Bestiary.new(config.bestiary_unlock_kills, config.bestiary_costs)
	_bestiary_screen.setup(config)
	_bestiary_screen.upgrade_pressed.connect(buy_upgrade)
	ButtonStyle.apply(_bestiary_button)
	_bestiary_button.text = "Bestiary"
	_bestiary_button.pressed.connect(toggle_bestiary)
	_update_gold_label()

	_camera.view_changed.connect(_on_view_changed)
	_camera.setup(config, _arena.map_rect())

	_spawn_timer.timeout.connect(spawn_enemy)
	_spawn_timer.start(config.spawn_interval)


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _input(event: InputEvent) -> void:
	if _open_tab != null:
		return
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
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and _dragging:
		# Released.
		_dragging = false
		_hold_sword()


func _notification(what: int) -> void:
	# Do not sweep a line across the screen when the cursor re-enters elsewhere.
	if what == NOTIFICATION_WM_MOUSE_EXIT:
		_has_last_cursor = false
		_sword.hide()


func move_cursor(screen_position: Vector2) -> void:
	_dragging = false
	var from := _last_cursor if _has_last_cursor else screen_position
	# Straight up or down keeps the side it already faces.
	if screen_position.x != from.x:
		_sword.face(screen_position.x > from.x)
	_last_cursor = screen_position
	_has_last_cursor = true
	_hold_sword()
	for enemy: Enemy in _arena.get_children():
		enemy.sweep_cursor(_to_arena(from), _to_arena(screen_position), cursor_damage())


## Drags the view. The sword is put away and deals no damage while doing so.
func drag_map(screen_position: Vector2, by: Vector2) -> void:
	_dragging = true
	_sword.hide()
	_last_cursor = screen_position
	_has_last_cursor = true
	_camera.drag(screen_position, by)
	# The view may not have moved, for example at the edge of the map.
	_on_view_changed()


## The map moved under the cursor.
func _on_view_changed() -> void:
	if _has_last_cursor and not _dragging:
		_hold_sword()
	_forget_enemies_under_cursor()


## Puts the sword on the map under the cursor.
func _hold_sword() -> void:
	_sword.hold_at(_sword.get_canvas_transform().affine_inverse() * _last_cursor)


## Treats enemies now under the cursor as already hit, so the cursor has to leave and
## come back to damage them. Only moving the cursor deals damage.
func _forget_enemies_under_cursor() -> void:
	if not _has_last_cursor:
		return
	for enemy: Enemy in _arena.get_children():
		enemy.init_cursor(_to_arena(_last_cursor))


func _to_arena(screen_position: Vector2) -> Vector2:
	return _arena.get_global_transform_with_canvas().affine_inverse() * screen_position


## Adds an enemy near the centre of a random free tile. Returns null if there is none.
func spawn_enemy() -> Enemy:
	var free_tiles := _arena.free_tiles()
	if free_tiles.is_empty():
		return null
	var tile: Vector2i = free_tiles.pick_random()
	var enemy: Enemy = GOBLIN_SCENE.instantiate()
	enemy.setup(config)
	enemy.tile = tile
	# The square root spreads spawns evenly over the circle instead of bunching them in the middle.
	var offset := Vector2.from_angle(randf() * TAU) * sqrt(randf()) * config.enemy_spawn_radius
	enemy.position = _arena.tile_center(tile) + offset
	enemy.died.connect(_on_enemy_died.bind(enemy, Bestiary.GOBLIN))
	_arena.add_child(enemy)
	enemy.init_cursor(_arena.get_local_mouse_position())
	return enemy


func _on_enemy_died(reward: int, enemy: Node2D, id: StringName) -> void:
	bestiary.record_kill(id)
	_update_gold_label()
	# One coin for each gold dropped. Each adds its gold when it reaches the counter.
	var coins := reward * (2 if _rolls_double_gold(id) else 1)
	for i in coins:
		var coin := GoldCoin.new()
		var scatter := Vector2.from_angle(randf() * TAU) * sqrt(randf()) * config.coin_scatter
		coin.setup(config, _arena, _beside_bottom_of(enemy) + scatter,
				func() -> Vector2: return _coin_icon.get_global_rect().get_center())
		coin.arrived.connect(_add_gold.bind(1))
		_coin_layer.add_child(coin)


func _add_gold(amount: int) -> void:
	gold += amount
	_update_gold_label()


func _update_gold_label() -> void:
	_gold_label.text = str(gold)
	_skills_screen.refresh(skills, gold)
	_bestiary_screen.refresh(bestiary, gold)


## Damage of each hit: the base plus what weapon damage adds.
func cursor_damage() -> float:
	return config.cursor_damage * (1.0 + skills.tier(Skills.WEAPON_DAMAGE) * config.skill_damage_fraction)


## Seconds between spawns: the base, shortened by each tier of spawn rate.
func spawn_interval() -> float:
	return config.spawn_interval * pow(config.skill_spawn_interval_factor, skills.tier(Skills.SPAWN_RATE))


## Shows or hides the skills tab.
func toggle_skills() -> void:
	_toggle_tab(_skills_screen)


## Shows or hides the bestiary tab.
func toggle_bestiary() -> void:
	_toggle_tab(_bestiary_screen)


## Opens a tab, closing the other, or closes it if it is open. The game goes on behind it,
## but the sword is put away and the system cursor comes back for it.
func _toggle_tab(tab: Control) -> void:
	_open_tab = null if _open_tab == tab else tab
	_skills_screen.visible = _open_tab == _skills_screen
	_bestiary_screen.visible = _open_tab == _bestiary_screen
	_dragging = false
	_has_last_cursor = false
	_sword.hide()
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if _open_tab == null else Input.MOUSE_MODE_VISIBLE


## Buys the next tier of a skill, if there is one and there is gold for it.
func buy_skill(id: StringName) -> void:
	if skills.is_maxed(id) or skills.next_cost(id) > gold:
		return
	gold -= skills.next_cost(id)
	skills.raise(id)
	match id:
		Skills.SPAWN_RATE:
			_spawn_timer.wait_time = spawn_interval()
		Skills.MAP_SIZE:
			_grow_arena()
	_update_gold_label()


func _grow_arena() -> void:
	var tiles := config.arena_tiles + skills.tier(Skills.MAP_SIZE) * config.skill_arena_tiles_per_tier
	var shift := _arena.resize(tiles)
	_camera.rebase(shift, _arena.map_rect())

## Upgrades a bestiary paragraph, if it is unlocked, not maxed and there is gold for it.
func buy_upgrade(id: StringName, paragraph: int) -> void:
	if not bestiary.is_unlocked(id, paragraph) or bestiary.is_maxed(id, paragraph):
		return
	var cost := bestiary.next_cost(id, paragraph)
	if cost > gold:
		return
	gold -= cost
	bestiary.raise(id, paragraph)
	_update_gold_label()


## Whether this kill gives double gold, by the chance the first paragraph's tier gives.
func _rolls_double_gold(id: StringName) -> bool:
	var tier := bestiary.tier(id, Bestiary.DOUBLE_GOLD)
	return tier > 0 and randf() < config.bestiary_double_gold_chances[tier - 1]


## Just left of an enemy's lower left corner, in arena coordinates, so a coin sits beside it.
func _beside_bottom_of(enemy: Enemy) -> Vector2:
	var rect := enemy.get_rect()
	return Vector2(rect.position.x - config.coin_drop_radius, rect.end.y)
