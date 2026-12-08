class_name GameConfig
extends Resource
## All tunable values. Edit config/game_config.tres in the inspector.

@export_group("Spawning")
## Seconds between enemy spawns (n).
@export_range(0.05, 60.0, 0.05, "or_greater") var spawn_interval: float = 2.0

@export_group("Goblin")
@export_range(0.1, 1000.0, 0.1, "or_greater") var goblin_max_hp: float = 12.0
## Gold awarded when a goblin dies.
@export_range(0, 1000, 1, "or_greater") var goblin_gold_reward: int = 1
## Size of the area the cursor can hit, centred on the goblin. Matches the visible sprite.
@export var goblin_hitbox: Vector2 = Vector2(52, 56)
## Frames per second of the animations.
@export_range(1.0, 60.0, 0.5, "or_greater") var goblin_idle_fps: float = 5.0
@export_range(1.0, 60.0, 0.5, "or_greater") var goblin_death_fps: float = 9.0
## How long a goblin shakes and stays red after a hit, in seconds.
@export_range(0.05, 2.0, 0.01, "or_greater") var goblin_hit_duration: float = 0.2
## Multiplies the sprite's colours while it is red. Above 1 brightens.
@export var goblin_hit_color: Color = Color(1.8, 0.35, 0.35)
## How far a hit goblin shakes to each side, in pixels.
@export_range(0.0, 32.0, 0.5, "or_greater") var goblin_hit_shake: float = 4.0
## How far from its tile's centre an enemy can spawn, in pixels.
@export_range(0.0, 64.0, 0.5, "or_greater") var enemy_spawn_radius: float = 3.0

@export_group("Cursor")
## Damage dealt each time the sword enters or crosses an enemy (m).
@export_range(0.0, 1000.0, 0.1, "or_greater") var cursor_damage: float = 2.0
## Size of the sword's area that hits, centred on the cursor. Matches the visible sword.
@export var sword_hitbox: Vector2 = Vector2(18, 56)

@export_group("Map")
## Width and height of the whole map, in tiles.
@export var map_tiles: Vector2i = Vector2i(36, 20)

@export_group("Camera")
## Tiles visible from the top of the screen to the bottom when the game starts.
@export_range(1.0, 64.0, 0.5, "or_greater") var default_visible_tiles: float = 10.0
## Tiles visible from the top of the screen to the bottom when fully zoomed in.
@export_range(1.0, 64.0, 0.5, "or_greater") var min_visible_tiles: float = 5.0
## Tiles visible from the top of the screen to the bottom when fully zoomed out.
@export_range(1.0, 64.0, 0.5, "or_greater") var max_visible_tiles: float = 20.0
## How much one mouse wheel notch changes the number of visible tiles.
@export_range(1.01, 2.0, 0.01, "or_greater") var zoom_step: float = 1.2
## How quickly the zoom catches up with the wheel. Higher is snappier.
@export_range(1.0, 60.0, 0.5, "or_greater") var zoom_smoothing: float = 12.0

@export_group("Arena")
## The working area in the middle of the map is arena_tiles x arena_tiles tiles, one enemy per tile.
@export_range(1, 64, 1, "or_greater") var arena_tiles: int = 5
## Side length of one tile, in pixels.
@export_range(4.0, 512.0, 1.0, "or_greater") var tile_size: float = 64.0
@export var background_color: Color = Color.BLACK

@export_group("Debug")
## Outlines each tile. Never drawn in release exports.
@export var debug_tile_borders: bool = false
@export var debug_tile_border_color: Color = Color(1.0, 1.0, 1.0, 0.25)

@export_group("Gold UI")
@export_range(2.0, 128.0, 1.0, "or_greater") var coin_radius: float = 14.0
@export var coin_color: Color = Color(1.0, 0.84, 0.0)
@export_range(8, 128, 1, "or_greater") var gold_font_size: int = 28

@export_group("Gold coin")
## Radius of a dropped coin in pixels, much smaller than the counter's coin.
@export_range(1.0, 64.0, 0.5, "or_greater") var coin_drop_radius: float = 5.0
## Dropped coins spread over a circle of this radius around where they appear, in pixels.
@export_range(0.0, 64.0, 0.5, "or_greater") var coin_scatter: float = 14.0
## Seconds the coin takes to become fully visible.
@export_range(0.01, 5.0, 0.01, "or_greater") var coin_fade_duration: float = 0.1
## How far the coin rises while appearing, in pixels, and how long that takes in seconds.
@export_range(0.0, 256.0, 1.0, "or_greater") var coin_rise_height: float = 30.0
@export_range(0.01, 5.0, 0.01, "or_greater") var coin_rise_duration: float = 0.25
## Seconds the coin takes to fly from where it rose to the gold counter.
@export_range(0.01, 5.0, 0.01, "or_greater") var coin_fly_duration: float = 0.25

@export_group("Skills")
## How many tiers each skill has.
@export_range(1, 100, 1, "or_greater") var skill_tiers: int = 10
## Gold price of the first tier of a skill.
@export_range(1, 100000, 1, "or_greater") var skill_first_cost: int = 10
## Each tier costs this many times the one before. 1.2 is 20% more.
@export_range(1.0, 10.0, 0.01, "or_greater") var skill_cost_growth: float = 1.2
## Each spawn rate tier multiplies the time between spawns by this.
@export_range(0.05, 1.0, 0.01) var skill_spawn_interval_factor: float = 0.75
## Each weapon damage tier adds this fraction of the base damage to each hit. 0.1 is 10%.
@export_range(0.0, 10.0, 0.01, "or_greater") var skill_damage_fraction: float = 0.1
## Tiles added to the working area's width and height by each map size tier.
@export_range(0, 16, 1, "or_greater") var skill_arena_tiles_per_tier: int = 1
## How dark the game gets on the skills tab: 0 is not at all, 1 is black.
@export_range(0.0, 1.0, 0.01) var skills_dim: float = 0.5

## Gold price of each tier of a skill, in order, rounded to whole gold.
func skill_costs() -> PackedInt32Array:
	var costs := PackedInt32Array()
	for i in skill_tiers:
		costs.append(roundi(skill_first_cost * pow(skill_cost_growth, i)))
	return costs


@export_group("Bestiary")
## Goblins that must have been killed to unlock each paragraph, in order.
@export var bestiary_unlock_kills: PackedInt32Array = PackedInt32Array([10, 100, 1000])
## Gold price of each upgrade tier of a paragraph, in order. Its length is the number of tiers.
@export var bestiary_costs: PackedInt32Array = PackedInt32Array([10, 50, 500])
## Chance that a kill gives double gold, at each tier of the first paragraph.
@export var bestiary_double_gold_chances: PackedFloat32Array = PackedFloat32Array([0.1, 0.2, 0.3])
