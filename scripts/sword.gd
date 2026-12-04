class_name Sword
extends Sprite2D
## The sword that stands in for the mouse cursor. It lives on the map, so it grows and
## shrinks with the camera like everything else there.

const IMAGE := preload("res://assets/cursor/sword_upright.png")


func setup(config: GameConfig) -> void:
	texture = IMAGE
	hide()
	texture_filter = TEXTURE_FILTER_NEAREST
	# The same pixel size as the tiles, whose images are as wide as this one.
	scale = Vector2.ONE * config.tile_size / IMAGE.get_width()
	face(false)


## Mirrors the sword for moving right. As drawn, its bright edge leads when moving left.
func face(right: bool) -> void:
	flip_h = right
	# The drawing is half an art pixel left of the middle of its image, or right when mirrored.
	offset = Vector2(-0.5 if right else 0.5, 0)


## Moves the sword to `point`, in the parent's coordinate space, and shows it.
func hold_at(point: Vector2) -> void:
	position = point
	show()
