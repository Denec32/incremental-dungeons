# Game Design

## Premise

An incremental game about slaying foes and conquering dungeons.

## Implemented

Values are set in `config/game_config.tres`; property names are in parentheses.

### Screen

- The background is black (`background_color`).

### Map

- The map is 36 tiles wide and 20 tall (`map_tiles`). Tiles are 64x64 pixels (`tile_size`).
- The working area is a square of 5x5 cave floor tiles in the middle of the map (`arena_tiles`). Goblins only appear there. It is meant to be expandable later; expanding it is not implemented.
- The working area lies on whole map tiles. The spare tiles do not split evenly, so it is half a tile left of and above the map's exact centre.
- A ring of edge and corner tiles, one tile wide, surrounds the working area: rocks descending into the abyss. Goblins never stand on it.
- Outside the ring the map is black.
- For debugging, every tile of the map is outlined (`debug_tile_borders`, `debug_tile_border_color`). Release exports never draw the outlines.

### Cave tiles

- Pixel art drawn on a 32x32 grid and exported at 64x64, shown without smoothing. The images are in `assets/tiles/cave/`.
- Cool grey stone, fading to black. Seen in 3/4 view: thin rocky rims at the top and sides, a tall rock face at the bottom.
- There are 4 floor variations, picked at random for each tile when the game starts.
- There is 1 tile for each of the 4 edges and 4 outer corners. Inner corners do not exist.

### Camera

- The game starts centred on the working area, with 10 tiles visible top to bottom (`default_visible_tiles`). How many are visible across depends on the screen's shape.
- The mouse wheel zooms smoothly (`zoom_step`, `zoom_smoothing`), from 5 tiles visible top to bottom (`min_visible_tiles`) to 20 (`max_visible_tiles`).
- Zooming is towards the cursor: the point under it stays put, except where the map's edge stops it.
- Holding the left mouse button and moving drags the view, except when fully zoomed out.
- Zooming all the way out glides the view to the centre of the map, where it stays. On a screen narrower than the map, the sides are cut off until you zoom back in.
- The view never goes past the map's edges. Along a direction where the view is larger than the map, the map is centred.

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
- Only moving the cursor deals damage. Dragging the view deals none, and a goblin brought under the cursor by zooming or dragging is not hit until the cursor leaves and comes back.
- At zero hit points a goblin dies and is removed.

### Gold

- Killing a goblin gives gold (`goblin_gold_reward`).
- The total is shown in the top-left corner next to a yellow circle as a coin (`coin_radius`, `coin_color`, `gold_font_size`).
- Gold is not saved between sessions.
