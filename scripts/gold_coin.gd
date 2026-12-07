class_name GoldCoin
extends Node2D
## A coin from a kill. It fades in beside the dying enemy while rising, then flies straight
## to the gold counter. It lives on a screen-space layer, but follows the map while rising.

signal arrived

var _radius: float
var _color: Color
var _fade: float
var _rise_height: float
var _rise_duration: float
var _fly_duration: float
var _map: Node2D
var _world_start: Vector2
var _target: Callable
var _time := 0.0
var _fly_from := Vector2.ZERO


## `map` and `world_start` place the coin on the map. `target` returns the point on the
## screen to fly to, which may move.
func setup(config: GameConfig, map: Node2D, world_start: Vector2, target: Callable) -> void:
	_radius = config.coin_drop_radius
	_color = config.coin_color
	_fade = config.coin_fade_duration
	_rise_height = config.coin_rise_height
	_rise_duration = config.coin_rise_duration
	_fly_duration = config.coin_fly_duration
	_map = map
	_world_start = world_start
	_target = target
	modulate.a = 0.0
	position = _rising_position(0.0)
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	if _time < _rise_duration:
		var progress := _time / _rise_duration
		modulate.a = clampf(_time / _fade, 0.0, 1.0)
		position = _rising_position(progress)
		return
	modulate.a = 1.0
	if _fly_from == Vector2.ZERO:
		_fly_from = _rising_position(1.0)
	var flown := (_time - _rise_duration) / _fly_duration
	if flown >= 1.0:
		position = _target.call()
		set_process(false)
		arrived.emit()
		queue_free()
		return
	position = _fly_from.lerp(_target.call(), flown)


func _rising_position(progress: float) -> Vector2:
	return _map.get_global_transform_with_canvas() * (
			_world_start + Vector2(0.0, -_rise_height * progress))


func _draw() -> void:
	draw_circle(Vector2.ZERO, _radius, _color, true, -1.0, true)


func radius() -> float:
	return _radius
