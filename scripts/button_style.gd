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


static func _box(fill: Color, border: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.set_border_width_all(2)
	box.border_color = border
	box.set_content_margin_all(8)
	return box
