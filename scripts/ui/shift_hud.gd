extends Control
## Top HUD (Panduan.md 7.3): one tug-of-war bar in 5 segments: BAHAYA | condong Pelanggan | SEIMBANG |
## condong Bos | BAHAYA. The needle starts in the middle; serving the boss's version pulls it right (Bos),
## serving the base recipe pulls it left (Pelanggan), a customer who leaves pulls it hard right.
## Ending outside BAHAYA passes the shift (inside SEIMBANG = "Sempurna!"); touching either end fails it.
## Under the bar: what leaning does right now, and the shift timer. Drawn in code (placeholder art).

## Bar area inside this Control.
const BAR_RECT: Rect2 = Rect2(140, 14, 800, 30)
const BG_COLOR: Color = Color(0.12, 0.11, 0.14)
const BORDER_COLOR: Color = Color(0.85, 0.85, 0.9)
const BOSS_COLOR: Color = Color(0.55, 0.4, 0.85)
const RATING_COLOR: Color = Color(0.95, 0.75, 0.2)
const BALANCED_COLOR: Color = Color(0.3, 0.85, 0.4, 0.75)
const DANGER_COLOR: Color = Color(0.85, 0.2, 0.2, 0.45)
const NEEDLE_BALANCED_COLOR: Color = Color(0.35, 0.95, 0.45)
const NEEDLE_LEAN_COLOR: Color = Color(1.0, 0.9, 0.4)
const NEEDLE_DANGER_COLOR: Color = Color(1.0, 0.3, 0.3)
## Hint under the bar while the needle leans (see Balance.LEAN_*).
const LEAN_TEXT: Dictionary = {
	-1: "Bos kesal: permintaan aneh makin sering",
	1: "Restoran mulai sepi: pelanggan jarang datang",
}
## In the last seconds of the shift the timer turns red and a banner warns once.
const LAST_SECONDS: float = 30.0
const TIMER_WARNING_COLOR: Color = Color(1.0, 0.35, 0.3)
## Seconds for the needle to slide to its new value.
const TWEEN_TIME: float = 0.4

## Needle as drawn; it slides toward GameState.balance.
var shown_balance: float = 0.0:
	set(value):
		shown_balance = value
		queue_redraw()

var _last_seconds_warned: bool = false

@onready var timer_label: Label = $TimerLabel
@onready var day_label: Label = $DayLabel
@onready var lean_label: Label = $LeanLabel


func _ready() -> void:
	GameState.balance_changed.connect(_on_balance_changed)
	shown_balance = GameState.balance
	day_label.text = GameState.current_day().display_name


func _process(_delta: float) -> void:
	var lean: int = GameState.lean() if GameState.shift_running else 0
	lean_label.text = LEAN_TEXT.get(lean, "")
	lean_label.modulate = BOSS_COLOR.lightened(0.3) if lean > 0 else RATING_COLOR
	var seconds: int = ceili(GameState.time_left)
	timer_label.text = "%d:%02d" % [floori(seconds / 60.0), seconds % 60]
	var last_seconds: bool = GameState.shift_running and GameState.time_left <= LAST_SECONDS
	timer_label.modulate = TIMER_WARNING_COLOR if last_seconds else Color.WHITE
	if last_seconds and not _last_seconds_warned:
		_last_seconds_warned = true
		Juice.banner(self, "%d detik lagi!" % LAST_SECONDS, TIMER_WARNING_COLOR)
		AudioManager.play_sfx(&"shift_last_seconds")


func _on_balance_changed(value: float) -> void:
	create_tween().tween_property(self, "shown_balance", value, TWEEN_TIME)


func _draw() -> void:
	var top: float = BAR_RECT.position.y
	var height: float = BAR_RECT.size.y
	var half: float = BAR_RECT.size.x / 2.0
	var center: float = BAR_RECT.position.x + half
	draw_rect(BAR_RECT, BG_COLOR)
	# 5 segments: BAHAYA | condong Pelanggan | SEIMBANG | condong Bos | BAHAYA.
	var zone: float = half * GameState.current_day().safe_zone / Balance.NEEDLE_LIMIT
	var balanced: float = half * Balance.BALANCED_ZONE / Balance.NEEDLE_LIMIT
	draw_rect(Rect2(BAR_RECT.position.x, top, half - zone, height), DANGER_COLOR)
	draw_rect(Rect2(center - zone, top, zone - balanced, height), Color(RATING_COLOR, 0.3))
	draw_rect(Rect2(center - balanced, top, balanced * 2.0, height), BALANCED_COLOR)
	draw_rect(Rect2(center + balanced, top, zone - balanced, height), Color(BOSS_COLOR, 0.3))
	draw_rect(Rect2(center + zone, top, half - zone, height), DANGER_COLOR)
	for edge: float in [-zone, -balanced, balanced, zone]:
		draw_line(Vector2(center + edge, top), Vector2(center + edge, top + height), BORDER_COLOR, 1.0)
	draw_rect(BAR_RECT, BORDER_COLOR, false, 2.0)
	# Needle: a line through the bar with a triangle on top; green in SEIMBANG, yellow leaning, red in BAHAYA.
	var x: float = center + half * shown_balance / Balance.NEEDLE_LIMIT
	var offset: float = absf(x - center)
	var color: Color = NEEDLE_LEAN_COLOR
	if offset <= balanced:
		color = NEEDLE_BALANCED_COLOR
	elif offset > zone:
		color = NEEDLE_DANGER_COLOR
	draw_line(Vector2(x, top - 4.0), Vector2(x, top + height + 4.0), Color.BLACK, 7.0)
	draw_line(Vector2(x, top - 4.0), Vector2(x, top + height + 4.0), color, 4.0)
	draw_colored_polygon(PackedVector2Array([Vector2(x - 9.0, top - 12.0), Vector2(x + 9.0, top - 12.0),
			Vector2(x, top - 2.0)]), color)
