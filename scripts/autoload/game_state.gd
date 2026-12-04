extends Node
## Autoload "GameState": the tug-of-war needle between the customers and the boss, the shift timer,
## and pass / fail (Panduan.md 7.2 - 7.3). All effect numbers live in Balance.

## value: the needle, -NEEDLE_LIMIT (customers) .. NEEDLE_LIMIT (boss).
signal balance_changed(value: float)
## reason is empty when passed, otherwise the fail message(s).
signal shift_ended(passed: bool, reason: String)

const FIRED_TEXT: String = "Dipecat bos!"
const EMPTY_TEXT: String = "Restoran sepi pelanggan!"
const DAYS_DIR: String = "res://data/days/"

## Every day in DAYS_DIR, in file-name order.
var days: Array[DayData] = []
## Index into days of the day being played. The main menu resets it to 0 (no saved progress).
var day_index: int = 0

## Tug-of-war needle: left (negative) = customers happy and the boss ignored, right = the boss's way and
## customers unhappy. Starts at 0 each shift.
var balance: float = 0.0
var time_left: float = 0.0
var shift_running: bool = false
## True when the kitchen should open with the tutorial instead of a shift (set by the main menu).
var tutorial_pending: bool = false
## The tutorial ran or was skipped this session, so Start no longer shows it.
var tutorial_seen: bool = false

# Shift summary counts.
var served_boss: int = 0
var served_base: int = 0
var served_wrong: int = 0
var expired: int = 0


func _ready() -> void:
	var files: PackedStringArray = ResourceLoader.list_directory(DAYS_DIR)
	files.sort()
	for file: String in files:
		if file.ends_with(".tres"):
			days.append(load(DAYS_DIR + file) as DayData)
	if days.is_empty():
		push_error("GameState: no days found in " + DAYS_DIR)
	OrderManager.order_served.connect(_on_order_served)
	OrderManager.order_expired.connect(_on_order_expired)


func start_shift() -> void:
	served_boss = 0
	served_base = 0
	served_wrong = 0
	expired = 0
	set_balance(0.0)
	time_left = current_day().shift_duration
	shift_running = true
	OrderManager.start_shift(current_day())


## Kitchen for the tutorial: bars at 0, full clock shown but not running, empty board.
func start_tutorial() -> void:
	tutorial_seen = true
	shift_running = false
	set_balance(0.0)
	time_left = current_day().shift_duration
	OrderManager.stop_shift()


func current_day() -> DayData:
	return days[day_index]


func has_next_day() -> bool:
	return day_index + 1 < days.size()


func _process(delta: float) -> void:
	if not shift_running:
		return
	time_left = maxf(time_left - delta, 0.0)
	if time_left == 0.0:
		_end_shift()


## Where the needle leans (Panduan.md 7.3): -1 toward Pelanggan, 1 toward Bos, 0 inside the SEIMBANG segment.
func lean() -> int:
	if absf(balance) <= Balance.BALANCED_ZONE:
		return 0
	return 1 if balance > 0.0 else -1


## Orders served right this shift (boss version or base recipe).
func orders_done() -> int:
	return served_boss + served_base


## Pass: the needle inside the day's safe zone. Also called early when the needle hits an end.
## Doing nothing does not pass: every customer who leaves pulls the needle hard toward "Restoran sepi".
func _end_shift() -> void:
	shift_running = false
	OrderManager.stop_shift()
	var day: DayData = current_day()
	var reasons: PackedStringArray = []
	if balance < -day.safe_zone:
		reasons.append(FIRED_TEXT)
	elif balance > day.safe_zone:
		reasons.append(EMPTY_TEXT)
	shift_ended.emit(reasons.is_empty(), "\n".join(reasons))


func _on_order_served(order: Order, result: Order.Result, items: Array[Item]) -> void:
	if not shift_running:
		return
	match result:
		Order.Result.BOSS:
			served_boss += 1
			var effect: Vector2 = Balance.BOSS_VERSION_EFFECT[order.modifier.weirdness]
			var rating_scale: float = order.customer.boss_rating_scale(order.modifier.weirdness)
			_change(effect.x, effect.y * rating_scale + _quality_bonus(order, result, items))
		Order.Result.BASE:
			served_base += 1
			var boss_loss: float = 0.0
			if order.modifier != null:
				boss_loss = Balance.IGNORED_REQUEST_BOSS_LOSS[order.modifier.weirdness]
			var rating_gain: float = Balance.BASE_RATING_GAIN * order.customer.base_rating_scale
			_change(-boss_loss, rating_gain + _quality_bonus(order, result, items))
		Order.Result.DRINK:
			_change(0.0, Balance.DRINK_RATING_BONUS + _quality_bonus(order, result, items))
		Order.Result.WRONG:
			served_wrong += 1
			_change(Balance.WRONG_EFFECT.x, Balance.WRONG_EFFECT.y)


func _on_order_expired(_order: Order) -> void:
	if not shift_running:
		return
	expired += 1
	_change(Balance.EXPIRED_EFFECT.x, Balance.EXPIRED_EFFECT.y)


## Rating change from how well each item was cooked and prepped.
func _quality_bonus(order: Order, result: Order.Result, items: Array[Item]) -> float:
	var bonus: float = 0.0
	var modifier: ModifierData = order.modifier
	for food: Item in items:
		# A burnt item the boss asked for ("gosongin aja") is not a mistake.
		var asked_for: bool = result == Order.Result.BOSS and modifier.type == ModifierData.Type.DONENESS \
				and food.data.id == modifier.from_ingredient.id
		match food.doneness:
			Item.Doneness.PERFECT:
				bonus += Balance.QUALITY_PERFECT_BONUS
			Item.Doneness.UNDERCOOKED, Item.Doneness.BURNT:
				if not asked_for:
					bonus -= Balance.QUALITY_BAD_COOK_PENALTY
		if food.prep_quality == Item.PrepQuality.MESSY:
			bonus -= Balance.QUALITY_MESSY_PENALTY
	return bonus


## Moves the needle: what pleases the boss pulls it right, what pleases the customers pulls it left.
func _change(boss_delta: float, rating_delta: float) -> void:
	set_balance(balance + boss_delta - rating_delta)
	# All the way to one side: the boss fires you, or the customers stop coming. The shift ends now.
	if shift_running and absf(balance) >= Balance.NEEDLE_LIMIT:
		_end_shift()


func set_balance(value: float) -> void:
	balance = clampf(value, -Balance.NEEDLE_LIMIT, Balance.NEEDLE_LIMIT)
	balance_changed.emit(balance)
