class_name CoinIcon
extends Control
## A coin drawn as a filled circle.

var _radius: float
var _color: Color


func setup(config: GameConfig) -> void:
	_radius = config.coin_radius
	_color = config.coin_color
	custom_minimum_size = Vector2.ONE * _radius * 2.0
	queue_redraw()


func _draw() -> void:
	draw_circle(size / 2.0, _radius, _color, true, -1.0, true)
