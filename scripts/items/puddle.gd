class_name Puddle
extends Node2D
## Spilled drink or soup on the floor (Panduan.md 7.7). The player slides while standing on it
## (Player reads the "puddles" group); it fades out and disappears by itself. Placeholder: drawn in code.

## Ellipse half-size in pixels.
const RADIUS: Vector2 = Vector2(48.0, 22.0)
## The last seconds of its life it fades out.
const FADE_TIME: float = 2.0
const DRINK_COLOR: Color = Color(0.8, 0.6, 0.35)

var color: Color = DRINK_COLOR
var _time_left: float = Balance.PUDDLE_LIFETIME


## Adds a puddle under the floor item at index below_index of parent, centred on global point at.
static func spill(parent: Node, at: Vector2, tint: Color, below_index: int) -> Puddle:
	var puddle: Puddle = Puddle.new()
	puddle.color = tint
	parent.add_child(puddle)
	parent.move_child(puddle, below_index)
	puddle.global_position = at
	return puddle


func _ready() -> void:
	add_to_group(&"puddles")


func _process(delta: float) -> void:
	_time_left -= delta
	modulate.a = clampf(_time_left / FADE_TIME, 0.0, 1.0)
	if _time_left <= 0.0:
		queue_free()


## True if a global point (the player's feet) is on this puddle.
func contains(point: Vector2) -> bool:
	var local: Vector2 = (point - global_position) / RADIUS
	return local.length_squared() <= 1.0


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, RADIUS / RADIUS.x)
	draw_circle(Vector2.ZERO, RADIUS.x, Color(color, 0.75))
	draw_circle(Vector2(RADIUS.x * 0.25, -RADIUS.x * 0.25), RADIUS.x * 0.3, Color(1.0, 1.0, 1.0, 0.25))
