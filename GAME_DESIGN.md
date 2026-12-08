# Game Design

## Premise

An incremental game about slaying foes and conquering dungeons.

## Implemented

Values are set in `config/game_config.tres`; property names are in parentheses.

### Screen

- The background is black (`background_color`).

### Map

- The map is 36 tiles wide and 20 tall (`map_tiles`). Tiles are 64x64 pixels (`tile_size`).
- The working area is a square of 5x5 cave floor tiles in the middle of the map (`arena_tiles`). Enemies only appear there. It is meant to be expandable later; expanding it is not implemented.
- The working area lies on whole map tiles. The spare tiles do not split evenly, so it is half a tile left of and above the map's exact centre.
- A ring of edge and corner tiles, one tile wide, surrounds the working area: rocks descending into the abyss. Enemies never stand on it.
- Outside the ring the map is black.

### Cave tiles

- Pixel art in 32x32 images, shown at 2x (64x64 in the game) without smoothing. The images are in `assets/tiles/cave/`.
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

### Enemies

There will be several kinds of enemy. These rules are shared by all of them.

- One spawns every n seconds (`spawn_interval`) on a random free tile, at a random point within 3 pixels of its centre (`enemy_spawn_radius`).
- A tile is free when no enemy is on it. A killed enemy keeps its tile until its death animation ends.
- When every tile is taken, no enemy spawns.
- Enemies stand still, and only appear in the working area.
- Each has hit points, a gold reward, a hitbox and a death animation.

### Goblins

- A goblin is a pixel art cave dweller facing the viewer: dull grey-green skin, hunched, glowing eyes, scraps of hide and a small rusty dagger.
- Its images are 32x32 per frame in `assets/goblin/`, shown at 2x like the tiles.
- It has a breathing-bob idle animation: 4 frames, looping (`goblin_idle_fps`).
- When hit, including by the killing blow, it shakes side to side (`goblin_hit_shake`) and turns red (`goblin_hit_color`) for 0.2 seconds (`goblin_hit_duration`). Another hit starts this again. The hitbox does not shake.
- It dies by collapsing with a blood burst and fading away: 5 frames, played once, already falling in the first one (`goblin_death_fps`).
- Goblins are enemies and follow the rules under Enemies. Only goblins exist so far.
- Each has 12 hit points (`goblin_max_hp`), which are not shown on screen. Hit points and damage can be fractions.

### Sword cursor

- A plain pixel art sword stands in for the mouse cursor: pointing straight up, with one bright edge and one darker edge. The image is 32x32, in `assets/cursor/sword_upright.png`, shown at 2x like the tiles.
- The visible sword is 18x56 pixels, as tall as a goblin. It is centred on the mouse position.
- It is part of the map, so it grows and shrinks with the camera zoom. It is drawn above the buttons.
- Moving right mirrors it, putting the bright edge on the right. Moving left puts the bright edge on the left, as it starts. Moving straight up or down keeps it as it was.
- The system cursor is hidden. The sword is hidden until the mouse first moves, while it is outside the window, and while dragging the view (moving with the left button held). It comes back when the button is released.

### Attacking

- Moving the sword into or across an enemy deals m damage, 2 to start (`cursor_damage`). No click is needed.
- The whole sword hits: an 18x56 rectangle around it (`sword_hitbox`).
- It deals damage once per pass: the sword must leave and come back to hit again.
- One swipe hits every enemy in its path.
- Only moving the mouse deals damage. Dragging the view deals none, and an enemy brought under the sword by zooming or dragging is not hit until the sword leaves and comes back.
- The area of an enemy that can be hit is a 52x56 pixel rectangle matching the visible sprite (`goblin_hitbox`).
- At zero hit points an enemy dies: it cannot be hit again, and is removed when its death animation ends.

### Gold

