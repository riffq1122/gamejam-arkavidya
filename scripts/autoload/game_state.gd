extends Node
## Autoload "GameState": the tug-of-war needle between the customers and the boss, the day timer and game over
## (Panduan.md 7.2 - 7.3, 7.5). Endless: when a day's clock runs out the next day starts at once (same kitchen,
## tickets and needle); the run ends when the needle touches the red or Balance.MAX_EXPIRED_PER_DAY
## customers leave in one day. All effect numbers live in Balance.

## value: the needle, -NEEDLE_LIMIT (customers) .. NEEDLE_LIMIT (boss).
signal balance_changed(value: float)
## The clock ran out and the next day began (Hari 2, 3, ...); current_day() is already the new one.
signal day_started
## The needle touched the red: the run is over. reason = FIRED_TEXT or EMPTY_TEXT.
signal game_over(reason: String)

const FIRED_TEXT: String = "Dipecat bos!"
const EMPTY_TEXT: String = "Restoran sepi pelanggan!"
## Balance.MAX_EXPIRED_PER_DAY customers left in one day.
const WALKOUT_TEXT: String = "Terlalu banyak pelanggan pergi!"
const DAYS_DIR: String = "res://data/days/"

## Every day in DAYS_DIR, in file-name order. Days after the last one are made from it (_make_endless_day).
var days: Array[DayData] = []
## 0-based day of the run, no upper limit. The main menu resets it to 0 (no saved progress).
var day_index: int = 0

## Tug-of-war needle: left (negative) = customers happy and the boss ignored, right = the boss's way and
## customers unhappy. Starts at 0 each run and carries over from day to day.
var balance: float = 0.0
var time_left: float = 0.0
## True while the clock runs (false in the tutorial and after game over).
var shift_running: bool = false
## True when the kitchen should open with the tutorial instead of a shift (set by the main menu).
var tutorial_pending: bool = false
## The tutorial ran or was skipped this session, so Start no longer shows it.
var tutorial_seen: bool = false

# Run totals for the game-over screen.
var served_boss: int = 0
var served_base: int = 0
var served_wrong: int = 0
var expired: int = 0
## The day that just ended, for the day transition screen: {base, boss, wrong, expired} counts.
var last_day_stats: Dictionary = {}
## Run totals when the current day began, so the day's own counts are the difference.
var _day_start_totals: Dictionary = {}

## current_day() past the last file, built once per day.
var _endless_day: DayData = null
var _endless_index: int = -1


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


## Starts a run at day_index (when game.tscn loads).
func start_shift() -> void:
	served_boss = 0
	served_base = 0
	served_wrong = 0
	expired = 0
	_day_start_totals = _totals()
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
	if day_index < days.size():
		return days[day_index]
	if _endless_index != day_index:
		_endless_day = _make_endless_day(day_index)
		_endless_index = day_index
	return _endless_day


## A day past the last file: a copy of it, harder by Balance.ENDLESS_* for every extra day.
func _make_endless_day(index: int) -> DayData:
	var day: DayData = days[-1].duplicate()
	var extra: int = index - days.size() + 1
	day.display_name = "Hari %d" % (index + 1)
	day.order_interval = maxf(day.order_interval * pow(Balance.ENDLESS_INTERVAL_SCALE, extra), Balance.ENDLESS_MIN_INTERVAL)
	day.safe_zone = maxf(day.safe_zone - Balance.ENDLESS_SAFE_ZONE_STEP * extra, Balance.ENDLESS_MIN_SAFE_ZONE)
	day.boss_request_chance = minf(day.boss_request_chance + Balance.ENDLESS_BOSS_CHANCE_STEP * extra,
			Balance.ENDLESS_MAX_BOSS_CHANCE)
	day.chaos_weight += Balance.ENDLESS_CHAOS_STEP * extra
	day.special_customer_chance = minf(day.special_customer_chance + Balance.ENDLESS_SPECIAL_STEP * extra,
			Balance.ENDLESS_MAX_SPECIAL_CHANCE)
	return day


func _process(delta: float) -> void:
	if not shift_running:
		return
	time_left = maxf(time_left - delta, 0.0)
	if time_left == 0.0:
		_next_day()


## The clock ran out: straight on to the next day. Kitchen, tickets and needle stay as they are.
func _next_day() -> void:
	var totals: Dictionary = _totals()
	last_day_stats = {}
	for key: String in totals:
		last_day_stats[key] = totals[key] - _day_start_totals.get(key, 0)
	_day_start_totals = totals
	day_index += 1
	time_left = current_day().shift_duration
	OrderManager.set_day(current_day())
	day_started.emit()


## Where the needle leans (Panduan.md 7.3): -1 toward Pelanggan, 1 toward Bos, 0 inside the SEIMBANG segment.
func lean() -> int:
	if absf(balance) <= Balance.BALANCED_ZONE:
		return 0
	return 1 if balance > 0.0 else -1


func _totals() -> Dictionary:
	return {"base": served_base, "boss": served_boss, "wrong": served_wrong, "expired": expired}


## Orders served right this shift (boss version or base recipe).
func orders_done() -> int:
	return served_boss + served_base


## Customers who left (ticket ran out) since today began; the HUD shows them as strikes.
func expired_today() -> int:
	return expired - int(_day_start_totals.get("expired", 0))


## The needle touched the red (or too many customers left today): stop the clock and the orders; the
## game-over screen takes over. Empty reason = by the needle's side.
func _game_over(reason: String = "") -> void:
	shift_running = false
	OrderManager.stop_shift()
	if reason == "":
		reason = FIRED_TEXT if balance < 0.0 else EMPTY_TEXT
	game_over.emit(reason)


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
	# The strike limit first, so its message wins when the same walkout would also push the needle out.
	if expired_today() >= Balance.MAX_EXPIRED_PER_DAY:
		_game_over(WALKOUT_TEXT)
		return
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
	var before: float = absf(balance)
	set_balance(balance + boss_delta - rating_delta)
	# Into the red (outside today's safe zone): the boss fires you, or the customers stop coming. Only on the
	# way out, so a needle left in the red by the next day's smaller zone can still be pulled back in.
	if shift_running and absf(balance) > current_day().safe_zone and absf(balance) > before:
		_game_over()


func set_balance(value: float) -> void:
	balance = clampf(value, -Balance.NEEDLE_LIMIT, Balance.NEEDLE_LIMIT)
	balance_changed.emit(balance)
