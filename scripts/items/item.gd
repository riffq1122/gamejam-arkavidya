class_name Item
extends Holdable
## One ingredient in the world: lying on a station or held by the player.
## Recipes match on data.id + state.

enum State { RAW, CHOPPED, FRIED, BOILED, MASHED }
## How well a fried/boiled item is cooked. NONE = never cooked.
enum Doneness { NONE, UNDERCOOKED, COOKED, PERFECT, BURNT }
## How neatly it was chopped/mashed in the minigame. NONE = never prepped.
enum PrepQuality { NONE, PERFECT, MESSY }

const SCENE_PATH: String = "res://scenes/items/item.tscn"

## Icon size in source pixels (multiplied by Art.SCALE), whatever the icon file's size is.
const DISPLAY_SIZE: float = 18.0

const STATE_NAMES: Dictionary = {
	State.CHOPPED: "Potong",
	State.FRIED: "Goreng",
	State.BOILED: "Rebus",
	State.MASHED: "Tumbuk",
}

# Fallback tint for states with no art in IngredientData (fried_icon, boiled_icon, ...).
const STATE_TINTS: Dictionary = {
	State.CHOPPED: Color(0.85, 1.0, 0.85),
	State.FRIED: Color(1.0, 0.8, 0.55),
	State.BOILED: Color(0.8, 0.9, 1.0),
	State.MASHED: Color(1.0, 0.95, 0.75),
}

const DONENESS_SUFFIX: Dictionary = {
	Doneness.UNDERCOOKED: " (mentah)",
	Doneness.PERFECT: " ★",
	Doneness.BURNT: " (gosong)",
}
const BURNT_TINT: Color = Color(0.35, 0.25, 0.2)
## Drinks reuse doneness for how full the glass is: UNDERCOOKED = kurang, BURNT = tumpah.
const DRINK_SUFFIX: Dictionary = {
	Doneness.UNDERCOOKED: "Kurang",
	Doneness.COOKED: "Pas",
	Doneness.PERFECT: "Pas ★",
	Doneness.BURNT: "Tumpah",
}

var data: IngredientData
var state: State = State.RAW
var doneness: Doneness = Doneness.NONE
## Seconds already spent on a stove/pot, so a half-cooked item resumes where it left off.
var cook_progress: float = 0.0
var prep_quality: PrepQuality = PrepQuality.NONE

@onready var sprite: Sprite2D = $Sprite
@onready var state_label: Label = $StateLabel


## Creates a new item node for an ingredient. Add it to the tree yourself.
static func create(ingredient: IngredientData, start_state: State = State.RAW) -> Item:
	var item: Item = (load(SCENE_PATH) as PackedScene).instantiate()
	item.data = ingredient
	item.state = start_state
	return item


func _ready() -> void:
	_refresh()


func set_state(new_state: State) -> void:
	state = new_state
	_refresh()


func set_doneness(new_doneness: Doneness) -> void:
	if new_doneness == doneness:
		return
	doneness = new_doneness
	_refresh()


func set_prep_quality(new_quality: PrepQuality) -> void:
	prep_quality = new_quality
	_refresh()


## True if a station can turn this item into target (the ingredient allows it).
func can_become(target: State) -> bool:
	return target in data.allowed_states


func _refresh() -> void:
	if data == null or data.icon == null:
		push_error("Item has no IngredientData/icon set")
		return
	var state_art: Texture2D = _state_icon()
	var burnt: bool = doneness == Doneness.BURNT
	var tex: Texture2D = data.burnt_icon if burnt and data.burnt_icon != null else (state_art if state_art != null else data.icon)
	sprite.texture = tex
	var icon_size: Vector2 = tex.get_size()
	var fit: float = DISPLAY_SIZE * Art.SCALE / maxf(icon_size.x, icon_size.y)
	sprite.scale = Vector2(fit, fit)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	queue_redraw()
	if data.is_drink:
		sprite.modulate = Color.WHITE
		state_label.text = DRINK_SUFFIX.get(doneness, "")
		state_label.visible = doneness != Doneness.NONE
		return
	if burnt:
		sprite.modulate = Color.WHITE if data.burnt_icon != null else BURNT_TINT
	else:
		sprite.modulate = Color.WHITE if state_art != null else STATE_TINTS.get(state, Color.WHITE)
	state_label.text = STATE_NAMES.get(state, "") + DONENESS_SUFFIX.get(doneness, "")
	if prep_quality == PrepQuality.MESSY:
		state_label.text += " (berantakan)"
	state_label.visible = state != State.RAW


## The ingredient's own art for the current state, or null (then the raw icon is tinted).
func _state_icon() -> Texture2D:
	match state:
		State.CHOPPED:
			return data.chopped_icon
		State.FRIED:
			return data.fried_icon
		State.BOILED:
			return data.boiled_icon
		State.MASHED:
			return data.mashed_icon
	return null


func _draw() -> void:
	# Soft contact shadow beneath the item on counters and the floor.
	var rx: float = DISPLAY_SIZE * Art.SCALE * 0.42
	var ry: float = rx * 0.45
	var center: Vector2 = Vector2(2.0, rx * 0.65)
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in 16:
		var a: float = TAU * i / 16.0
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, Color(0.0, 0.0, 0.0, 0.22))
