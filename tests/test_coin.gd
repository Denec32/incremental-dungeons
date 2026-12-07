extends "res://tests/game_test.gd"
## The coin that appears beside a dying goblin and flies to the gold counter.


func coins(main: Node) -> Array:
	return main.get_node("CoinLayer").get_children()


func counter_centre(main: Node) -> Vector2:
	return main.get_node("HUD/Gold/CoinIcon").get_global_rect().get_center()


func test_a_kill_makes_a_coin_for_each_gold_and_gold_waits_for_them() -> void:
	var main := add_main()
	main.spawn_enemy().take_damage(3)
	assert_eq(coins(main).size(), 5, "the reward is 5")
	assert_eq(main.gold, 0)
	assert_eq(main.get_node("HUD/Gold/Amount").text, "0")


func test_coin_appears_at_the_bottom_left_next_to_the_goblin_invisible() -> void:
	var main := add_main()
	var goblin := spawn_at(main, Vector2(-40, 10))
	goblin.take_damage(3)
	var coin: Node2D = coins(main)[0]
	var expected: Vector2 = main.get_node("Arena").get_global_transform_with_canvas() * (
			goblin.position + Vector2(-10 - 3, 10))
	assert_almost_eq(coin.position, expected, Vector2.ONE * 0.01)
	assert_eq(coin.modulate.a, 0.0)


func test_coin_fades_in_and_rises() -> void:
	var main := add_main()
	spawn_at(main, Vector2.ZERO).take_damage(3)
	var coin: Node2D = coins(main)[0]
	var start := coin.position
	await wait_seconds(0.08)
	assert_gt(coin.modulate.a, 0.99, "fully visible after the fade")
	assert_lt(coin.position.y, start.y, "moved up")
	assert_almost_eq(coin.position.x, start.x, 0.01, "straight up")
	assert_eq(main.gold, 0, "still in the air")


func test_coin_flies_to_the_counter_then_gold_is_added() -> void:
	var main := add_main()
	spawn_at(main, Vector2.ZERO).take_damage(3)
	var coin: Node2D = coins(main)[0]
	await wait_seconds(0.15)
	assert_eq(main.gold, 0, "still flying")
	assert_lt(coin.position.distance_to(counter_centre(main)), 1000.0)
	await wait_seconds(0.2)
	assert_eq(main.gold, 5)
	assert_eq(main.get_node("HUD/Gold/Amount").text, "5")
	assert_eq(coins(main).size(), 0, "coin removed on arrival")


func test_coin_ends_on_the_counter() -> void:
	var main := add_main()
	spawn_at(main, Vector2.ZERO).take_damage(3)
	var coin: Node2D = coins(main)[0]
	var positions: Array[Vector2] = []
	coin.arrived.connect(func() -> void: positions.append(coin.position))
	await wait_seconds(0.4)
	assert_eq(positions.size(), 1)
	if positions.size() == 1:
		assert_almost_eq(positions[0], counter_centre(main), Vector2.ONE * 0.01)


func test_double_gold_drops_twice_the_coins_and_all_arrive() -> void:
	var main := add_main()
	main.bestiary.raise(Bestiary.GOBLIN, 0)
	main.bestiary.raise(Bestiary.GOBLIN, 0)
	main.spawn_enemy().take_damage(3)
	assert_eq(coins(main).size(), 10)
	await wait_seconds(0.4)
	assert_eq(main.gold, 10)
	assert_eq(coins(main).size(), 0)


func test_a_reward_of_zero_drops_no_coins() -> void:
	var config := make_config()
	config.goblin_gold_reward = 0
	var main := add_main(config)
	main.spawn_enemy().take_damage(3)
	assert_eq(coins(main).size(), 0)


func test_each_coin_adds_one_gold() -> void:
	var main := add_main()
	main.spawn_enemy().take_damage(3)
	var arrivals := [0]
	for coin: GoldCoin in coins(main):
		coin.arrived.connect(func() -> void: arrivals[0] += 1)
	await wait_seconds(0.4)
	assert_eq(arrivals[0], 5)
	assert_eq(main.gold, 5)


func test_dropped_coins_are_smaller_than_the_counter_coin_and_scattered() -> void:
	var config := make_config()
	config.coin_scatter = 15.0
	var main := add_main(config)
	main.spawn_enemy().take_damage(3)
	var coin: GoldCoin = coins(main)[0]
	assert_eq(coin.radius(), 3.0)
	assert_lt(coin.radius(), config.coin_radius)
	var spots := {}
	for c: GoldCoin in coins(main):
		spots[c.position] = true
	assert_gt(spots.size(), 1, "coins do not sit on one spot")
