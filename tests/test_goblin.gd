extends "res://tests/game_test.gd"
## Goblin hit detection, damage and death.

var goblin: Goblin


func before_each() -> void:
	goblin = spawn_at(add_main(), Vector2.ZERO)


func test_starts_with_configured_hp() -> void:
	assert_eq(goblin.hp, 3)


func test_cursor_entering_deals_damage_once() -> void:
	goblin.sweep_cursor(Vector2(-50, 0), Vector2.ZERO, 1)
	assert_eq(goblin.hp, 2, "after entering")
	goblin.sweep_cursor(Vector2.ZERO, Vector2(3, 3), 1)
	assert_eq(goblin.hp, 2, "after moving inside")
	goblin.sweep_cursor(Vector2(3, 3), Vector2(50, 0), 1)
	assert_eq(goblin.hp, 2, "after leaving")


func test_reentering_deals_damage_again() -> void:
	goblin.sweep_cursor(Vector2(-50, 0), Vector2.ZERO, 1)
	goblin.sweep_cursor(Vector2.ZERO, Vector2(-50, 0), 1)
	goblin.sweep_cursor(Vector2(-50, 0), Vector2.ZERO, 1)
	assert_eq(goblin.hp, 1)


func test_fast_swipe_across_deals_damage() -> void:
	goblin.sweep_cursor(Vector2(-80, -80), Vector2(80, 80), 1)
	assert_eq(goblin.hp, 2)


func test_near_miss_deals_no_damage() -> void:
	goblin.sweep_cursor(Vector2(-80, 11), Vector2(80, 11), 1)
	assert_eq(goblin.hp, 3)


func test_goblin_spawned_under_cursor_is_not_hit_until_reentry() -> void:
	goblin.init_cursor(Vector2.ZERO)
	goblin.sweep_cursor(Vector2.ZERO, Vector2(2, 0), 1)
	assert_eq(goblin.hp, 3, "cursor never left")
	goblin.sweep_cursor(Vector2(2, 0), Vector2(50, 0), 1)
	goblin.sweep_cursor(Vector2(50, 0), Vector2.ZERO, 1)
	assert_eq(goblin.hp, 2, "cursor came back")


func test_plays_the_death_animation_at_zero_hp_then_is_removed() -> void:
	var sprite: AnimatedSprite2D = goblin.get_node("Sprite")
	goblin.take_damage(2)
	assert_eq(sprite.animation, &"idle", "alive at 1 hp")
	goblin.take_damage(1)
	assert_eq(sprite.animation, &"death", "dead at 0 hp")
	if sprite.animation != &"death":
		return
	assert_eq(sprite.sprite_frames.get_frame_count(&"death"), 5)
	assert_false(sprite.sprite_frames.get_animation_loop(&"death"))
	assert_false(goblin.is_queued_for_deletion(), "stays while dying")
	await wait_seconds(0.5)
	assert_false(is_instance_valid(goblin), "removed after the animation")



func test_overkill_rewards_only_once() -> void:
	watch_signals(goblin)
	goblin.take_damage(100)
	goblin.take_damage(100)
	assert_signal_emit_count(goblin, "died", 1)
	assert_signal_emitted_with_parameters(goblin, "died", [5])


func test_hitbox_matches_the_sprite_by_default() -> void:
	# The art covers 26x28 pixels, shown at 2x.
	assert_eq(GameConfig.new().get("goblin_hitbox"), Vector2(52, 56))


func test_plays_a_looping_idle_animation() -> void:
	var sprite: AnimatedSprite2D = goblin.get_node_or_null("Sprite")
	assert_not_null(sprite)
	if sprite == null:
		return
	assert_eq(sprite.animation, &"idle")
	assert_true(sprite.is_playing())
	assert_eq(sprite.sprite_frames.get_frame_count(&"idle"), 4)
	assert_true(sprite.sprite_frames.get_animation_loop(&"idle"))
	assert_eq(sprite.sprite_frames.get_animation_speed(&"idle"), 5.0)
	assert_eq(sprite.sprite_frames.get_frame_texture(&"idle", 0).get_size(), Vector2(32, 32))


func test_sprite_pixels_are_as_big_as_the_tiles_pixels() -> void:
	var sprite: AnimatedSprite2D = goblin.get_node_or_null("Sprite")
	assert_not_null(sprite)
	if sprite:
		# A 32 px tile image fills a tile of 50 in the test config.
		assert_eq(sprite.scale, Vector2.ONE * 50.0 / 32.0)


func test_turns_red_for_a_brief_moment_when_hit() -> void:
	var sprite: AnimatedSprite2D = goblin.get_node("Sprite")
	goblin.take_damage(1)
	assert_gt(sprite.modulate.r, sprite.modulate.g, "red when hit")
	await wait_seconds(0.4)
	assert_eq(sprite.modulate, Color.WHITE, "back to normal")


func test_shakes_when_hit_without_moving_its_hitbox() -> void:
	var sprite: AnimatedSprite2D = goblin.get_node("Sprite")
	var hitbox := goblin.get_rect()
	goblin.take_damage(1)
	var offsets := {}
	for i in 8:
		offsets[signf(sprite.position.x)] = true
		assert_eq(goblin.get_rect(), hitbox, "hitbox stays put")
		await wait_seconds(0.02)
	assert_true(offsets.has(-1.0) and offsets.has(1.0), "moved to both sides")
	await wait_seconds(0.2)
	assert_eq(sprite.position, Vector2.ZERO, "back in place")


func test_another_hit_starts_the_effect_again() -> void:
	var sprite: AnimatedSprite2D = goblin.get_node("Sprite")
	goblin.take_damage(1)
	await wait_seconds(0.14)
	goblin.take_damage(1)
	# The first hit's effect would have ended by now.
	await wait_seconds(0.12)
	assert_ne(sprite.modulate, Color.WHITE, "still red from the second hit")


func test_the_killing_blow_also_turns_red_and_shakes_while_falling() -> void:
	var config := make_config()
	# A death animation that outlasts the hit effect.
	config.goblin_death_fps = 5.0
	var dying := spawn_at(add_main(config), Vector2.ZERO)
	var sprite: AnimatedSprite2D = dying.get_node("Sprite")
	dying.take_damage(3)
	assert_eq(sprite.animation, &"death", "falls at once")
	assert_gt(sprite.modulate.r, sprite.modulate.g, "red")
	assert_ne(sprite.position.x, 0.0, "shaking")
	await wait_seconds(0.4)
	assert_eq(sprite.modulate, Color.WHITE, "back to normal")
	assert_eq(sprite.position, Vector2.ZERO, "back in place")


func test_is_already_falling_on_the_first_death_frame() -> void:
	var frames: SpriteFrames = goblin.get_node("Sprite").sprite_frames
	var standing := frames.get_frame_texture(&"idle", 0).get_image().get_used_rect()
	var first := frames.get_frame_texture(&"death", 0).get_image().get_used_rect()
	# Art pixels, measured from the top of the frame: the head has clearly dropped.
	assert_gte(first.position.y - standing.position.y, 8)
