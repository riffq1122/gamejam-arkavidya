@tool
class_name CookingStation
extends Station
## Goreng (stove) or Rebus (pot): passive cooking with a doneness meter (Panduan.md 6.2.2).
## Put a RAW/CHOPPED ingredient in, it cooks by itself while the player does other things.
## Interact again to lift it out; its doneness depends on where the needle is at that moment.
## Goreng has a teflon fixed on the stove: melt mentega in it first, or the food burns much sooner.
## Rebus has a pot of water fixed on the stove; it bubbles while something boils. Soups (Soup, Ramen) are
## cooked whole in it: every ingredient goes in, the water turns into soup, and a plate takes it all (6.2.4).

const SMOKE_COLOR: Color = Color(0.3, 0.3, 0.3)
const PAN_COLOR: Color = Color(0.16, 0.16, 0.18)
const PAN_RIM_COLOR: Color = Color(0.35, 0.35, 0.38)
const BUTTER_COLOR: Color = Color(1.0, 0.88, 0.45)
const OIL_COLOR: Color = Color(1.0, 0.8, 0.3, 0.35)
const BUBBLE_COLOR: Color = Color(0.85, 0.95, 1.0, 0.9)
const STEAM_COLOR: Color = Color(1.0, 1.0, 1.0, 0.5)
const POT_COLOR: Color = Color(0.62, 0.64, 0.68)
const POT_RIM_COLOR: Color = Color(0.82, 0.84, 0.88)
const WATER_COLOR: Color = Color(0.45, 0.68, 0.9)
## Food in the pot is drawn smaller and spread around so a whole soup fits.
const POT_ITEM_SCALE: float = 0.6
const POT_SPREAD: float = 18.0
## Where the pan / pot sits, as a fraction of the drawn stove size: the centre of the 4 burners in Kompor 1.png.
const COOK_SPOT: Vector2 = Vector2(0.06, -0.11)
## Pan / pot radius as a fraction of the stove width, so they stay inside the burner area.
const TEFLON_RADIUS: float = 0.29
const POT_RADIUS: float = 0.31
## Space between the stove's right edge and the "Soup: kurang ..." text.
const SOUP_LABEL_GAP: float = 10.0
const MENU_PICKER_PATH: String = "res://scenes/ui/ingredient_picker.tscn"
## Pot menu choice for boiling one ingredient on its own.
const REBUS_ALONE_TEXT: String = "Rebus saja"
## Second line over a soup that still misses ingredients.
const WAITING_TEXT: String = "(mulai direbus setelah lengkap)"

enum Pan { DRY, MELTING, BUTTERED }

## Result state: FRIED for Goreng, BOILED for Rebus.
@export var cook_state: Item.State = Item.State.FRIED
## Draws a teflon on the stove that takes mentega before frying (Goreng only).
@export var has_teflon: bool = false
## Draws a pot of water on the stove (Rebus only).
@export var has_pot: bool = false

var _pan: Pan = Pan.DRY
var _melt_left: float = 0.0
## Placeholder teflon or pot, drawn under the food.
var _cookware: Node2D = null
## Rebus only: bubbles and steam over the pot while something boils.
var _boil_effects: Array[CPUParticles2D] = []
## Sizzle (Goreng) or boiling (Rebus) sound while something cooks; null in the editor.
var _cook_loop: AudioStreamPlayer = null

## True while the "almost burnt" warning is showing (so its sound plays once).
var _warning_on: bool = false
## The "almost burnt" alarm while it rings, so lifting the food (or it burning) can cut it off.
var _warning_voice: AudioStreamPlayer = null

## Food on the stove, oldest first; item is always the last one (null when empty).
## Goreng holds one item, the Rebus pot a whole soup.
var _contents: Array[Item] = []
## Rebus only: every soup in the game (SoupRecipe.all_soups), and the "Soup: kurang ..." text beside the pot.
var _soups: Array[SoupRecipe] = []
var _soup_label: Label = null
var _water_color: Color = WATER_COLOR
## Rebus only: the soup being made, chosen when its first ingredient goes in (null = boiling one item).
## The pot only starts boiling once that soup is complete.
var _menu: DishData = null
## Rebus only: the "Soup / Ramen / Rebus saja" pop-up while it is open, and its choices (null = Rebus saja).
var _menu_picker: IngredientPicker = null
var _menu_player: Player = null
var _menu_choices: Array[DishData] = []

