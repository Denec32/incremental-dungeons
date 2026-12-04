class_name Goblin
extends Node2D
## A stationary goblin drawn as a square centred on its position.

signal died(gold_reward: int)

var hp: int
## The arena tile this goblin occupies.
var tile: Vector2i
var _gold_reward: int
var _size: float
var _color: Color
var _cursor_inside := false


func setup(config: GameConfig) -> void:
	hp = config.goblin_max_hp
	_gold_reward = config.goblin_gold_reward
	_size = config.goblin_size
	_color = config.goblin_color


## Bounds in the parent's coordinate space.
func get_rect() -> Rect2:
	return Rect2(position - Vector2.ONE * _size / 2.0, Vector2.ONE * _size)


## Records where the cursor already is, so a goblin spawning under it is not hit
## until the cursor leaves and comes back.
func init_cursor(point: Vector2) -> void:
	_cursor_inside = get_rect().has_point(point)


## Applies damage once per pass of the cursor, which moved from `from` to `to`.
## Testing the whole segment means fast swipes cannot skip over the goblin.
func sweep_cursor(from: Vector2, to: Vector2, damage: int) -> void:
	var rect := get_rect()
	var inside := rect.has_point(to)
	if not _cursor_inside and (inside or _segment_crosses(rect, from, to)):
		take_damage(damage)
	_cursor_inside = inside


func take_damage(amount: int) -> void:
	if hp <= 0:
		return
	hp -= amount
	if hp <= 0:
		died.emit(_gold_reward)
		queue_free()


func _draw() -> void:
	draw_rect(Rect2(-Vector2.ONE * _size / 2.0, Vector2.ONE * _size), _color)


static func _segment_crosses(rect: Rect2, from: Vector2, to: Vector2) -> bool:
	var box := AABB(
		Vector3(rect.position.x, rect.position.y, -1.0),
		Vector3(rect.size.x, rect.size.y, 2.0))
	return box.intersects_segment(Vector3(from.x, from.y, 0.0), Vector3(to.x, to.y, 0.0)) != null
