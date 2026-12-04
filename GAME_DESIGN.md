# Game Design

## Premise

An incremental game about slaying foes and conquering dungeons.

## Implemented

Values are set in `config/game_config.tres`; property names are in parentheses.

### Screen

- The background is black (`background_color`).
- A grey square sits in the middle of the screen (`arena_color`).
- The square is a map of 5x5 tiles. The number of tiles per side is configurable (`arena_tiles`).
- The square is made of its tiles: its size on screen is the number of tiles per side times the size of a tile (`tile_size`).
- For debugging, tiles are outlined (`debug_tile_borders`, `debug_tile_border_color`). Release exports never draw the outlines.

### Goblins

- A goblin is a green square (`goblin_size`, `goblin_color`).
- One spawns every n seconds (`spawn_interval`) on a random free tile, at a random point within 3 pixels of its centre (`goblin_spawn_radius`).
- A tile is free when no goblin is on it. Killing a goblin frees its tile.
- When every tile is taken, no goblin spawns.
- Goblins stand still.
- Each has hit points (`goblin_max_hp`), which are not shown on screen.

### Attacking

- Moving the cursor into or across a goblin deals m damage (`cursor_damage`). No click is needed.
- It deals damage once per pass: the cursor must leave and come back to hit again.
- One swipe hits every goblin in its path.
- At zero hit points a goblin dies and is removed.

### Gold

- Killing a goblin gives gold (`goblin_gold_reward`).
- The total is shown in the top-left corner next to a yellow circle as a coin (`coin_radius`, `coin_color`, `gold_font_size`).
- Gold is not saved between sessions.
