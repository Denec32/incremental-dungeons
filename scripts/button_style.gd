class_name ButtonStyle
## Gives buttons solid, bordered backgrounds, so they stand out from the game behind them.

const BORDER := Color(0.75, 0.75, 0.8)
const NORMAL := Color(0.22, 0.22, 0.28)
const HOVER := Color(0.32, 0.32, 0.4)
const PRESSED := Color(0.14, 0.14, 0.18)
const DISABLED := Color(0.12, 0.12, 0.14)
const DISABLED_BORDER := Color(0.35, 0.35, 0.38)


static func apply(button: Button) -> void:
	button.add_theme_stylebox_override("normal", _box(NORMAL, BORDER))
	button.add_theme_stylebox_override("hover", _box(HOVER, Color.WHITE))
	button.add_theme_stylebox_override("pressed", _box(PRESSED, BORDER))
	button.add_theme_stylebox_override("disabled", _box(DISABLED, DISABLED_BORDER))
	var focus := _box(Color(0, 0, 0, 0), Color.WHITE)
	button.add_theme_stylebox_override("focus", focus)


const PAGE_BORDER := Color(0.35, 0.22, 0.1)
const PAGE_NORMAL := Color(0.8, 0.68, 0.46)
const PAGE_HOVER := Color(0.88, 0.77, 0.55)
const PAGE_PRESSED := Color(0.68, 0.56, 0.36)
const PAGE_DISABLED := Color(0.75, 0.7, 0.58)
const PAGE_DISABLED_BORDER := Color(0.6, 0.52, 0.4)
const INK := Color(0.2, 0.12, 0.06)


## Like apply, for buttons on a parchment page: tan with brown borders and dark ink.
static func apply_page(button: Button) -> void:
	button.add_theme_stylebox_override("normal", _box(PAGE_NORMAL, PAGE_BORDER))
	button.add_theme_stylebox_override("hover", _box(PAGE_HOVER, INK))
	button.add_theme_stylebox_override("pressed", _box(PAGE_PRESSED, PAGE_BORDER))
	button.add_theme_stylebox_override("disabled", _box(PAGE_DISABLED, PAGE_DISABLED_BORDER))
	button.add_theme_stylebox_override("focus", _box(Color(0, 0, 0, 0), INK))
	for colour in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(colour, INK)
	button.add_theme_color_override("font_disabled_color", Color(INK, 0.55))


static func _box(fill: Color, border: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.set_border_width_all(2)
	box.border_color = border
	box.set_content_margin_all(8)
	return box
