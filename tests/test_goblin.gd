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


func test_dies_and_is_removed_at_zero_hp() -> void:
	goblin.take_damage(2)
	assert_false(goblin.is_queued_for_deletion(), "alive at 1 hp")
	goblin.take_damage(1)
	assert_true(goblin.is_queued_for_deletion(), "dead at 0 hp")
	await wait_process_frames(2)
	assert_false(is_instance_valid(goblin), "removed from the scene")


func test_overkill_rewards_only_once() -> void:
	watch_signals(goblin)
	goblin.take_damage(100)
	goblin.take_damage(100)
	assert_signal_emit_count(goblin, "died", 1)
	assert_signal_emitted_with_parameters(goblin, "died", [5])
