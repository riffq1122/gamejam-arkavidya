class_name RecipeBook
extends Control
## Recipe book: the base recipe of every dish and drink, built from OrderManager's data (a new .tres
## shows up by itself), plus what the special customers like. Opened with the HUD button or R,
## closed with R / Esc / Tutup. The game is paused while it is open.

const ICON_SIZE: Vector2 = Vector2(72, 72)
const TEXT_COLOR: Color = Color(0.25, 0.18, 0.1)
const DRINK_STEP: String = "Tuang di stasiun Minuman"
const POT_STEP: String = "Semua bahan masuk panci Rebus (yang mentah direbus, yang potong dimasukkan setelah dipotong), lalu ambil supnya dengan piring kosong."

@onready var open_button: Button = %OpenButton
@onready var overlay: Control = %Overlay
@onready var grid: GridContainer = %Grid
@onready var customers_label: Label = %Customers
@onready var close_button: Button = %CloseButton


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
	for dish: DishData in dishes:
		grid.add_child(entry(dish))
	var lines: PackedStringArray = []
	for customer: CustomerData in OrderManager.customers:
		if not customer.hide_badge and customer.description != "":
			lines.append("%s: %s" % [customer.display_name, customer.description])
	customers_label.text = "\n".join(lines)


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


static func _label(content: String, font_size: int) -> Label:
	var label: Label = Label.new()
	label.text = content
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_color", TEXT_COLOR)
	return label


## e.g. "Ayam (Rebus), Wortel (Rebus), Kentang (Rebus), Kol (Potong)".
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
