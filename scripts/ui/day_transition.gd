class_name DayTransition
extends Control
## Between two days of the endless run (Panduan.md 7.5): the game pauses, "Hari N Selesai!" shows with that
## day's summary, then the next day's name and a hint. It closes by itself after SHOW_TIME, or on E / Enter
## once MIN_TIME has passed. It leaves the game paused: whoever listens to `finished` unpauses it
## (or hands over to the "Resep baru" card).

signal finished

const SHOW_TIME: float = 4.5
## When the next day's name fades in.
const NEXT_DELAY: float = 1.4
## E is ignored before this, so a key pressed while cooking does not skip the screen unseen.
const MIN_TIME: float = 1.0
const FADE_TIME: float = 0.3
const ENDLESS_TIP: String = "Pesanan makin cepat, bos makin banyak maunya!"
const NEW_RECIPES_TIP: String = "Ada resep baru hari ini!"
const DEFAULT_TIP: String = "Semangat!"

var _elapsed: float = 0.0
var _closing: bool = false

@onready var title: Label = %Title
@onready var stats: Label = %Stats
@onready var next_box: Control = %NextBox
@onready var next_label: Label = %Next
@onready var tip: Label = %Tip


## Fills the screen from GameState (the day that just ended and the one starting) and pauses the game.
func open() -> void:
	get_tree().paused = true
	var day: Dictionary = GameState.last_day_stats
	var base: int = day.get("base", 0)
	var boss: int = day.get("boss", 0)
	title.text = "Hari %d Selesai!" % GameState.day_index
	stats.text = "Pesanan selesai: %d\nSesuai resep: %d    Versi bos: %d\nSalah: %d    Pelanggan pergi: %d" % [
		base + boss, base, boss, day.get("wrong", 0), day.get("expired", 0)]
	next_label.text = GameState.current_day().display_name
	if GameState.day_index >= GameState.days.size():
		tip.text = ENDLESS_TIP
	elif not NewRecipesCard.new_dishes(GameState.day_index).is_empty():
		tip.text = NEW_RECIPES_TIP
	else:
		tip.text = DEFAULT_TIP
	modulate.a = 0.0
	next_box.modulate.a = 0.0
	var tween: Tween = create_tween()
	tween.tween_property(self, "modulate:a", 1.0, FADE_TIME)
	tween.tween_interval(NEXT_DELAY - FADE_TIME)
	tween.tween_property(next_box, "modulate:a", 1.0, FADE_TIME)


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= SHOW_TIME:
		close()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"interact") or event.is_action_pressed(&"ui_accept"):
		get_viewport().set_input_as_handled()
		if _elapsed >= MIN_TIME:
			close()


func close() -> void:
	if _closing:
		return
	_closing = true
	var tween: Tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, FADE_TIME)
	tween.tween_callback(finished.emit)
	tween.tween_callback(queue_free)
