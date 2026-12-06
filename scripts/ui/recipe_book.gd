class_name RecipeBook
extends Control
## Recipe book: the base recipe of every dish and drink, built from OrderManager's data (a new .tres
## shows up by itself), plus what the special customers like. Opened with the HUD button or R,
## closed with R / Esc / Tutup. The game is paused while it is open.

const ICON_SIZE: Vector2 = Vector2(72, 72)
const CUSTOMER_ICON_SIZE: Vector2 = Vector2(56, 56)
const TEXT_COLOR: Color = Color(0.25, 0.18, 0.1)
const DRINK_STEP: String = "Tuang di stasiun Minuman"
const POT_STEP: String = "Masukkan semua bahan ke panci Rebus, lalu ambil supnya dengan piring kosong."

@onready var open_button: Button = %OpenButton
@onready var overlay: Control = %Overlay
@onready var left_page: VBoxContainer = %LeftPage
@onready var right_page: VBoxContainer = %RightPage
@onready var close_button: BaseButton = %CloseButton


func _ready() -> void:
	overlay.visible = false
	open_button.pressed.connect(open)
	close_button.pressed.connect(close)
	_build()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"recipe_book"):
		if overlay.visible:
			close()
		else:
			open()
		get_viewport().set_input_as_handled()
	elif overlay.visible and event.is_action_pressed(&"pause"):
		close()
		get_viewport().set_input_as_handled()


func open() -> void:
	# Already paused means something else (the shift summary) owns the screen.
	if overlay.visible or get_tree().paused:
		return
	overlay.visible = true
	get_tree().paused = true


func close() -> void:
	if not overlay.visible:
		return
	overlay.visible = false
	get_tree().paused = false


func _build() -> void:
	var dishes: Array[DishData] = OrderManager.dishes.duplicate()
	dishes.sort_custom(func(a: DishData, b: DishData) -> bool: return not a.is_drink() and b.is_drink())
	# First half on the left page, the rest on the right (like an open book).
	var left_count: int = ceili(dishes.size() / 2.0)
	for i: int in dishes.size():
		(left_page if i < left_count else right_page).add_child(entry(dishes[i]))
	var specials: Array[CustomerData] = []
	for customer: CustomerData in OrderManager.customers:
		if not customer.hide_badge:
			specials.append(customer)
	if specials.is_empty():
		return
	# A plain rect, not HSeparator: its line breaks into dashes under the page perspective shader.
	var rule: ColorRect = ColorRect.new()
	rule.custom_minimum_size.y = 2.0
	rule.color = Color(TEXT_COLOR, 0.35)
	# Under the dishes on the left page: it holds the smaller half of the dishes, so there is room.
	left_page.add_child(rule)
	left_page.add_child(_label("Pelanggan Spesial", 22))
	for customer: CustomerData in specials:
		left_page.add_child(_customer_entry(customer))


## One row: icon, name, and the ingredients with how to prepare each (also used by the new-recipes card).
static func entry(dish: DishData) -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 14)
	var icon: TextureRect = TextureRect.new()
	icon.texture = dish.icon
	icon.custom_minimum_size = ICON_SIZE
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(icon)
	var text: VBoxContainer = VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(text)
	text.add_child(_label(dish.display_name, 24))
	var recipe: Label = _label(_recipe_text(dish), 18)
	recipe.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	recipe.custom_minimum_size.x = 440.0
	text.add_child(recipe)
	return row


## One special customer: face, "Name (role)", who they are, and how they judge food as bullets.
static func _customer_entry(customer: CustomerData) -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)
	var face: TextureRect = TextureRect.new()
	face.texture = customer.icon
	face.custom_minimum_size = CUSTOMER_ICON_SIZE
	face.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(face)
	var text: VBoxContainer = VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override(&"separation", 2)
	row.add_child(text)
	var title: String = customer.display_name + (" (%s)" % customer.role if customer.role != "" else "")
	text.add_child(_label(title, 20))
	var lines: PackedStringArray = [customer.description] if customer.description != "" else []
	for note: String in customer.notes:
		lines.append("• " + note)
	var body: Label = _label("\n".join(lines), 16)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_child(body)
	return row


static func _label(content: String, font_size: int) -> Label:
	var label: Label = Label.new()
	label.text = content
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_color", TEXT_COLOR)
	return label


## e.g. "Ayam (Potong), Wortel (Potong), Kentang (Potong), Kol (Potong)".
static func _recipe_text(dish: DishData) -> String:
	var parts: PackedStringArray = []
	for line: RecipeIngredient in dish.base_recipe:
		if line.ingredient.is_drink:
			parts.append(DRINK_STEP)
			continue
		var how: String = Item.STATE_NAMES.get(line.state, "")
		parts.append(line.ingredient.display_name + (" (%s)" % how if how != "" else ""))
	if dish.cooked_in_pot:
		return ", ".join(parts) + "\n" + POT_STEP
	return ", ".join(parts)
