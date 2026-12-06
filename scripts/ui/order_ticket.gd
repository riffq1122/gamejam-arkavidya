@tool
class_name OrderTicket
extends Panel
## One ticket on the order board: customer badge, dish (+ drink icon and name), boss request (coloured by weirdness)
## and a patience bar. On a food + drink ticket, the part already served disappears, so only what is left shows.
## When patience runs low the ticket blinks red, wobbles and plays a warning sound once.

const PATIENCE_FULL_COLOR: Color = Color(0.3, 0.75, 0.3)
const PATIENCE_EMPTY_COLOR: Color = Color(0.85, 0.2, 0.15)
## Hurry warning (patience below Balance.ORDER_HURRY_RATIO): red blink and a small wobble.
const HURRY_COLOR: Color = Color(1.0, 0.45, 0.4)
const HURRY_SPEED: float = 8.0
const HURRY_WOBBLE_DEGREES: float = 3.0
## Special customer (Pejabat, Food Vlogger): a frame in their badge_color pulses round the ticket while it is up.
const SPECIAL_PULSE_SPEED: float = 4.0
const SPECIAL_MIN_ALPHA: float = 0.35

## Colour of the marker at the top of the ticket.
@export var dot_color: Color = Color(0.85, 0.22, 0.2):
	set(value):
		dot_color = value
		if is_node_ready():
			dot.color = value

## The order shown, or null for an empty slot.
var order: Order = null
var _hurry: bool = false

@onready var dot: ColorRect = $Dot
@onready var icon: TextureRect = $Icon
@onready var name_label: Label = $NameLabel
@onready var boss_label: Label = $BossLabel
@onready var patience_bg: ColorRect = $PatienceBg
@onready var patience_fill: ColorRect = $PatienceFill
@onready var badge: ColorRect = $Badge
@onready var badge_text: Label = $Badge/BadgeText
@onready var customer_icon: TextureRect = $CustomerIcon
@onready var drink_icon: TextureRect = $DrinkIcon
@onready var drink_label: Label = $DrinkLabel
@onready var special_frame: ReferenceRect = $SpecialFrame


func _ready() -> void:
	dot.color = dot_color


func _process(_delta: float) -> void:
	if order == null:
		return
	if special_frame.visible:
		var pulse: float = (sin(Time.get_ticks_msec() / 1000.0 * SPECIAL_PULSE_SPEED) + 1.0) / 2.0
		special_frame.modulate.a = lerpf(SPECIAL_MIN_ALPHA, 1.0, pulse)
	var ratio: float = clampf(order.time_left / order.patience, 0.0, 1.0)
	patience_fill.size.x = patience_bg.size.x * ratio
	patience_fill.color = PATIENCE_EMPTY_COLOR.lerp(PATIENCE_FULL_COLOR, ratio)
	var hurry: bool = ratio < Balance.ORDER_HURRY_RATIO
	if hurry and not _hurry:
		AudioManager.play_sfx(&"order_hurry")
	_hurry = hurry
	if not hurry:
		_stop_hurry()
		return
	# Blink the paper red and wobble; rotation, not position, since the board's container owns the position.
	var wave: float = sin(Time.get_ticks_msec() / 1000.0 * HURRY_SPEED)
	self_modulate = Color.WHITE.lerp(HURRY_COLOR, (wave + 1.0) / 2.0)
	pivot_offset = size / 2.0
	rotation = deg_to_rad(HURRY_WOBBLE_DEGREES) * sin(Time.get_ticks_msec() / 1000.0 * HURRY_SPEED * 2.0)


func show_order(new_order: Order) -> void:
	order = new_order
	icon.texture = order.dish.icon
	icon.visible = not order.food_served
	name_label.text = "" if order.food_served else order.dish.display_name
	var modifier: ModifierData = order.modifier
	boss_label.text = "Bos: " + modifier.describe() if modifier != null and not order.food_served else ""
	if modifier != null:
		boss_label.add_theme_color_override(&"font_color", ModifierData.WEIRDNESS_COLORS[modifier.weirdness])
	patience_bg.visible = true
	patience_fill.visible = true
	_show_customer(order.customer)
	var drink_waiting: bool = order.drink != null and not order.drink_served
	drink_icon.visible = drink_waiting
	drink_icon.texture = order.drink.icon if order.drink != null else null
	drink_label.visible = drink_waiting
	drink_label.text = "" if order.drink == null else "+ " + order.drink.display_name


func clear() -> void:
	order = null
	_hurry = false
	_stop_hurry()
	icon.texture = null
	name_label.text = ""
	boss_label.text = ""
	patience_bg.visible = false
	patience_fill.visible = false
	badge.visible = false
	customer_icon.visible = false
	special_frame.visible = false
	drink_icon.visible = false
	drink_label.visible = false


## Customer icon if the data has one, otherwise a coloured badge with the name.
func _show_customer(customer: CustomerData) -> void:
	customer_icon.texture = customer.icon
	customer_icon.visible = not customer.hide_badge and customer.icon != null
	badge.visible = not customer.hide_badge and customer.icon == null
	badge.color = customer.badge_color
	badge_text.text = customer.display_name
	special_frame.visible = not customer.hide_badge
	special_frame.border_color = customer.badge_color


func _stop_hurry() -> void:
	self_modulate = Color.WHITE
	rotation = 0.0
