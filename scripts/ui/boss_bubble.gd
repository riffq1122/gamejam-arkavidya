class_name BossBubble
extends PanelContainer
## Boss dialogue box at the bottom of the screen (Panduan.md 7.1): when a ticket with a boss request arrives,
## the boss's portrait and his request show for Balance.BOSS_LINE_TIME seconds, then the box fades out.
## The hint line under it reminds what following or ignoring him does to the needle.

const FADE_TIME: float = 0.25

var _time_left: float = 0.0
var _fade: Tween = null

@onready var text: Label = $Row/Text/Line


func _ready() -> void:
	visible = false
	OrderManager.order_added.connect(_on_order_added)


func _process(delta: float) -> void:
	if not visible or _time_left <= 0.0:
		return
	_time_left -= delta
	if _time_left <= 0.0:
		_fade_to(0.0).tween_callback(hide)


func say(line: String) -> void:
	text.text = line
	if not visible:
		modulate.a = 0.0
		visible = true
	_fade_to(1.0)
	_time_left = Balance.BOSS_LINE_TIME


func _fade_to(alpha: float) -> Tween:
	if _fade != null:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(self, "modulate:a", alpha, FADE_TIME)
	return _fade


func _on_order_added(order: Order) -> void:
	if order.modifier != null:
		say(order.modifier.boss_line)
