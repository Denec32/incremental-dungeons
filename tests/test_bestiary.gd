extends "res://tests/game_test.gd"
## The bestiary tab: the enemy list, the description, and the three upgradable paragraphs.
## The test config unlocks them at 2, 4 and 6 kills, prices tiers 10, 50 and 500, and makes
## the x2 gold chance 0% at tier 1 and 100% at tiers 2 and 3.

var main: Node


func before_each() -> void:
	main = add_main()


func button() -> Button:
	return main.get_node("HUD/BestiaryButton")


func skills_button() -> Button:
	return main.get_node("HUD/SkillsButton")


func screen() -> Control:
	return main.get_node("HUD/BestiaryScreen")


func part(paragraph: int, node_name: String) -> Control:
	return screen().find_child("Paragraph%d" % paragraph, true, false).find_child(node_name, true, false)


func open() -> void:
	button().pressed.emit()


## Kills goblins and waits until their coins have reached the counter.
func kill_goblins(count: int) -> void:
	for i in count:
		main.spawn_enemy().take_damage(3)
	await wait_seconds(0.4)


func upgrade(paragraph: int) -> void:
	part(paragraph, "Upgrade").pressed.emit()


func test_button_says_bestiary_and_sits_just_above_the_skills_button() -> void:
	assert_eq(button().text, "Bestiary")
	assert_lt(button().get_global_rect().end.y, skills_button().get_global_rect().position.y + 0.01)
	assert_gt(button().get_global_rect().end.y, skills_button().get_global_rect().position.y - 20.0, "just above")
	assert_eq(button().get_global_rect().position.x, skills_button().get_global_rect().position.x)


func test_tab_starts_closed_and_the_button_toggles_it() -> void:
	assert_false(screen().visible)
	open()
	assert_true(screen().visible)
	open()
	assert_false(screen().visible)


func test_opening_one_tab_closes_the_other() -> void:
	open()
	skills_button().pressed.emit()
	assert_false(screen().visible, "bestiary closed")
	assert_true(main.get_node("HUD/SkillsScreen").visible)
	open()
	assert_true(screen().visible)
	assert_false(main.get_node("HUD/SkillsScreen").visible, "skills closed")


func test_list_is_one_part_wide_and_the_description_five() -> void:
	assert_eq(screen().find_child("List", true, false).size_flags_stretch_ratio, 1.0)
	assert_eq(screen().find_child("Details", true, false).size_flags_stretch_ratio, 5.0)


func test_list_has_the_goblin() -> void:
	var entry: Button = screen().find_child("goblin", true, false)
	assert_not_null(entry)
	assert_eq(entry.text, "Goblin")


func test_description_has_the_picture_then_the_text() -> void:
	var picture: TextureRect = screen().find_child("Picture", true, false)
	var description: Label = screen().find_child("Description", true, false)
	assert_not_null(picture.texture)
	assert_string_contains(description.text, "Lorem ipsum")
	assert_lt(picture.get_index(), description.get_index())


func test_every_paragraph_starts_locked_with_a_button_saying_how_many_to_kill() -> void:
	for i in 3:
		var unlock: Button = part(i, "Unlock")
		assert_true(unlock.visible, "unlock %d" % i)
		assert_true(unlock.disabled)
		assert_false(part(i, "Upgrade").visible)
	assert_string_contains(part(0, "Unlock").text, "2")
	assert_string_contains(part(1, "Unlock").text, "4")
	assert_string_contains(part(2, "Unlock").text, "6")
	assert_string_contains(part(0, "Unlock").text, "goblins")


func test_killing_goblins_counts_and_unlocks_paragraphs_in_order() -> void:
	await kill_goblins(2)
	assert_eq(main.bestiary.kills(Bestiary.GOBLIN), 2)
	assert_false(part(0, "Unlock").visible, "first unlocked")
	assert_true(part(0, "Upgrade").visible)
	assert_true(part(1, "Unlock").visible, "second still locked")
	assert_string_contains(part(1, "Unlock").text, "2 more", "4 needed, 2 killed")
	await kill_goblins(4)
	assert_false(part(1, "Unlock").visible)
	assert_false(part(2, "Unlock").visible)


func test_first_paragraph_is_the_double_gold_chance() -> void:
	var config := make_config()
	config.bestiary_double_gold_chances = PackedFloat32Array([0.1, 0.2, 0.3])
	main = add_main(config)
	await kill_goblins(2)
	assert_string_contains(part(0, "Text").text, "x2 gold")
	assert_string_contains(part(0, "Text").text, " 0%")
	assert_string_contains(part(0, "Upgrade").text, "10%")
	main.gold = 10
	upgrade(0)
	assert_string_contains(part(0, "Text").text, "10%")
	assert_string_contains(part(0, "Upgrade").text, "20%")


func test_upgrading_takes_gold_and_raises_the_tier() -> void:
	await kill_goblins(2)
	main.gold = 15
	upgrade(0)
	assert_eq(main.bestiary.tier(Bestiary.GOBLIN, 0), 1)
	assert_eq(main.gold, 5)
	assert_eq(main.get_node("HUD/Gold/Amount").text, "5")


