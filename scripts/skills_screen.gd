class_name SkillsScreen
extends Control
## The skills tab: a dark veil over the game and a grid of squares, one per skill.

## A square was pressed.
signal skill_pressed(id: StringName)

const SQUARE_SIZE := Vector2(180, 180)

var _dim: ColorRect
var _grid: GridContainer


func _init() -> void:
	name = "SkillsScreen"
	set_anchors_preset(PRESET_FULL_RECT)
	hide()
	_dim = ColorRect.new()
	_dim.name = "Dim"
	_dim.set_anchors_preset(PRESET_FULL_RECT)
	add_child(_dim)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(PRESET_FULL_RECT)
	centre.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(centre)
	_grid = GridContainer.new()
	_grid.name = "Grid"
	_grid.columns = 3
	_grid.add_theme_constant_override("h_separation", 16)
	_grid.add_theme_constant_override("v_separation", 16)
	centre.add_child(_grid)
	for id in Skills.IDS:
		var square := Button.new()
		square.name = id
		ButtonStyle.apply(square)
		square.custom_minimum_size = SQUARE_SIZE
		square.pressed.connect(skill_pressed.emit.bind(id))
		_grid.add_child(square)


func setup(config: GameConfig) -> void:
	_dim.color = Color(0, 0, 0, config.skills_dim)


## Redraws the squares: tier, next price, and whether it can be bought with `gold`.
func refresh(skills: Skills, gold: int) -> void:
	for id in Skills.IDS:
		var square: Button = _grid.get_node(NodePath(id))
		var tier := skills.tier(id)
		var line := "MAX" if skills.is_maxed(id) else "%d gold" % skills.next_cost(id)
		square.text = "%s\n%d/%d\n%s" % [Skills.NAMES[id], tier, skills.max_tier(), line]
		square.disabled = skills.is_maxed(id) or skills.next_cost(id) > gold
