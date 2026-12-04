class_name CookMeter
extends Node2D
## Small doneness bar drawn next to a stove/pot: [ Mentah | Matang | Gosong ] with a moving needle.
## Pure drawing: CookingStation feeds it the times every frame.

const SIZE: Vector2 = Vector2(96.0, 16.0)
const RAW_COLOR: Color = Color(0.55, 0.6, 0.7)
const DONE_COLOR: Color = Color(0.35, 0.75, 0.3)
const PERFECT_COLOR: Color = Color(0.6, 1.0, 0.45)
const BURNT_COLOR: Color = Color(0.45, 0.12, 0.1)
const BORDER_COLOR: Color = Color(0.1, 0.1, 0.1)
const WARNING_COLOR: Color = Color(1.0, 0.25, 0.15)
## The bar shows a bit past the burnt mark so the "Gosong" zone is visible.
const BURNT_ZONE_EXTRA: float = 0.3

var done_time: float = 3.0
var burnt_time: float = 7.0
var elapsed: float = 0.0
var warning: bool = false


func update_meter(new_elapsed: float, new_done_time: float, new_burnt_time: float, new_warning: bool) -> void:
	elapsed = new_elapsed
	done_time = new_done_time
	burnt_time = new_burnt_time
	warning = new_warning
	queue_redraw()


func _draw() -> void:
	var max_time: float = burnt_time * (1.0 + BURNT_ZONE_EXTRA)
	var left: float = -SIZE.x / 2.0
	var top: float = -SIZE.y / 2.0
	var done_x: float = left + SIZE.x * done_time / max_time
	var burnt_x: float = left + SIZE.x * burnt_time / max_time
	var middle_x: float = (done_x + burnt_x) / 2.0
	var perfect_half: float = (burnt_x - done_x) * Balance.COOK_PERFECT_WINDOW / 2.0

	# Zones.
	draw_rect(Rect2(left, top, done_x - left, SIZE.y), RAW_COLOR)
	draw_rect(Rect2(done_x, top, burnt_x - done_x, SIZE.y), DONE_COLOR)
	draw_rect(Rect2(middle_x - perfect_half, top, perfect_half * 2.0, SIZE.y), PERFECT_COLOR)
	draw_rect(Rect2(burnt_x, top, SIZE.x / 2.0 - burnt_x, SIZE.y), BURNT_COLOR)

	# Border blinks red while close to burning.
	var blink_on: bool = warning and int(Time.get_ticks_msec() / 150.0) % 2 == 0
	draw_rect(Rect2(left, top, SIZE.x, SIZE.y), WARNING_COLOR if blink_on else BORDER_COLOR, false, 3.0)

	# Needle.
	var needle_x: float = left + SIZE.x * minf(elapsed / max_time, 1.0)
	draw_line(Vector2(needle_x, top - 5.0), Vector2(needle_x, top + SIZE.y + 5.0), Color.WHITE, 4.0)
	draw_line(Vector2(needle_x, top - 5.0), Vector2(needle_x, top + SIZE.y + 5.0), BORDER_COLOR, 2.0)

	# "!" warning icon above the bar's right end.
	if blink_on:
		var icon_center: Vector2 = Vector2(SIZE.x / 2.0 - 6.0, top - 16.0)
		draw_circle(icon_center, 12.0, WARNING_COLOR)
		draw_string(ThemeDB.fallback_font, icon_center + Vector2(-12.0, 8.0), "!", HORIZONTAL_ALIGNMENT_CENTER, 24.0, 22, Color.WHITE)