func test_cannot_upgrade_without_gold_or_while_locked() -> void:
	await kill_goblins(2)
	main.gold = 9
	upgrade(0)
	assert_eq(main.bestiary.tier(Bestiary.GOBLIN, 0), 0)
	assert_eq(main.gold, 9)
	main.gold = 1000
	main.buy_upgrade(Bestiary.GOBLIN, 1)
	assert_eq(main.bestiary.tier(Bestiary.GOBLIN, 1), 0, "locked")
	assert_eq(main.gold, 1000)


func test_upgrades_cost_10_then_50_then_500_and_stop_at_three() -> void:
	await kill_goblins(2)
	main.gold = 1000
	for i in 4:
		upgrade(0)
	assert_eq(main.bestiary.tier(Bestiary.GOBLIN, 0), 3)
	assert_eq(main.gold, 440)
	assert_true(part(0, "Upgrade").disabled)
	assert_string_contains(part(0, "Upgrade").text, "MAX")


func test_upgrade_button_is_disabled_when_it_cannot_be_afforded() -> void:
	await kill_goblins(2)
	main.gold = 9
	main._update_gold_label()
	assert_true(part(0, "Upgrade").disabled)
	main.gold = 10
	main._update_gold_label()
	assert_false(part(0, "Upgrade").disabled)


func test_the_other_paragraphs_upgrade_too() -> void:
	await kill_goblins(6)
	main.gold = 100
	upgrade(1)
	upgrade(2)
	assert_eq(main.bestiary.tier(Bestiary.GOBLIN, 1), 1)
	assert_eq(main.bestiary.tier(Bestiary.GOBLIN, 2), 1)
	assert_eq(main.gold, 80)
	assert_string_contains(part(1, "Text").text, "Lorem ipsum")


func test_gold_is_doubled_only_by_a_tier_whose_chance_hits() -> void:
	await kill_goblins(2)
	main.gold = 0
	await kill_goblins(1)
	assert_eq(main.gold, 5, "no tier")
	main.gold = 10
	upgrade(0)
	assert_eq(main.gold, 0)
	await kill_goblins(1)
	assert_eq(main.gold, 5, "tier 1 is 0%")
	main.gold = 50
	upgrade(0)
	await kill_goblins(1)
	assert_eq(main.gold, 10, "tier 2 is 100%")


func test_game_is_dimmed_and_the_sword_put_away_while_open() -> void:
	var event := InputEventMouseMotion.new()
	event.position = Vector2(10, 10)
	get_viewport().push_input(event, true)
	assert_true(main.get_node("SwordLayer/Sword").visible)
	open()
	assert_eq(screen().get_node("Dim").color, Color(0, 0, 0, 0.5))
	assert_false(main.get_node("SwordLayer/Sword").visible)
	assert_false(main.get_node("SpawnTimer").is_stopped())


func test_no_damage_while_open() -> void:
	var goblin := spawn_at(main, Vector2(0, 0))
	open()
	for x in [-30.0, 30.0]:
		var event := InputEventMouseMotion.new()
		event.position = main.get_node("Arena").get_global_transform_with_canvas() * Vector2(x, 0)
		get_viewport().push_input(event, true)
	assert_eq(goblin.hp, 3)


func test_buttons_are_fully_opaque_in_every_state() -> void:
	await kill_goblins(2)
	for node: Button in [button(), part(0, "Unlock"), part(0, "Upgrade"), screen().find_child("goblin", true, false)]:
		for state in ["normal", "hover", "pressed", "disabled"]:
			var style := node.get_theme_stylebox(state) as StyleBoxFlat
			assert_not_null(style, "%s %s" % [node.name, state])
			if style != null:
				assert_eq(style.bg_color.a, 1.0, "%s %s" % [node.name, state])


func panel_color(node_name: String) -> Color:
	var panel: PanelContainer = screen().find_child(node_name, true, false)
	var style := panel.get_theme_stylebox("panel") as StyleBoxFlat
	assert_not_null(style, node_name)
	return style.bg_color if style != null else Color.TRANSPARENT


func test_looks_like_a_book_with_a_cover_two_solid_pages_and_a_spine() -> void:
	var cover := panel_color("Book")
	assert_eq(cover.a, 1.0, "cover is solid")
	for page in ["List", "Details"]:
		assert_eq(panel_color(page).a, 1.0, "%s is solid" % page)
		assert_ne(panel_color(page), cover, "%s differs from the cover" % page)
	assert_eq(panel_color("List"), panel_color("Details"), "pages match")
	var spine: ColorRect = screen().find_child("Spine", true, false)
	assert_not_null(spine)
	assert_eq(spine.color.a, 1.0)
	assert_lt(screen().find_child("List", true, false).get_index(), spine.get_index())
	assert_lt(spine.get_index(), screen().find_child("Details", true, false).get_index())


func test_text_is_dark_ink_on_the_pages() -> void:
	var ink: Color = screen().find_child("Description", true, false).get_theme_color("font_color")
	assert_lt(ink.v, 0.4)
