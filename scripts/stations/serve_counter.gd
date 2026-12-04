@tool
class_name ServeCounter
extends Station
## Meja Saji (the pass under the boss window): put a plate with food here to serve it.
## OrderManager judges the plate against the tickets (boss version, base recipe, or wrong).

## Floating text only for mistakes; a good serve shows just a burst in its color (the needle tells the rest).
const WRONG_TEXT: String = "Salah!"
const RESULT_COLORS: Dictionary = {
	Order.Result.BOSS: Color(1.0, 0.7, 0.25),
	Order.Result.BASE: Color(0.55, 1.0, 0.45),
	Order.Result.WRONG: Color(1.0, 0.4, 0.35),
	Order.Result.DRINK: Color(0.45, 0.8, 1.0),
}
const EXPIRED_TEXT: String = "Pelanggan pergi! Rating anjlok!"
const FEEDBACK_RISE: float = 60.0
const FEEDBACK_TIME: float = 0.9


func _ready() -> void:
	super()
	if not Engine.is_editor_hint():
		OrderManager.order_expired.connect(_on_order_expired)


## A plate with food, or a drink carried by hand (drinks never go on a plate).
func can_interact(player: Player) -> bool:
	if player.held_item is Item:
		return (player.held_item as Item).data.is_drink
	return player.held_item is Plate and not (player.held_item as Plate).is_empty()


func interact(player: Player) -> void:
	var served: Holdable = player.release_item()
	var items: Array[Item] = []
	if served is Plate:
		items = (served as Plate).items
	else:
		items.append(served as Item)
	var result: Order.Result = OrderManager.serve(items)
	print("Disajikan (%s): %s" % [Order.Result.keys()[result], ", ".join(items.map(_describe))])
	served.queue_free()
	if result == Order.Result.WRONG:
		_show_feedback(WRONG_TEXT, RESULT_COLORS[result])
		Juice.shake(self)
	else:
		Juice.burst(self, global_position + Vector2(0.0, -_drawn_size.y / 2.0), RESULT_COLORS[result], 24)


func _on_order_expired(_order: Order) -> void:
	_show_feedback(EXPIRED_TEXT, RESULT_COLORS[Order.Result.WRONG])
	Juice.shake(self)


func _describe(food: Item) -> String:
	return "%s %s/%s/%s" % [food.data.id, Item.State.keys()[food.state],
		Item.Doneness.keys()[food.doneness], Item.PrepQuality.keys()[food.prep_quality]]


## Short text that floats up and fades out above the counter.
func _show_feedback(message: String, color: Color) -> void:
	var text: Label = Label.new()
	text.text = message
	text.z_index = 10
	text.add_theme_font_size_override(&"font_size", 30)
	text.add_theme_constant_override(&"outline_size", 6)
	text.add_theme_color_override(&"font_outline_color", Color.BLACK)
	text.add_theme_color_override(&"font_color", color)
	add_child(text)
	text.position = Vector2(-text.get_combined_minimum_size().x / 2.0, -_drawn_size.y / 2.0 - 40.0)
	var tween: Tween = text.create_tween().set_parallel()
	tween.tween_property(text, "position:y", text.position.y - FEEDBACK_RISE, FEEDBACK_TIME)
	tween.tween_property(text, "modulate:a", 0.0, FEEDBACK_TIME)
	tween.chain().tween_callback(text.queue_free)
