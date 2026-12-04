# Game Design

## Premise

An incremental game about slaying foes and conquering dungeons.

## Implemented

Values are set in `config/game_config.tres`; property names are in parentheses.

### Screen

- The background is black (`background_color`).
- A grey square sits in the middle of the screen (`arena_size`, `arena_color`).

### Goblins

- A goblin is a green square (`goblin_size`, `goblin_color`).
- One spawns every n seconds (`spawn_interval`) at a random point inside the grey square.
- Goblins stand still.
- There is no limit on how many can exist, and they can overlap.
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
