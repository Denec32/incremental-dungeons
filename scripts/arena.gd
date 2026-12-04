class_name Arena
extends Node2D
## The central square. Its origin is its centre, and goblins are its children.

var _size: float
var _color: Color


func setup(config: GameConfig) -> void:
	_size = config.arena_size
	_color = config.arena_color
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-Vector2.ONE * _size / 2.0, Vector2.ONE * _size), _color)
