@tool
class_name ArtSprite
extends Sprite2D
## Decoration sprite (wall, floor, door, racks...) that always uses the shared Art.SCALE,
## so changing the scale in one place resizes every piece of art.


func _ready() -> void:
	scale = Vector2.ONE * Art.SCALE