@onready var meter: CookMeter = $Meter


func _ready() -> void:
	super._ready()
	add_to_group(&"cooking_stations")
	# Meter sits on the station's top edge, above the pan, where the player standing in front can't cover it.
	meter.position = Vector2(0.0, -_drawn_size.y / 2.0)
	meter.visible = false
	if has_teflon or has_pot:
		_cookware = Node2D.new()
		_cookware.position = _cook_spot()
		_cookware.draw.connect(_draw_teflon if has_teflon else _draw_pot)
		add_child(_cookware)
		move_child(_cookware, sprite.get_index() + 1)
	if cook_state == Item.State.BOILED:
		var surface: Vector2 = _cook_spot() + Vector2(0.0, -6.0)
		_boil_effects = [
			_make_particles(surface, 24, 0.5, Vector2(24.0, 12.0), 10.0, 30.0, 5.0, 9.0, BUBBLE_COLOR),
			_make_particles(surface, 8, 1.6, Vector2(20.0, 4.0), 25.0, 40.0, 10.0, 18.0, STEAM_COLOR),
		]
	if not Engine.is_editor_hint():
		_cook_loop = AudioManager.make_loop(&"boil_loop" if cook_state == Item.State.BOILED else &"fry_loop")
		add_child(_cook_loop)
		if has_pot:
			_soups = SoupRecipe.all_soups()
			_soup_label = Label.new()
			_soup_label.visible = false
			_soup_label.z_index = 20
			_soup_label.add_theme_font_size_override(&"font_size", 18)
			_soup_label.add_theme_constant_override(&"outline_size", 6)
			_soup_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
			add_child(_soup_label)


func is_warning() -> bool:
	return _warning_on


func is_cooking() -> bool:
	return _is_cooking()


func is_melting() -> bool:
	return _pan == Pan.MELTING


func can_interact(player: Player) -> bool:
	var held: Holdable = player.held_item
	if held is Plate and _can_scoop(player):
		return true
	if _is_butter(held) and has_teflon and _pan == Pan.DRY and item == null:
		return true
	# Wait for the mentega to finish melting before the food goes in.
	if _pan != Pan.MELTING and _menu_picker == null and held is Item and _can_add(held as Item):
		return true
	# A finished soup leaves only on a plate; otherwise take the item if the chef has room.
	return item != null and _complete_soup() == null and player.can_hold_more()


func interact(player: Player) -> void:
	var held: Holdable = player.held_item
	if item == null and _is_butter(held):
		player.release_item().queue_free()
		_pan = Pan.MELTING
		_melt_left = Balance.BUTTER_MELT_TIME
		AudioManager.play_sfx(&"cook_start")
		_pan_changed()
	elif held is Plate and _can_scoop(player):
		_scoop(player)
	elif _pan != Pan.MELTING and _menu_picker == null and held is Item and _can_add(held as Item):
		if has_pot and item == null:
			_start_pot(player)
		else:
			_add_food(player.release_item() as Item)
	else:
		player.hold(take_item())


## Takes the last food out (a soup is taken one item at a time by _scoop).
func take_item() -> Holdable:
	var taken: Item = _contents.pop_back()
	item = null if _contents.is_empty() else _contents.back()
	taken.scale = Vector2.ONE
	taken.visible = true
	taken.set_state(taken.state) # redraws its state label, hidden while in the pot
	if item == null:
		_menu = null
		_show_soup(0.0, Item.Doneness.NONE)
		if has_teflon:
			# The mentega is used up with each fry.
			_pan = Pan.DRY
			_pan_changed()
	else:
		_layout_pot()
		_update_cooking()
	_sync_cooking()
	return taken


## A plate takes a finished soup whole, or the one item on the stove.
func _can_scoop(player: Player) -> bool:
	if not player.held_item is Plate:
		return false
	if _complete_soup() != null:
		return (player.held_item as Plate).is_empty() and _soup_is_done()
	return _menu == null and _contents.size() == 1 and super._can_scoop(player)


