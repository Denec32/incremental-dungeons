class_name Goblin
extends Node2D
## A stationary animated goblin centred on its position.

signal died(gold_reward: int)

const IDLE_SHEET := preload("res://assets/goblin/idle.png")
const DEATH_SHEET := preload("res://assets/goblin/death.png")
## Width and height of one animation frame, in art pixels.
const FRAME_SIZE := 32
## Seconds the sprite stays on one side while shaking.
const SHAKE_STEP := 0.04

var hp: int
## The arena tile this goblin occupies.
var tile: Vector2i
var _gold_reward: int
var _hitbox: Vector2
var _sword_hitbox: Vector2
var _cursor_inside := false
var _sprite: AnimatedSprite2D
var _hit_duration: float
var _hit_color: Color
var _hit_shake: float
var _hit_tween: Tween


func setup(config: GameConfig) -> void:
	hp = config.goblin_max_hp
	_gold_reward = config.goblin_gold_reward
	_hitbox = config.goblin_hitbox
	_sword_hitbox = config.sword_hitbox
	_hit_duration = config.goblin_hit_duration
	_hit_color = config.goblin_hit_color
	_hit_shake = config.goblin_hit_shake
	_add_sprite(config)


func _add_sprite(config: GameConfig) -> void:
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	_add_animation(frames, &"idle", IDLE_SHEET, config.goblin_idle_fps, true)
	_add_animation(frames, &"death", DEATH_SHEET, config.goblin_death_fps, false)
	_sprite = AnimatedSprite2D.new()
	_sprite.name = "Sprite"
	_sprite.sprite_frames = frames
	# The same pixel size as the tiles, whose images are as wide as a frame.
	_sprite.scale = Vector2.ONE * config.tile_size / FRAME_SIZE
	add_child(_sprite)
	_sprite.play(&"idle")


## Cuts a horizontal sprite sheet into an animation.
static func _add_animation(
		frames: SpriteFrames, animation: StringName, sheet: Texture2D, fps: float,
		loops: bool) -> void:
	frames.add_animation(animation)
	frames.set_animation_speed(animation, fps)
	frames.set_animation_loop(animation, loops)
	for i in sheet.get_width() / FRAME_SIZE:
		var frame := AtlasTexture.new()
		frame.atlas = sheet
		frame.region = Rect2(i * FRAME_SIZE, 0, FRAME_SIZE, FRAME_SIZE)
		frames.add_frame(animation, frame)


## Bounds of the hitbox in the parent's coordinate space.
func get_rect() -> Rect2:
	return Rect2(position - _hitbox / 2.0, _hitbox)


## Records where the cursor already is, so a goblin spawning under the sword is not hit
## until the sword leaves and comes back.
func init_cursor(point: Vector2) -> void:
	_cursor_inside = _reach().has_point(point)


## Applies damage once per pass of the sword, as the cursor moved from `from` to `to`.
## Testing the whole segment means fast swipes cannot skip over the goblin.
func sweep_cursor(from: Vector2, to: Vector2, damage: int) -> void:
	var rect := _reach()
	var inside := rect.has_point(to)
	if not _cursor_inside and (inside or _segment_crosses(rect, from, to)):
		take_damage(damage)
	_cursor_inside = inside


## Where the cursor can be for the sword to overlap the hitbox.
func _reach() -> Rect2:
	return get_rect().grow_individual(
			_sword_hitbox.x / 2.0, _sword_hitbox.y / 2.0,
			_sword_hitbox.x / 2.0, _sword_hitbox.y / 2.0)


func take_damage(amount: int) -> void:
	if hp <= 0:
		return
	hp -= amount
	if amount > 0:
		_show_hit()
	if hp <= 0:
		died.emit(_gold_reward)
		# It stays, and keeps its tile, until the animation is over.
		_sprite.animation_finished.connect(queue_free)
		_sprite.play(&"death")


## Turns the sprite red and shakes it. The hitbox does not move.
func _show_hit() -> void:
	_end_hit()
	_sprite.modulate = _hit_color
	_sprite.position.x = _hit_shake
	_hit_tween = create_tween()
	var side := 1.0
	for i in range(1, ceili(_hit_duration / SHAKE_STEP)):
		side = -side
		_hit_tween.tween_callback(_sprite.set_position.bind(Vector2(side * _hit_shake, 0))).set_delay(
				SHAKE_STEP)
	_hit_tween.tween_callback(_end_hit).set_delay(SHAKE_STEP)


func _end_hit() -> void:
	if _hit_tween:
		_hit_tween.kill()
	_sprite.modulate = Color.WHITE
	_sprite.position = Vector2.ZERO


static func _segment_crosses(rect: Rect2, from: Vector2, to: Vector2) -> bool:
	var box := AABB(
		Vector3(rect.position.x, rect.position.y, -1.0),
		Vector3(rect.size.x, rect.size.y, 2.0))
	return box.intersects_segment(Vector3(from.x, from.y, 0.0), Vector3(to.x, to.y, 0.0)) != null
