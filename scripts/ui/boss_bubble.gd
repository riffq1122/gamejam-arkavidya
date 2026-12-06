class_name BossBubble
extends PanelContainer
## Dialogue box at the bottom of the screen (Panduan.md 7.1). When a ticket arrives, a special customer
## (portrait + name from CustomerData) says one of their lines first, then the boss says his request if
## the ticket has one. A line shows for Balance.BOSS_LINE_TIME seconds (CUSTOMER_LINE_TIME for a customer);
## queued lines follow, then the box fades out. The box slides up when it appears and each new face pops in.
## The hint line under it explains what the speaker wants.

const FADE_TIME: float = 0.25
const BOSS_NAME: String = "Bos"
## The box slides up from this far below and overshoots a little, so it catches the eye mid-cooking.
const SLIDE_DISTANCE: float = 120.0
const SLIDE_TIME: float = 0.45
## Every new speaker's face pops in from this scale.
const POP_FROM: float = 0.4
const POP_TIME: float = 0.35

var _time_left: float = 0.0
var _fade: Tween = null
var _slide: Tween = null
## Resting offsets from the scene; the slide animates away from and back to them.
var _rest_top: float
var _rest_bottom: float
## Lines waiting their turn: [line: String, customer: CustomerData or null for the boss, order: Order].
## A waiting line is dropped if its ticket left the board meanwhile (served or expired).
var _queue: Array[Array] = []
var _boss_face: Texture2D
var _boss_hint: String

@onready var text: Label = $Row/Text/Line
@onready var hint: Label = $Row/Text/Hint
@onready var face: TextureRect = $Row/Portrait/Face
@onready var name_tag: Label = $Row/Portrait/NameTag


func _ready() -> void:
	visible = false
	_rest_top = offset_top
	_rest_bottom = offset_bottom
	_boss_face = face.texture
	_boss_hint = hint.text
	OrderManager.order_added.connect(_on_order_added)


func _process(delta: float) -> void:
	if not visible or _time_left <= 0.0:
		return
	_time_left -= delta
	if _time_left > 0.0:
		return
	while not _queue.is_empty() and not OrderManager.orders.has(_queue[0][2]):
		_queue.pop_front()
	if _queue.is_empty():
		_fade_to(0.0).tween_callback(hide)
	else:
		var next: Array = _queue.pop_front()
		say(next[0], next[1])


## Shows a line right away. customer = null means the boss is speaking.
func say(line: String, customer: CustomerData = null) -> void:
	text.text = line
	face.texture = customer.icon if customer != null else _boss_face
	name_tag.text = customer.display_name if customer != null else BOSS_NAME
	if customer == null:
		hint.text = _boss_hint
	else:
		hint.text = customer.bubble_hint if customer.bubble_hint != "" else customer.description
	if not visible:
		modulate.a = 0.0
		visible = true
		_slide_in()
	_fade_to(1.0)
	_pop_face()
	_time_left = Balance.CUSTOMER_LINE_TIME if customer != null else Balance.BOSS_LINE_TIME


func _slide_in() -> void:
	if _slide != null:
		_slide.kill()
	offset_top = _rest_top + SLIDE_DISTANCE
	offset_bottom = _rest_bottom + SLIDE_DISTANCE
	_slide = create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_slide.tween_property(self, "offset_top", _rest_top, SLIDE_TIME)
	_slide.tween_property(self, "offset_bottom", _rest_bottom, SLIDE_TIME)


## Face is a plain child of Portrait (not of the Row container), so a container sort cannot reset its scale.
func _pop_face() -> void:
	face.pivot_offset = face.size / 2.0
	face.scale = Vector2.ONE * POP_FROM
	create_tween().tween_property(face, "scale", Vector2.ONE, POP_TIME) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Shows the line now if the box is free, otherwise after the lines already waiting.
func _say_next(order: Order, line: String, customer: CustomerData = null) -> void:
	if visible and _time_left > 0.0:
		_queue.append([line, customer, order])
	else:
		say(line, customer)


func _fade_to(alpha: float) -> Tween:
	if _fade != null:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(self, "modulate:a", alpha, FADE_TIME)
	return _fade


func _on_order_added(order: Order) -> void:
	var customer: CustomerData = order.customer
	if not customer.hide_badge and not customer.lines.is_empty():
		_say_next(order, customer.lines[randi() % customer.lines.size()], customer)
	if order.modifier != null:
		_say_next(order, order.modifier.boss_line)