## Empty pot: the first ingredient decides what the pot makes. Only when it fits more than one thing
## (e.g. ayam: Soup or Ramen; kentang: Soup or boiled alone for Mashed Potato) the player picks from a pop-up.
func _start_pot(player: Player) -> void:
	_menu_choices = _menu_options(player.held_item as Item)
	if _menu_choices.size() == 1:
		_menu = _menu_choices[0]
		_add_food(player.release_item() as Item)
		return
	var textures: Array[Texture2D] = []
	var names: PackedStringArray = []
	for dish: DishData in _menu_choices:
		textures.append(dish.icon if dish != null else (player.held_item as Item).data.icon)
		names.append(dish.display_name if dish != null else REBUS_ALONE_TEXT)
	_menu_player = player
	player.input_locked = true
	_menu_picker = (load(MENU_PICKER_PATH) as PackedScene).instantiate()
	add_child(_menu_picker)
	_menu_picker.open_options(textures, names, Vector2(0.0, -_drawn_size.y / 2.0 - 8.0))
	_menu_picker.picked.connect(_on_menu_picked)
	_menu_picker.cancelled.connect(_close_menu_picker)


func _on_menu_picked(index: int) -> void:
	var player: Player = _menu_player
	_close_menu_picker()
	_menu = _menu_choices[index]
	_add_food(player.release_item() as Item)


func _close_menu_picker() -> void:
	_menu_picker.queue_free()
	_menu_picker = null
	_menu_player.input_locked = false
	_menu_player = null


## What an empty pot could make with this first ingredient: each soup that uses it (base recipe or boss
## version; every soup can be cooked from Hari 1, before it is ordered), and null ("Rebus saja") when another
## dish today needs it boiled. What is ordered today comes first.
func _menu_options(food: Item) -> Array[DishData]:
	var options: Array[DishData] = []
	var stays_chopped: bool = _state_after_cooking(food) == Item.State.CHOPPED
	if not stays_chopped and not _can_cook(food):
		return options
	var first: Dictionary = {}
	DishData.add_count(first, food.data.id, _state_after_cooking(food))
	for soup: SoupRecipe in _soups:
		if soup.fits(first) and not options.has(soup.dish):
			options.append(soup.dish)
	# Boiling alone only when another dish today needs it boiled (kentang -> Mashed Potato). Anything else
	# would boil for nothing (e.g. a raw wortel the soups want chopped), so the pot refuses it.
	if not stays_chopped and _needed_boiled(food.data):
		options.append(null)
	# The pop-up starts on the first choice, so E, E makes what is ordered today (kentang on Hari 1 -> Rebus saja).
	var today: Array[DishData] = OrderManager.menu_dishes(GameState.current_day())
	var sorted: Array[DishData] = []
	for ordered: bool in [true, false]:
		for dish: DishData in options:
			if (dish == null or today.has(dish)) == ordered:
				sorted.append(dish)
	return sorted


## True if a dish on today's menu that is not a soup uses this ingredient boiled (or mashed, which starts boiled).
func _needed_boiled(ingredient: IngredientData) -> bool:
	var keys: Array[String] = []
	for state: Item.State in [Item.State.BOILED, Item.State.MASHED]:
		keys.append("%s:%s" % [ingredient.id, Item.State.keys()[state]])
	for dish: DishData in OrderManager.menu_dishes(GameState.current_day()):
		if dish.cooked_in_pot:
			continue
		var recipes: Array[Dictionary] = [dish.recipe_counts()]
		for modifier: ModifierData in OrderManager.modifiers:
			if modifier.dish.id == dish.id:
				recipes.append(modifier.recipe_counts())
		for counts: Dictionary in recipes:
			if keys.any(func(key: String) -> bool: return counts.has(key)):
				return true
	return false


func _scoop(player: Player) -> void:
	var plate: Plate = player.held_item as Plate
	while item != null:
		plate.add_item(take_item() as Item)


## Puts food on the stove as it is (PourStation places a fresh drink this way; take_item takes it back).
func _place_food(food: Item) -> void:
	_contents.append(food)
	place_item(food)


