extends SceneTree
## Headless check of the endless run (Panduan.md 7.5): the clock running out goes straight on to the next day
## (needle and tickets kept, no screen), days past the last file get harder, and touching the red ends the run.
## Autoloads and class_names are reached dynamically: a SceneTree script compiles before the autoloads exist.

const GAME_SCENE_PATH := "res://scenes/game.tscn"
const BALANCE_PATH := "res://scripts/balance.gd"
const NEW_RECIPES_PATH := "res://scripts/ui/new_recipes_card.gd"

var _failures: Array[String] = []
var _over: Array[String] = []
var _days_started: int = 0


func _init() -> void:
	call_deferred("_run_all_tests")


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append(msg)
		printerr("FAIL: " + msg)


func _run_all_tests() -> void:
	var gs: Node = root.get_node("GameState")
	var om: Node = root.get_node("OrderManager")
	var balance: Dictionary = load(BALANCE_PATH).get_script_constant_map()
	gs.tutorial_pending = false
	gs.day_index = 0
	var game := (load(GAME_SCENE_PATH) as PackedScene).instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	paused = false
	gs.game_over.connect(func(reason: String) -> void: _over.append(reason))
	gs.day_started.connect(func() -> void: _days_started += 1)

	# Hari 1 -> Hari 2 when the clock runs out: no screen, needle and tickets kept, clock refilled.
	gs.set_balance(-25.0)
	var tickets: int = om.orders.size()
	gs.served_base += 2
	gs.expired += 1
	gs.time_left = 0.001
	gs._process(0.01)
	_assert(gs.day_index == 1 and _days_started == 1, "the clock running out should start Hari 2")
	_assert(gs.last_day_stats == {"base": 2, "boss": 0, "wrong": 0, "expired": 1},
			"Hari 1's summary should count only Hari 1, got %s" % gs.last_day_stats)
	_assert(gs.shift_running and _over.is_empty(), "the run should go on")
	_assert(gs.balance == -25.0, "the needle should carry over, got %s" % gs.balance)
	_assert(om.running and om.orders.size() == tickets, "the tickets should stay on the board")
	_assert(gs.time_left == gs.current_day().shift_duration, "the clock should be refilled")
	paused = false # the "new recipes" card

	# Past the last file: harder copies named "Hari N", the file itself untouched.
	var last: Resource = gs.days[-1]
	var last_zone: float = last.safe_zone
	gs.day_index = gs.days.size() + 2
	var day: Resource = gs.current_day()
	_assert(day.display_name == "Hari %d" % (gs.days.size() + 3), "endless day name, got %s" % day.display_name)
	_assert(day.order_interval < last.order_interval and day.safe_zone < last.safe_zone, "orders sooner, zone smaller")
	_assert(day.boss_request_chance > last.boss_request_chance and day.chaos_weight > last.chaos_weight,
			"more and weirder boss requests")
	_assert(day.special_customer_chance > last.special_customer_chance, "more Pejabat / Food Vlogger")
	_assert(gs.current_day() == day, "an endless day should be built once")
	_assert(last.safe_zone == last_zone, "the last day file must not change")
	_assert(load(NEW_RECIPES_PATH).new_dishes(gs.day_index).is_empty(), "endless days add no new recipes")
	gs.day_index = 1000
	_assert(gs.current_day().safe_zone == balance["ENDLESS_MIN_SAFE_ZONE"], "the safe zone stops shrinking")
	_assert(gs.current_day().order_interval == balance["ENDLESS_MIN_INTERVAL"], "orders stop speeding up")

	# Touching the red ends the run: right = "sepi", left = "Dipecat".
	gs.day_index = 0
	gs.start_shift() # Hari 1, safe zone 40
	gs._change(0.0, -30.0)
	_assert(_over.is_empty(), "30 is still inside the zone")
	gs._change(0.0, -15.0)
	_assert(_over.size() == 1 and "sepi" in _over[0] and not gs.shift_running, "touching the right red ends the run")
	gs.start_shift()
	gs._change(-50.0, 0.0)
	_assert(_over.size() == 2 and "Dipecat" in _over[1], "touching the left red ends the run")

	# A zone that shrank overnight: pulling the needle back in is fine, pushing it further out loses.
	gs.day_index = 1000
	gs.start_shift()
	gs.set_balance(35.0)
	gs._change(0.0, 5.0)
	_assert(_over.size() == 2 and gs.shift_running, "moving back toward the middle must not lose")
	gs._change(0.0, -2.0)
	_assert(_over.size() == 3, "moving further into the red loses")

	if _failures.is_empty():
		print("PASS: test_endless.gd")
		quit(0)
	else:
		printerr("FAILED (%d): test_endless.gd" % _failures.size())
		quit(1)
