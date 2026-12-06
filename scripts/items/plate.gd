class_name Plate
extends Holdable
## A plate holding any number of food items (no drinks: those are served by hand). Carried and set down like an ingredient,
## then served at the Meja Saji. Drawn in code as a placeholder (no plate sprite yet).

## Plate radius in source pixels (multiplied by Art.SCALE).
const RADIUS: float = 13.0
const PLATE_COLOR: Color = Color(0.96, 0.96, 0.98)
const RIM_COLOR: Color = Color(0.6, 0.62, 0.68)
## Food is drawn smaller on the plate so several items fit.
const ITEM_SCALE: float = 0.6
## Distance of the food from the plate centre when there is more than one item, in source pixels.
const SPREAD: float = 6.0

## Size of the finished-dish icon relative to the plate diameter.
const DISH_ICON_FILL: float = 0.85

var items: Array[Item] = []
## The dish the food on the plate makes (null while it matches no recipe).
var dish: DishData = null

var _dish_icon: Sprite2D = Sprite2D.new()
var _dish_label: Label = Label.new()


func _init() -> void:
	_dish_icon.visible = false
	add_child(_dish_icon)
	_dish_label.visible = false
	_dish_label.z_index = 10
	_dish_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dish_label.add_theme_font_size_override(&"font_size", 16)
	_dish_label.add_theme_constant_override(&"outline_size", 5)
	_dish_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	add_child(_dish_label)


## Only food goes on a plate.
static func accepts(food: Holdable) -> bool:
	return food is Item and not (food as Item).data.is_drink


func add_item(item: Item) -> void:
	items.append(item)
	item.move_to(self, Vector2.ZERO)
	item.scale = Vector2.ONE * ITEM_SCALE
	# shortcut: per-item state labels would overlap on the plate, so they are hidden; tints still show the state.
	item.state_label.visible = false
	AudioManager.play_sfx(&"place")
	_layout()
	_update_dish()


## Throws the food away, keeping the plate.
func clear() -> void:
	for item: Item in items:
		item.queue_free()
	items.clear()
	_update_dish()


## When the food forms a whole recipe, the ingredients are hidden and the dish is shown instead.
## The items stay on the plate, so serving still judges the real ingredients.
func _update_dish() -> void:
	var food: Array[Item] = items
	dish = null
	# shortcut: checked only when food is added, so the "(bos)" tag stays if that ticket expires meanwhile.
	var boss_order: Order = OrderManager.find_boss_order(food) if not food.is_empty() else null
	if not food.is_empty():
		dish = boss_order.dish if boss_order != null else OrderManager.find_dish(food)
	for item: Item in food:
		item.visible = dish == null
	_dish_icon.visible = dish != null
	_dish_label.visible = dish != null
	if dish == null:
		return
	var boss_icon: Texture2D = boss_order.modifier.icon if boss_order != null else null
	_dish_icon.texture = boss_icon if boss_icon != null else dish.icon
	if _dish_icon.texture != null:
		var longest_side: float = maxf(_dish_icon.texture.get_width(), _dish_icon.texture.get_height())
		_dish_icon.scale = Vector2.ONE * (RADIUS * 2.0 * Art.SCALE * DISH_ICON_FILL / longest_side)
	_dish_label.text = dish.display_name + (" (bos)" if boss_order != null else "")
	_dish_label.size = _dish_label.get_combined_minimum_size()
	_dish_label.position = Vector2(-_dish_label.size.x / 2.0, RADIUS * Art.SCALE)


func is_empty() -> bool:
	return items.is_empty()


func _draw() -> void:
	var radius: float = RADIUS * Art.SCALE
	# Soft grounded drop shadow under the plate.
	draw_circle(Vector2(4.0, 7.0), radius * 1.04, Color(0.0, 0.0, 0.0, 0.22))
	draw_circle(Vector2.ZERO, radius, PLATE_COLOR)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, RIM_COLOR, 3.0)
	draw_arc(Vector2.ZERO, radius * 0.7, 0.0, TAU, 48, RIM_COLOR.lightened(0.4), 2.0)


## Spreads the food evenly around the plate centre.
func _layout() -> void:
	if items.size() == 1:
		items[0].position = Vector2.ZERO
		return
	for i: int in items.size():
		var angle: float = TAU * i / items.size() - PI / 2.0
		items[i].position = Vector2.from_angle(angle) * SPREAD * Art.SCALE
