extends Control
## Top HUD (Panduan.md 7.3): one tug-of-war bar in 7 segments (colours of assets/ui/meter/meteran_utama.png):
## BAHAYA (merah) | hampir bahaya (oranye) | condong (kuning) | SEIMBANG (hijau) | condong | hampir bahaya | BAHAYA.
## Stars (customers) on the left, the boss's face on the right (happy / mild / angry with the needle).
## The needle starts in the middle; serving the boss's version pulls it right (Bos), serving the base recipe
## pulls it left (Pelanggan), a customer who leaves pulls it hard right. Ending outside BAHAYA passes the shift
## (inside SEIMBANG = "Sempurna!"); touching either end fails it. The segments are drawn in code because their
## widths follow the day's safe_zone; the PNG only gives the colours and the look.

## Bar area inside this Control.
const BAR_RECT: Rect2 = Rect2(140, 14, 800, 30)
const DANGER_COLOR: Color = Color("660000")
const WARNING_COLOR: Color = Color("d7a760")
const LEAN_COLOR: Color = Color("d7be60")
const BALANCED_COLOR: Color = Color("78d06a")
const OUTLINE_COLOR: Color = Color.BLACK
const CORNER_RADIUS: int = 8
## Lean hint colours (customers' side, boss's side).
const BOSS_COLOR: Color = Color(0.55, 0.4, 0.85)
const RATING_COLOR: Color = Color(0.95, 0.75, 0.2)
const NEEDLE_TEXTURE: Texture2D = preload("res://assets/ui/meter/slider_meteran.png")
## Needle line height in the PNG (the triangle hangs below it), so the line spans the bar.
const NEEDLE_LINE_PX: float = 34.0
## The boss's face by GameState.lean(): leaning Pelanggan = angry, SEIMBANG = mild, leaning Bos = happy.
const BOSS_FACES: Dictionary = {
	-1: preload("res://assets/ui/meter/boss_angry_face.png"),
	0: preload("res://assets/ui/meter/boss_mild_face.png"),
	1: preload("res://assets/ui/meter/boss_happy_face.png"),
}
## Hint under the bar while the needle leans (see Balance.LEAN_*).
const LEAN_TEXT: Dictionary = {
	-1: "Bos kesal: permintaan aneh makin sering",
	1: "Restoran mulai sepi: pelanggan jarang datang",
}
## In the last seconds of the shift the timer turns red and a banner warns once.
const LAST_SECONDS: float = 30.0
const TIMER_WARNING_COLOR: Color = Color(1.0, 0.35, 0.3)
## A strike not used yet (customers who left today light them up, see Balance.MAX_EXPIRED_PER_DAY).
const EMPTY_STRIKE: Color = Color(1, 1, 1, 0.25)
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
@onready var boss_face: TextureRect = $BossFace
## One icon per allowed walkout; the scene has Balance.MAX_EXPIRED_PER_DAY of them.
@onready var strikes: HBoxContainer = $Strikes


func _ready() -> void:
	GameState.balance_changed.connect(_on_balance_changed)
	GameState.day_started.connect(_on_day_started)
	shown_balance = GameState.balance
	day_label.text = GameState.current_day().display_name


## New day of the endless run: its name, a fresh "30 detik lagi" warning, and its narrower safe zone.
func _on_day_started() -> void:
	day_label.text = GameState.current_day().display_name
	_last_seconds_warned = false
	queue_redraw()


func _process(_delta: float) -> void:
	var lean: int = GameState.lean() if GameState.shift_running else 0
	boss_face.texture = BOSS_FACES[GameState.lean()]
	for i: int in strikes.get_child_count():
		(strikes.get_child(i) as CanvasItem).modulate = Color.WHITE if i < GameState.expired_today() else EMPTY_STRIKE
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
	var zone: float = half * GameState.current_day().safe_zone / Balance.NEEDLE_LIMIT
	var balanced: float = half * Balance.BALANCED_ZONE / Balance.NEEDLE_LIMIT
	# Oranye = the outer half of the leaning part: still passing, but close to BAHAYA.
	var warning: float = (balanced + zone) / 2.0
	var back: StyleBoxFlat = StyleBoxFlat.new()
	back.bg_color = DANGER_COLOR
	back.set_corner_radius_all(CORNER_RADIUS)
	draw_style_box(back, BAR_RECT)
	draw_rect(Rect2(center - zone, top, zone * 2.0, height), WARNING_COLOR)
	draw_rect(Rect2(center - warning, top, warning * 2.0, height), LEAN_COLOR)
	draw_rect(Rect2(center - balanced, top, balanced * 2.0, height), BALANCED_COLOR)
	var frame: StyleBoxFlat = StyleBoxFlat.new()
	frame.draw_center = false
	frame.border_color = OUTLINE_COLOR
	frame.set_border_width_all(3)
	frame.set_corner_radius_all(CORNER_RADIUS)
	draw_style_box(frame, BAR_RECT.grow(1.0))
	# Needle: the PNG's line spans the bar, its triangle points up at the bar from below.
	var x: float = center + half * shown_balance / Balance.NEEDLE_LIMIT
	var scale_factor: float = (height + 6.0) / NEEDLE_LINE_PX
	var size: Vector2 = NEEDLE_TEXTURE.get_size() * scale_factor
	draw_texture_rect(NEEDLE_TEXTURE, Rect2(Vector2(x - size.x / 2.0, top - 3.0), size), false)
