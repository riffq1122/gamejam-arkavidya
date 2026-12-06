class_name OrderBoardPopup
extends Control
## Pop-up opened when the player interacts with the OrderBoard on the wall.
## Shows every active order along with the exact ingredients needed for both the base recipe
## ("Back to Basics") and any boss request, plus any drink. Pauses the game while open.

const ICON_SIZE: Vector2 = Vector2(64, 64)
const TEXT_COLOR: Color = Color(0.25, 0.18, 0.1)
const MUTED_COLOR: Color = Color(0.45, 0.38, 0.3)
const DONE_COLOR: Color = Color(0.2, 0.52, 0.22)

var _player: Player = null

@onready var overlay: Control = %Overlay
@onready var left_list: VBoxContainer = %LeftList
@onready var right_list: VBoxContainer = %RightList
@onready var close_button: BaseButton = %CloseButton


func _ready() -> void:
	overlay.visible = false
	close_button.pressed.connect(close)


func _unhandled_input(event: InputEvent) -> void:
	if not overlay.visible:
		return
	if event.is_action_pressed(&"interact") or event.is_action_pressed(&"pause"):
		close()
		get_viewport().set_input_as_handled()


func open(player: Player) -> void:
	if overlay.visible or get_tree().paused:
		return
	_player = player
	if _player != null:
		_player.input_locked = true
	_rebuild()
	overlay.visible = true
	get_tree().paused = true


func close() -> void:
	if not overlay.visible:
		return
	overlay.visible = false
	get_tree().paused = false
	if _player != null:
		_player.input_locked = false
		_player = null


func _rebuild() -> void:
	for list: VBoxContainer in [left_list, right_list]:
		for child: Node in list.get_children():
			child.queue_free()

	if OrderManager.orders.is_empty():
		left_list.add_child(_wrapped_label("Belum ada pesanan aktif saat ini.", 24, MUTED_COLOR))
		return

	# First half on the left page, the rest on the right.
	var left_count: int = ceili(OrderManager.orders.size() / 2.0)
	for i: int in OrderManager.orders.size():
		(left_list if i < left_count else right_list).add_child(_build_order_card(i + 1, OrderManager.orders[i]))


func _build_order_card(number: int, order: Order) -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(1.0, 0.98, 0.92, 1.0)
	style.border_color = Color(0.76, 0.64, 0.48, 1.0)
	style.set_border_width_all(3)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(16)
	card.add_theme_stylebox_override(&"panel", style)

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.add_theme_constant_override(&"separation", 18)
	card.add_child(hbox)

	var icon: TextureRect = TextureRect.new()
	icon.texture = order.dish.icon
	icon.custom_minimum_size = ICON_SIZE
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hbox.add_child(icon)

	var body: VBoxContainer = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override(&"separation", 6)
	hbox.add_child(body)

	# Header line: ticket number, dish name, customer badge, remaining seconds.
	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override(&"separation", 12)
	body.add_child(header)

	var title_text: String = "#%d  %s" % [number, order.dish.display_name]
	header.add_child(_label(title_text, 26, TEXT_COLOR))

	if not order.customer.hide_badge:
		var badge: Label = _label("[%s]" % order.customer.display_name, 18, order.customer.badge_color)
		badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		header.add_child(badge)

	# A book page is narrower than the old panel, so the time left gets its own line.
	var secs: int = ceili(maxf(order.time_left, 0.0))
	body.add_child(_label("Sisa waktu: %d dtk" % secs, 18, MUTED_COLOR))

	# Food ingredients section.
	if order.food_served:
		body.add_child(_label("Makanan: Sudah disajikan", 19, DONE_COLOR))
	else:
		var base_line: String = "Bahan (Resep): " + RecipeBook._recipe_text(order.dish)
		body.add_child(_wrapped_label(base_line, 19, TEXT_COLOR))

		if order.modifier != null:
			var mod_color: Color = ModifierData.WEIRDNESS_COLORS[order.modifier.weirdness]
			var boss_line: String = "Permintaan Bos (%s): %s" % [
				order.modifier.describe(),
				_boss_recipe_text(order.dish, order.modifier),
			]
			body.add_child(_wrapped_label(boss_line, 19, mod_color))

	# Drink section (if ordered together with food).
	if order.drink != null:
		if order.drink_served:
			body.add_child(_label("Minuman (%s): Sudah disajikan" % order.drink.display_name, 18, DONE_COLOR))
		else:
			body.add_child(_label("Minuman: %s (%s)" % [order.drink.display_name, RecipeBook.DRINK_STEP], 18, TEXT_COLOR))

	return card


## Formats the full ingredient list when the boss modifier is applied to the dish.
func _boss_recipe_text(dish: DishData, modifier: ModifierData) -> String:
	var parts: PackedStringArray = []
	var replaced: bool = false
	for line: RecipeIngredient in dish.base_recipe:
		var ing: IngredientData = line.ingredient
		var state: Item.State = line.state
		var extra: String = ""
		if modifier.type == ModifierData.Type.SUBSTITUTE and not replaced and ing.id == modifier.from_ingredient.id:
			ing = modifier.to_ingredient
			replaced = true
		elif modifier.type == ModifierData.Type.DONENESS and ing.id == modifier.from_ingredient.id:
			var word: String = ModifierData.DONENESS_WORDS.get(modifier.required_doneness, "")
			if word != "":
				extra = " - " + word
		var how: String = Item.STATE_NAMES.get(state, "")
		var suffix: String = " (%s%s)" % [how, extra] if how != "" else (" (%s)" % extra.trim_prefix(" - ") if extra != "" else "")
		parts.append(ing.display_name + suffix)
	if modifier.type == ModifierData.Type.ADD:
		var how: String = Item.STATE_NAMES.get(modifier.add_state, "")
		parts.append(modifier.to_ingredient.display_name + (" (%s)" % how if how != "" else ""))
	return ", ".join(parts)


func _label(content: String, font_size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = content
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_color", color)
	return label


func _wrapped_label(content: String, font_size: int, color: Color) -> Label:
	var label: Label = _label(content, font_size, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label