func _add_food(food: Item) -> void:
	# A half-cooked item keeps its cook_progress, so cooking resumes where it stopped.
	_place_food(food)
	food.set_state(_state_after_cooking(food))
	if has_pot:
		AudioManager.play_sfx(&"pot_add")
		food.scale = Vector2.ONE * POT_ITEM_SCALE
		_layout_pot()
	_update_cooking()
	_sync_cooking()


## True while the stove is actually cooking: Goreng and a single boiled item right away,
## a soup only once all of its ingredients are in.
func _is_cooking() -> bool:
	return item != null and (_menu == null or _complete_soup() != null)


## Meter, bubbles and sound follow whether the stove is cooking right now.
func _sync_cooking() -> void:
	var on: bool = _is_cooking()
	if on == meter.visible:
		return
	meter.visible = on
	_set_cooking(on)
	if on:
		AudioManager.play_sfx(&"cook_start")
	else:
		_warning_on = false
		AudioManager.stop_sfx(_warning_voice, &"cook_warning")


## In the pot, chopped vegetables stay as they are (Soup's kol, Ramen's wortel); everything else cooks.
func _state_after_cooking(food: Item) -> Item.State:
	return food.state if has_pot and food.state == Item.State.CHOPPED else cook_state


## Goreng takes one item. An empty pot takes anything it has a menu for (see _menu_options); after that
## only what still fits the chosen soup, and nothing more while one item boils alone.
func _can_add(food: Item) -> bool:
	if not has_pot:
		return item == null and _can_cook(food)
	if item == null:
		return not _menu_options(food).is_empty()
	if _menu == null:
		return false
	var pot: Dictionary = DishData.count_items(_contents)
	DishData.add_count(pot, food.data.id, _state_after_cooking(food))
	return _menu_recipes().any(func(soup: SoupRecipe) -> bool: return soup.fits(pot))


## The chosen soup's recipes: its base recipe and boss versions.
func _menu_recipes() -> Array[SoupRecipe]:
	return _soups.filter(func(soup: SoupRecipe) -> bool: return soup.dish == _menu)


## The recipe of the chosen soup the pot holds exactly (all of its ingredients, nothing else), or null.
func _complete_soup() -> SoupRecipe:
	if _menu == null or _contents.is_empty():
		return null
	var pot: Dictionary = DishData.count_items(_contents)
	for soup: SoupRecipe in _menu_recipes():
		if soup.counts == pot:
			return soup
	return null


func _soup_is_done() -> bool:
	return item != null and not ((item as Item).doneness in [Item.Doneness.NONE, Item.Doneness.UNDERCOOKED])


## Food in the pan / pot rests on the cookware, not on the station's top quarter like a counter.
func place_item(new_item: Holdable) -> void:
	super(new_item)
	new_item.position = _cook_spot()


func _cook_spot() -> Vector2:
	return _drawn_size * COOK_SPOT


## Spreads the food around the pot centre.
func _layout_pot() -> void:
	var center: Vector2 = _cook_spot()
	for i: int in _contents.size():
		var offset: Vector2 = Vector2.ZERO
		if _contents.size() > 1:
			offset = Vector2.from_angle(TAU * i / _contents.size() - PI / 2.0) * POT_SPREAD
		_contents[i].position = center + offset


## While a whole soup cooks, the water takes the soup's colour; once done, the ingredients are no longer
## drawn (the pot shows soup). The label over the pot says what is missing or how the soup is doing.
func _show_soup(cooked: float, doneness: Item.Doneness) -> void:
	if _soup_label == null:
		return
	var soup: SoupRecipe = _complete_soup()
	var color: Color = WATER_COLOR
	if soup != null:
		color = WATER_COLOR.lerp(soup.dish.soup_color, cooked)
		if doneness == Item.Doneness.BURNT:
			color = color.darkened(0.6)
	var done: bool = soup != null and _soup_is_done()
	for food: Item in _contents:
		food.visible = not done
		# Labels of several small items would overlap; the soup label says what is in the pot instead.
		food.state_label.visible = false
	if color != _water_color:
		_water_color = color
		_cookware.queue_redraw()
	_soup_label.text = _soup_text(soup, doneness)
	_soup_label.visible = _soup_label.text != ""
	_soup_label.reset_size()
	# Right of the stove, level with the pot: above it is the Goreng stove (its pan must stay visible).
	_soup_label.position = Vector2(_drawn_size.x / 2.0 + SOUP_LABEL_GAP, _cook_spot().y - _soup_label.size.y / 2.0)


