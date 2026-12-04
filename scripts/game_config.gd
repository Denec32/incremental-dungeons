class_name GameConfig
extends Resource
## All tunable values. Edit config/game_config.tres in the inspector.

@export_group("Spawning")
## Seconds between goblin spawns (n).
@export_range(0.05, 60.0, 0.05, "or_greater") var spawn_interval: float = 2.0

@export_group("Goblin")
@export_range(1, 1000, 1, "or_greater") var goblin_max_hp: int = 3
## Gold awarded when a goblin dies.
@export_range(0, 1000, 1, "or_greater") var goblin_gold_reward: int = 1
@export_range(4.0, 256.0, 1.0, "or_greater") var goblin_size: float = 32.0
@export var goblin_color: Color = Color(0.2, 0.8, 0.2)
## How far from its tile's centre a goblin can spawn, in pixels.
@export_range(0.0, 64.0, 0.5, "or_greater") var goblin_spawn_radius: float = 3.0

@export_group("Cursor")
## Damage dealt each time the cursor enters or crosses a goblin (m).
@export_range(0, 1000, 1, "or_greater") var cursor_damage: int = 1

@export_group("Arena")
## Side length of the central square goblins spawn in.
@export_range(16.0, 2048.0, 1.0, "or_greater") var arena_size: float = 400.0
## The square is split into arena_tiles x arena_tiles tiles, one goblin per tile.
@export_range(1, 64, 1, "or_greater") var arena_tiles: int = 9
@export var arena_color: Color = Color(0.35, 0.35, 0.35)
@export var background_color: Color = Color.BLACK

@export_group("Debug")
## Outlines each tile. Never drawn in release exports.
@export var debug_tile_borders: bool = true
@export var debug_tile_border_color: Color = Color(1.0, 1.0, 1.0, 0.25)

@export_group("Gold UI")
@export_range(2.0, 128.0, 1.0, "or_greater") var coin_radius: float = 14.0
@export var coin_color: Color = Color(1.0, 0.84, 0.0)
@export_range(8, 128, 1, "or_greater") var gold_font_size: int = 28
