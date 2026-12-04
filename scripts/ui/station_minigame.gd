class_name StationMinigame
extends PanelContainer
## Small in-place minigame pop-up shown next to a station (Panduan.md 6.2.1). Reusable by mode:
##   ALTERNATE (potong): press A and D in turn; a wrong-order press still cuts but counts as a mistake.
##   MASH (tumbuk): press E fast to fill the bar; the bar slowly drains while you stop.
## Progress is kept while hidden, so a cancelled minigame resumes where it stopped.
## Cancel: W/S (or E in ALTERNATE mode).

signal finished(quality: Item.PrepQuality)
signal cancelled

enum Mode { ALTERNATE, MASH }

const TEXTS: Dictionary = {
	Mode.ALTERNATE: ["Potong!", "A / D bergantian"],
	Mode.MASH: ["Tumbuk!", "Tekan E secepatnya"],
}
const MISTAKE_COLOR: Color = Color(1.0, 0.35, 0.3)

var mode: Mode = Mode.ALTERNATE
var active: bool = false

var _progress: float = 0.0
var _mistakes: int = 0
var _last_action: StringName = &""
var _time: float = 0.0

@onready var title_label: Label = %Title
@onready var hint_label: Label = %Hint
@onready var bar: ProgressBar = %Bar


func setup(new_mode: Mode) -> void:
	mode = new_mode
	title_label.text = TEXTS[mode][0]
	hint_label.text = TEXTS[mode][1]
	size = get_combined_minimum_size()
	visible = false


func start() -> void:
	active = true
	visible = true


## Hides the pop-up but keeps progress for the next start().
func stop() -> void:
	active = false
	visible = false


func _process(delta: float) -> void:
	if not active:
		return
	_time += delta
	if mode == Mode.MASH:
		_progress = maxf(_progress - Balance.MASH_DECAY * delta, 0.0)
	bar.value = _progress


func _unhandled_input(event: InputEvent) -> void:
	if not active:
		return
	if mode == Mode.ALTERNATE:
		if event.is_action_pressed(&"move_left"):
			_cut(&"move_left")
		elif event.is_action_pressed(&"move_right"):
			_cut(&"move_right")
		elif _is_cancel(event) or event.is_action_pressed(&"interact"):
			cancelled.emit()
		else:
			return
	else:
		if event.is_action_pressed(&"interact"):
			_progress += 1.0 / Balance.MASH_PRESSES
			AudioManager.play_sfx(&"mash", 0.1)
		elif _is_cancel(event) or event.is_action_pressed(&"move_left") or event.is_action_pressed(&"move_right"):
			cancelled.emit()
		else:
			return
	get_viewport().set_input_as_handled()
	bar.value = _progress
	if _progress >= 1.0 - 0.001:
		_complete()


func _complete() -> void:
	finished.emit(_quality())


func _cut(action: StringName) -> void:
	if action == _last_action:
		_mistakes += 1
		hint_label.modulate = MISTAKE_COLOR
		create_tween().tween_property(hint_label, "modulate", Color.WHITE, 0.3)
		AudioManager.play_sfx(&"chop_miss")
	else:
		AudioManager.play_sfx(&"chop", 0.1)
	_last_action = action
	_progress += 1.0 / Balance.CHOP_CUTS


func _quality() -> Item.PrepQuality:
	var neat: bool
	if mode == Mode.ALTERNATE:
		neat = _mistakes <= Balance.CHOP_MAX_MISTAKES
	else:
		neat = _time <= Balance.MASH_PERFECT_TIME
	return Item.PrepQuality.PERFECT if neat else Item.PrepQuality.MESSY


func _is_cancel(event: InputEvent) -> bool:
	return event.is_action_pressed(&"move_up") or event.is_action_pressed(&"move_down")
