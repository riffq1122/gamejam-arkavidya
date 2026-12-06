extends Node
## Autoload "OrderManager": the active orders (max 3), their patience timers, boss requests,
## and judging served plates (Panduan.md 7.1 - 7.2).

signal order_added(order: Order)
## Fired when a ticket leaves the board (served or expired).
signal order_removed(order: Order)
## order is null when the result is WRONG. items is what was served (GameState reads its quality).
## Also fired for the first part of a food + drink ticket, which stays on the board until both are in.
signal order_served(order: Order, result: Order.Result, items: Array[Item])
signal order_expired(order: Order)

const DISHES_DIR: String = "res://data/dishes/"
const MODIFIERS_DIR: String = "res://data/modifiers/"
const CUSTOMERS_DIR: String = "res://data/customers/"

## Every dish found in DISHES_DIR (drop a new .tres there to add a dish).
var dishes: Array[DishData] = []
## Every boss request found in MODIFIERS_DIR.
var modifiers: Array[ModifierData] = []
## Every customer type found in CUSTOMERS_DIR.
var customers: Array[CustomerData] = []
## Active tickets, oldest first.
var orders: Array[Order] = []
var running: bool = false

## The day being played; start_shift() sets it.
var _day: DayData = DayData.new()
var _spawn_timer: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	for dish: Resource in _load_all(DISHES_DIR):
		dishes.append(dish as DishData)
	for modifier: Resource in _load_all(MODIFIERS_DIR):
		modifiers.append(modifier as ModifierData)
	for customer: Resource in _load_all(CUSTOMERS_DIR):
		customers.append(customer as CustomerData)
	if dishes.is_empty() or customers.is_empty():
		push_error("OrderManager: no dishes or customers found in res://data/")


## Clears the board and starts taking orders for this day.
func start_shift(day: DayData) -> void:
	_day = day
	for order: Order in orders.duplicate():
		_remove(order)
	running = true
	_spawn_timer = 0.0


## Next day of an endless run: new spawn settings, the tickets on the board stay.
func set_day(day: DayData) -> void:
	_day = day


## Puts one ticket for this dish on the board (tutorial, ordinary customer). It only expires while a shift is running.
func add_order(dish: DishData) -> void:
	var order: Order = Order.new(dish, null, _pick_customer(0.0))
	orders.append(order)
	order_added.emit(order)


## Stops new orders and clears the board (end of shift; leftover tickets cost nothing).
func stop_shift() -> void:
	running = false
	for order: Order in orders.duplicate():
		_remove(order)


func _process(delta: float) -> void:
	if not running:
		return
	for order: Order in orders.duplicate():
		order.time_left -= delta
		if order.time_left <= 0.0:
			_remove(order)
			order_expired.emit(order)
	if orders.size() >= Balance.MAX_ORDERS:
		return
	_spawn_timer -= delta
	if _spawn_timer <= 0.0 or orders.is_empty():
		spawn_order()
		# Leaning toward Bos: the restaurant empties, customers come slower.
		_spawn_timer = _day.order_interval * (Balance.LEAN_SPAWN_SLOWDOWN if GameState.lean() > 0 else 1.0)


## Judges a served plate or drink against the tickets, oldest first. A ticket leaves the board
## once all its parts are served.
func serve(items: Array[Item]) -> Order.Result:
	for order: Order in orders:
		var result: Order.Result = order.judge(items)
		if result == Order.Result.WRONG:
			continue
		if order.mark_served(result):
			_remove(order)
		order_served.emit(order, result, items)
		return result
	order_served.emit(null, Order.Result.WRONG, items)
	return Order.Result.WRONG


## A day's menu; empty in the data means every dish.
func menu_dishes(day: DayData) -> Array[DishData]:
	return day.menu if not day.menu.is_empty() else dishes


## The ticket whose boss version these items make, or null.
func find_boss_order(items: Array[Item]) -> Order:
	for order: Order in orders:
		if order.modifier != null and order.modifier.matches(items):
			return order
	return null


## The dish whose base recipe these items make exactly, or null.
func find_dish(items: Array[Item]) -> DishData:
	for dish: DishData in dishes:
		if dish.matches(items):
			return dish
	return null


## A random ticket from today's menu. customer forces who orders (game.gd's F9/F10 test keys); null = rolled.
func spawn_order(customer: CustomerData = null) -> void:
	var menu: Array[DishData] = menu_dishes(_day)
	var dish: DishData = menu.pick_random()
	# Leaning toward Pelanggan: the annoyed boss asks for his version more often.
	var boss_chance: float = _day.boss_request_chance + (Balance.LEAN_BOSS_CHANCE_BONUS if GameState.lean() < 0 else 0.0)
	var modifier: ModifierData = _pick_modifier(dish) if randf() < boss_chance else null
	var order: Order = Order.new(dish, modifier, customer if customer != null else _pick_customer(_day.special_customer_chance))
	if not dish.is_drink() and randf() < _day.drink_with_food_chance:
		var drinks: Array = menu.filter(func(d: DishData) -> bool: return d.is_drink())
		if not drinks.is_empty():
			order.drink = drinks.pick_random()
	orders.append(order)
	order_added.emit(order)


## One of the dish's boss requests, weighted by today's weirdness weights; null if none fits today.
func _pick_modifier(dish: DishData) -> ModifierData:
	var options: Array[ModifierData] = []
	var weights: PackedFloat32Array = []
	for modifier: ModifierData in modifiers:
		var weight: float = _day.weirdness_weight(modifier.weirdness)
		if modifier.dish.id == dish.id and weight > 0.0:
			options.append(modifier)
			weights.append(weight)
	if options.is_empty():
		return null
	return options[_rng.rand_weighted(weights)]


## Special (badge) or ordinary customer by special_chance, then weighted by spawn_weight within that group.
func _pick_customer(special_chance: float) -> CustomerData:
	var special: bool = randf() < special_chance
	var options: Array[CustomerData] = []
	var weights: PackedFloat32Array = []
	for customer: CustomerData in customers:
		if customer.hide_badge != special:
			options.append(customer)
			weights.append(customer.spawn_weight)
	if options.is_empty():
		return customers.pick_random()
	return options[_rng.rand_weighted(weights)]


func _remove(order: Order) -> void:
	orders.erase(order)
	order_removed.emit(order)


## Loads every .tres in a folder. list_directory also works in exported builds, where .tres files are remapped.
func _load_all(dir: String) -> Array[Resource]:
	var found: Array[Resource] = []
	for file: String in ResourceLoader.list_directory(dir):
		if file.ends_with(".tres"):
			found.append(load(dir + file))
	return found