func _soup_text(soup: SoupRecipe, doneness: Item.Doneness) -> String:
	if _contents.is_empty():
		return ""
	if soup != null:
		match doneness:
			Item.Doneness.UNDERCOOKED:
				return soup.title() + " dimasak..."
			Item.Doneness.BURNT:
				return soup.title() + " gosong!"
		return soup.title() + " jadi! Ambil dengan piring"
	if _menu == null:
		return ""
	# The chosen soup's closest recipe (base or boss version): the one missing the fewest ingredients.
	var pot: Dictionary = DishData.count_items(_contents)
	var best: SoupRecipe = null
	for candidate: SoupRecipe in _menu_recipes():
		if candidate.fits(pot) and (best == null or candidate.missing(pot).size() < best.missing(pot).size()):
			best = candidate
	if best == null:
		return ""
	return "%s: kurang %s\n%s" % [best.title(), ", ".join(best.missing(pot)), WAITING_TEXT]


func _process(delta: float) -> void:
	if _pan == Pan.MELTING:
		_melt_left -= delta
		if _melt_left <= 0.0:
			_pan = Pan.BUTTERED
			_pan_changed()
		_cookware.queue_redraw()
	if item == null:
		return
	_update_cooking(delta)


## True once mentega is in the teflon (melting or melted).
func has_butter() -> bool:
	return _pan != Pan.DRY


## Bubbles (Rebus) and the cooking sound, on while something is on the stove.
func _set_cooking(on: bool) -> void:
	for effect: CPUParticles2D in _boil_effects:
		effect.emitting = on
	if _cook_loop != null:
		if on:
			_cook_loop.play()
		else:
			_cook_loop.stop()


## Small square particles rising from point and fading out (placeholder boiling water).
func _make_particles(point: Vector2, count: int, life: float, area: Vector2, speed_min: float,
		speed_max: float, size_min: float, size_max: float, tint: Color) -> CPUParticles2D:
	var particles: CPUParticles2D = CPUParticles2D.new()
	particles.emitting = false
	particles.position = point
	particles.z_index = 1  # over the food in the pot
	particles.amount = count
	particles.lifetime = life
	particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	particles.emission_rect_extents = area
	particles.direction = Vector2.UP
	particles.spread = 15.0
	particles.gravity = Vector2.ZERO
	particles.initial_velocity_min = speed_min
	particles.initial_velocity_max = speed_max
	particles.scale_amount_min = size_min
	particles.scale_amount_max = size_max
	particles.color = tint
	var fade: Gradient = Gradient.new()
	fade.set_color(0, Color.WHITE)
	fade.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	particles.color_ramp = fade
	add_child(particles)
	return particles


func _label_detail() -> String:
	if not has_teflon:
		return ""
	match _pan:
		Pan.MELTING:
			return "Mentega meleleh..."
		Pan.BUTTERED:
			return "Teflon siap"
	return "Teflon (mentega dulu)"


func _is_butter(held: Holdable) -> bool:
	return held is Item and (held as Item).data.id == &"mentega"


func _pan_changed() -> void:
	_refresh()
	_cookware.queue_redraw()


func _draw_teflon() -> void:
	var radius: float = _drawn_size.x * TEFLON_RADIUS
	_cookware.draw_rect(Rect2(radius - 4.0, -4.0, radius * 0.7, 8.0), PAN_RIM_COLOR)
	_cookware.draw_circle(Vector2.ZERO, radius, PAN_RIM_COLOR)
	_cookware.draw_circle(Vector2.ZERO, radius - 4.0, PAN_COLOR)
	if _pan == Pan.BUTTERED:
		_cookware.draw_circle(Vector2.ZERO, radius - 7.0, OIL_COLOR)
	elif _pan == Pan.MELTING:
		# The block shrinks while a puddle of oil spreads around it.
		var melted: float = 1.0 - _melt_left / Balance.BUTTER_MELT_TIME
		_cookware.draw_circle(Vector2.ZERO, (radius - 7.0) * melted, OIL_COLOR)
		var side: float = radius * 0.7 * (1.0 - melted)
		_cookware.draw_rect(Rect2(-side / 2.0, -side / 2.0, side, side), BUTTER_COLOR)


