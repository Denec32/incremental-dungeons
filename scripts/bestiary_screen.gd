class_name BestiaryScreen
extends Control
## The bestiary tab: a dark veil over the game, a list of enemies on the left and the
## chosen enemy's picture, description and three upgradable paragraphs on the right.

## The upgrade button of a paragraph was pressed.
signal upgrade_pressed(id: StringName, paragraph: int)

const PICTURES := {Bestiary.GOBLIN: Goblin.IDLE_SHEET}
const PICTURE_SIZE := 128.0
const COVER := Color(0.32, 0.17, 0.08)
const COVER_EDGE := Color(0.17, 0.09, 0.04)
const PAGE := Color(0.93, 0.87, 0.7)
const PAGE_EDGE := Color(0.75, 0.66, 0.45)
const SPINE := Color(0.2, 0.1, 0.05)
## Texts of the paragraphs that only have placeholder text so far.
const PLACEHOLDER := "Lorem ipsum dolor sit amet, consectetur adipiscing elit."

var selected: StringName = Bestiary.GOBLIN

var _dim: ColorRect
var _picture: TextureRect
var _description: Label
var _chances: PackedFloat32Array
var _paragraphs: Array[Control] = []


func _init() -> void:
	name = "BestiaryScreen"
	set_anchors_preset(PRESET_FULL_RECT)
	hide()
	_dim = ColorRect.new()
	_dim.name = "Dim"
	_dim.set_anchors_preset(PRESET_FULL_RECT)
	add_child(_dim)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(PRESET_FULL_RECT)
	margin.mouse_filter = MOUSE_FILTER_IGNORE
	# Leaves the corner with the Skills and Bestiary buttons free.
	margin.add_theme_constant_override("margin_left", 160)
	for side in ["margin_top", "margin_right", "margin_bottom"]:
		margin.add_theme_constant_override(side, 48)
	add_child(margin)
	margin.add_child(_make_book())


## A cover with two pages side by side, a spine between them. The pages are 1 and 5 wide.
func _make_book() -> Control:
	var book := PanelContainer.new()
	book.name = "Book"
	book.add_theme_stylebox_override("panel", _solid(COVER, 18, COVER_EDGE))
	var ink := Theme.new()
	ink.set_color("font_color", "Label", ButtonStyle.INK)
	book.theme = ink
	var spread := HBoxContainer.new()
	spread.add_theme_constant_override("separation", 0)
	book.add_child(spread)
	spread.add_child(_make_page("List", 1.0, _make_list()))
	var spine := ColorRect.new()
	spine.name = "Spine"
	spine.color = SPINE
	spine.custom_minimum_size = Vector2(10, 0)
	spread.add_child(spine)
	spread.add_child(_make_page("Details", 5.0, _make_details()))
	return book


func _make_page(page_name: String, width: float, content: Control) -> Control:
	var page := PanelContainer.new()
	page.name = page_name
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.size_flags_stretch_ratio = width
	page.add_theme_stylebox_override("panel", _solid(PAGE, 20, PAGE_EDGE))
	page.add_child(content)
	return page


static func _solid(fill: Color, margin: int, edge: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(2)
	box.set_content_margin_all(margin)
	return box


func _make_list() -> Control:
	var list := VBoxContainer.new()
	list.name = "Entries"
	for id in Bestiary.IDS:
		var entry := Button.new()
		entry.name = id
		entry.text = Bestiary.NAMES[id]
		ButtonStyle.apply_page(entry)
		entry.pressed.connect(show_enemy.bind(id))
		list.add_child(entry)
	return list


func _make_details() -> Control:
	var details := VBoxContainer.new()
	details.name = "Content"
	details.add_theme_constant_override("separation", 12)
	_picture = TextureRect.new()
	_picture.name = "Picture"
	_picture.custom_minimum_size = Vector2.ONE * PICTURE_SIZE
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	details.add_child(_picture)
	_description = Label.new()
	_description.name = "Description"
	_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.add_child(_description)
	for i in Bestiary.PARAGRAPHS:
		var paragraph := _make_paragraph(i)
		_paragraphs.append(paragraph)
		details.add_child(paragraph)
	return details


func _make_paragraph(index: int) -> Control:
	var box := VBoxContainer.new()
	box.name = "Paragraph%d" % index
	var unlock := Button.new()
	unlock.name = "Unlock"
	unlock.disabled = true
	unlock.custom_minimum_size = Vector2(0, 72)
	ButtonStyle.apply_page(unlock)
	box.add_child(unlock)
	var text := Label.new()
	text.name = "Text"
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(text)
	var upgrade := Button.new()
	upgrade.name = "Upgrade"
	ButtonStyle.apply_page(upgrade)
	upgrade.pressed.connect(func() -> void: upgrade_pressed.emit(selected, index))
	box.add_child(upgrade)
	return box


func setup(config: GameConfig) -> void:
	_dim.color = Color(0, 0, 0, config.skills_dim)
	_chances = config.bestiary_double_gold_chances


## Shows another enemy's page.
func show_enemy(id: StringName) -> void:
	selected = id
	_picture.texture = _first_frame(PICTURES[id])
	_description.text = Bestiary.DESCRIPTIONS[id]


## Redraws the selected enemy's paragraphs: locked ones with the kills still needed,
## unlocked ones with their effect and the next upgrade.
func refresh(bestiary: Bestiary, gold: int) -> void:
	if _picture.texture == null:
		show_enemy(selected)
	for i in Bestiary.PARAGRAPHS:
		var box := _paragraphs[i]
		var unlocked := bestiary.is_unlocked(selected, i)
		var unlock: Button = box.get_node("Unlock")
		var text: Label = box.get_node("Text")
		var upgrade: Button = box.get_node("Upgrade")
		unlock.visible = not unlocked
		text.visible = unlocked
		upgrade.visible = unlocked
		if not unlocked:
			unlock.text = "Kill %d more %s to unlock" % [
				bestiary.kills_needed(selected, i), Bestiary.PLURALS[selected]]
			continue
		var tier := bestiary.tier(selected, i)
		text.text = _paragraph_text(i, tier)
		var maxed := bestiary.is_maxed(selected, i)
		var price := "MAX" if maxed else "%d gold" % bestiary.next_cost(selected, i)
		upgrade.text = "Level %d/%d: %s" % [tier, bestiary.max_tier(), price]
		if i == Bestiary.DOUBLE_GOLD and not maxed:
			upgrade.text = "Level %d/%d: upgrade to %d%% for %s" % [
				tier, bestiary.max_tier(), roundi(_chances[tier] * 100.0), price]
		upgrade.disabled = maxed or bestiary.next_cost(selected, i) > gold


func _paragraph_text(paragraph: int, tier: int) -> String:
	if paragraph != Bestiary.DOUBLE_GOLD:
		return PLACEHOLDER
	var chance := 0.0 if tier == 0 else _chances[tier - 1]
	return "Chance to get x2 gold from a kill: %d%%" % roundi(chance * 100.0)


static func _first_frame(sheet: Texture2D) -> AtlasTexture:
	var frame := AtlasTexture.new()
	frame.atlas = sheet
	frame.region = Rect2(0, 0, Goblin.FRAME_SIZE, Goblin.FRAME_SIZE)
	return frame
