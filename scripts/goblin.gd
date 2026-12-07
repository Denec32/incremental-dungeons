class_name Goblin
extends Enemy
## A goblin: an enemy with the goblin's art and stats.

const IDLE_SHEET := preload("res://assets/goblin/idle.png")
const DEATH_SHEET := preload("res://assets/goblin/death.png")
## Width and height of one animation frame, in art pixels.
const FRAME_SIZE := 32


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