## Steel pot with a handle on each side, full of water.
func _draw_pot() -> void:
	var radius: float = _drawn_size.x * POT_RADIUS
	_cookware.draw_rect(Rect2(-radius - 8.0, -5.0, radius * 2.0 + 16.0, 10.0), POT_COLOR)
	_cookware.draw_circle(Vector2.ZERO, radius, POT_RIM_COLOR)
	_cookware.draw_circle(Vector2.ZERO, radius - 4.0, POT_COLOR)
	_cookware.draw_circle(Vector2.ZERO, radius - 7.0, _water_color)


func _can_cook(candidate: Item) -> bool:
	# Something cooked here before (same method) can go back on unless it is already burnt.
	if candidate.state == cook_state:
		return candidate.doneness != Item.Doneness.BURNT
	var is_uncooked: bool = candidate.state == Item.State.RAW or candidate.state == Item.State.CHOPPED
	return is_uncooked and candidate.can_become(cook_state)


## Cooks everything on the stove by delta seconds, then updates doneness and the meter.
## The pot cooks as one, and a soup only once it is complete: its time is that of its least cooked item.
func _update_cooking(delta: float = 0.0) -> void:
	if not _is_cooking():
		# A soup still missing ingredients only waits (and says what it misses).
		_show_soup(0.0, Item.Doneness.NONE)
		return
	var time_scale: float = Balance.COOK_TIME_SCALE.get(cook_state, 1.0)
	var elapsed: float = INF
	var done_time: float = 0.0
	var burnt_time: float = 0.0
	for food: Item in _contents:
		elapsed = minf(elapsed, food.cook_progress)
		done_time = maxf(done_time, food.data.cook_time_done * time_scale)
		burnt_time = maxf(burnt_time, food.data.cook_time_burnt * time_scale)
	elapsed += delta
	if has_teflon and _pan != Pan.BUTTERED:
		burnt_time = done_time + (burnt_time - done_time) * Balance.DRY_PAN_COOK_WINDOW
	var was_burnt: bool = _contents.any(func(food: Item) -> bool: return food.doneness == Item.Doneness.BURNT)
	if was_burnt:
		# Burnt stays burnt: a fresh ingredient does not rescue the pot.
		elapsed = maxf(elapsed, burnt_time)
	var doneness: Item.Doneness = doneness_at(elapsed, done_time, burnt_time)
	for food: Item in _contents:
		food.cook_progress = elapsed
		food.set_doneness(doneness)
	var warning: bool = elapsed >= burnt_time - Balance.COOK_WARNING_TIME and elapsed < burnt_time
	meter.update_meter(elapsed, done_time, burnt_time, warning)
	_show_soup(clampf(elapsed / done_time, 0.0, 1.0), doneness)
	# Sounds only on the frame a zone starts, not every frame inside it.
	if warning and not _warning_on:
		_warning_voice = AudioManager.play_sfx(&"cook_warning")
	elif _warning_on and not warning:
		AudioManager.stop_sfx(_warning_voice, &"cook_warning")
	_warning_on = warning
	if doneness == Item.Doneness.BURNT and not was_burnt:
		AudioManager.play_sfx(&"burnt")
		Juice.burst(self, global_position + Vector2(0.0, -_drawn_size.y / 2.0), SMOKE_COLOR, 14, 90.0, -200.0)


## Which zone of [ Mentah | Matang | Gosong ] the time t falls in; PERFECT is the middle of Matang.
static func doneness_at(t: float, done_time: float, burnt_time: float) -> Item.Doneness:
	if t < done_time:
		return Item.Doneness.UNDERCOOKED
	if t >= burnt_time:
		return Item.Doneness.BURNT
	var middle: float = (done_time + burnt_time) / 2.0
	var perfect_half: float = (burnt_time - done_time) * Balance.COOK_PERFECT_WINDOW / 2.0
	if absf(t - middle) <= perfect_half:
		return Item.Doneness.PERFECT
	return Item.Doneness.COOKED
