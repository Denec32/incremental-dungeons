class_name Enemy
extends Node2D
## A stationary enemy centred on its position. Subclasses set the fields below in `setup`
## and add `_sprite`, an AnimatedSprite2D with a "death" animation that plays once.

signal died(gold_reward: int)

## Seconds the sprite stays on one side while shaking.
const SHAKE_STEP := 0.04

## Hit points below this count as zero, so float rounding cannot leave an enemy a sliver alive.
const DEAD_BELOW := 0.0001

var hp: float
## The arena tile this enemy occupies.
var tile: Vector2i
var _gold_reward: int
var _hitbox: Vector2
var _sword_hitbox: Vector2
var _cursor_inside := false
var _sprite: AnimatedSprite2D
var _hit_duration: float
var _hit_color: Color
var _hit_shake: float
var _hit_tween: Tween


## Bounds of the hitbox in the parent's coordinate space.
func get_rect() -> Rect2:
	return Rect2(position - _hitbox / 2.0, _hitbox)


## Records where the cursor already is, so an enemy spawning under the sword is not hit
## until the sword leaves and comes back.
func init_cursor(point: Vector2) -> void:
	_cursor_inside = _reach().has_point(point)


## Applies damage once per pass of the sword, as the cursor moved from `from` to `to`.
## Testing the whole segment means fast swipes cannot skip over the enemy.
func sweep_cursor(from: Vector2, to: Vector2, damage: float) -> void:
	var rect := _reach()
	var inside := rect.has_point(to)
	if not _cursor_inside and (inside or _segment_crosses(rect, from, to)):
		take_damage(damage)
	_cursor_inside = inside


## Where the cursor can be for the sword to overlap the hitbox.
func _reach() -> Rect2:
	return get_rect().grow_individual(
			_sword_hitbox.x / 2.0, _sword_hitbox.y / 2.0,
			_sword_hitbox.x / 2.0, _sword_hitbox.y / 2.0)


func take_damage(amount: float) -> void:
	if hp < DEAD_BELOW:
		return
	hp -= amount
	if amount > 0:
		_show_hit()
	if hp < DEAD_BELOW:
		died.emit(_gold_reward)
		# It stays, and keeps its tile, until the animation is over.
		_sprite.animation_finished.connect(queue_free)
		_sprite.play(&"death")


## Turns the sprite red and shakes it. The hitbox does not move.
func _show_hit() -> void:
	_end_hit()
	_sprite.modulate = _hit_color
	_sprite.position.x = _hit_shake
	_hit_tween = create_tween()
	var side := 1.0
	for i in range(1, ceili(_hit_duration / SHAKE_STEP)):
		side = -side
		_hit_tween.tween_callback(_sprite.set_position.bind(Vector2(side * _hit_shake, 0))).set_delay(
				SHAKE_STEP)
	_hit_tween.tween_callback(_end_hit).set_delay(SHAKE_STEP)


func _end_hit() -> void:
	if _hit_tween:
		_hit_tween.kill()
	_sprite.modulate = Color.WHITE
	_sprite.position = Vector2.ZERO


static func _segment_crosses(rect: Rect2, from: Vector2, to: Vector2) -> bool:
	var box := AABB(
		Vector3(rect.position.x, rect.position.y, -1.0),
		Vector3(rect.size.x, rect.size.y, 2.0))
	return box.intersects_segment(Vector3(from.x, from.y, 0.0), Vector3(to.x, to.y, 0.0)) != null