- Killing an enemy gives gold (a goblin gives `goblin_gold_reward`), but only once its coin has reached the counter.
- Each gold dropped is its own small yellow coin (`coin_drop_radius`), so a kill with a reward of 5 drops 5, and double gold drops twice as many. They appear at the bottom left of the dying enemy, just beside it, spread over a small area (`coin_scatter`), fading in (`coin_fade_duration`) while rising straight up (`coin_rise_height`, `coin_rise_duration`). Each then flies straight to the counter (`coin_fly_duration`), and the total goes up by 1 as each arrives.
- Coins keep moving while a tab is open. A kill still counts for the bestiary at once.
- The total is shown in the top-left corner next to a yellow circle as a coin (`coin_radius`, `coin_color`, `gold_font_size`).
- Gold is not saved between sessions.

### Skills

- A button labelled Skills sits in the bottom-left corner. Pressing it opens the skills tab, and pressing it again closes it.
- The tab shows a map with a grid of squares, in no particular order: spawn rate, weapon damage and map size. Each shows its name, its tier out of 10, and the gold price of the next tier, or MAX.
- Each skill has 10 tiers (`skill_tiers`). The first costs 10 gold (`skill_first_cost`) and each costs 20% more than the one before (`skill_cost_growth`), rounded to whole gold: 10, 12, 14, 17, 21, 25, 30, 36, 43, 52. Buying takes the gold at once. A square is greyed out when it cannot be afforded or is maxed.
- While the tab is open the game is darkened by 50% (`skills_dim`) but not paused: enemies keep spawning. The gold stays bright.
- The sword is hidden and the normal mouse pointer comes back. No hits are dealt, and the wheel does not zoom nor does dragging move the view. On closing, the sword is hidden until the mouse moves.
- Spawn rate: each tier multiplies the time between spawns by 0.75 (`skill_spawn_interval_factor`).
- Weapon damage: each tier adds 10% of the base damage to each hit (`skill_damage_fraction`), so 2 becomes 2.2, 2.4 and so on up to 4 at tier 10.
- Map size: each tier adds 1 tile to the working area's width and height (`skill_arena_tiles_per_tier`), so 5x5 becomes 6x6, 7x7 and so on up to 15x15. It grows around the same centre, the ring of rocks moves out with it, and the whole map and the enemies on it stay where they are. The map itself stays 36x20.
- The skills tab is a map that can be navigated like the game's: the wheel zooms in steps of 1.25 times, from half size to double, towards the cursor, and holding the left mouse button and moving drags it. The squares sit in the middle with one square's width of empty space around them. The map starts centred and can be dragged, at any zoom, until one of its edges reaches the middle of the screen. A drag that ends on a square does not press it. These limits are fixed in code, not in the config.
- The Skills button and the squares are solid (not see-through) with a light border, brighter under the mouse and dark grey when disabled, so they read as buttons.
- Skills are not saved between sessions.

### Bestiary

- A button labelled Bestiary sits just above the Skills button. Pressing it opens the bestiary tab, and pressing it again closes it. Opening one tab closes the other.
- The tab behaves like the skills tab: the game is darkened (`skills_dim`) but keeps running, the sword is hidden, and there are no hits, zoom or dragging.
- The tab looks like an open book, in solid colours: a brown cover, two cream pages with a dark spine between them, dark ink text and tan buttons.
- The tab has a list of enemies on the left and the chosen enemy's page on the right, 1 part wide to 5. Only the goblin exists so far.
- A page has the enemy's picture at the top, then a short description (placeholder lorem ipsum for the goblin), then three paragraphs.
- A paragraph is locked until enough goblins are killed: 10, 100 and 1000 (`bestiary_unlock_kills`). While locked it is a big disabled button saying how many more to kill.
- An unlocked paragraph can be upgraded 3 times for gold, costing 10, 50 and 500 (`bestiary_costs`). The button is greyed out when it cannot be afforded or is maxed.
- Goblin paragraph 1: chance that a kill gives double gold, 10%, 20%, 30% by tier (`bestiary_double_gold_chances`).
- Goblin paragraphs 2 and 3: placeholder lorem ipsum, upgradable but with no effect yet.
- Kills and upgrades are not saved between sessions.
